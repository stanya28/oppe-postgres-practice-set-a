#!/bin/bash
# Starts PostgreSQL and loads the practice databases (eshop, flisdb, lisdb).
# Runs automatically when the lab opens. Safe to run again: it skips what is already done.

SETUP_DIR="$(cd "$(dirname "$0")" && pwd)"
PGDATA_DIR="$HOME/.pgdata"
PORT=5432
DB_USER=postgres
DB_PASS=postgres

say() { echo "[db-setup] $*"; }

# 1. Find PostgreSQL (install it if it is missing)
# Lab machines have no admin rights, so PostgreSQL is installed for this user
# from the 'pgserver' Python package, which ships the official PostgreSQL 16 programs.
find_pgbin() {
  local d
  d="$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | sort -V | tail -1)"
  if [ -z "$d" ]; then
    d="$(python3 -c 'import os, pgserver; print(os.path.join(os.path.dirname(pgserver.__file__), "pginstall", "bin"))' 2>/dev/null)"
  fi
  [ -n "$d" ] && [ -x "$d/pg_ctl" ] && echo "$d"
}
PGBIN="$(find_pgbin)"
if [ -z "$PGBIN" ]; then
  say "Installing PostgreSQL (first start only, about 30 seconds)..."
  python3 -m pip install -q --user pgserver psycopg2-binary >/dev/null 2>&1 \
    || python3 -m pip install -q --user --break-system-packages pgserver psycopg2-binary >/dev/null 2>&1
  PGBIN="$(find_pgbin)"
fi
if [ -z "$PGBIN" ]; then
  say "ERROR: could not find or install PostgreSQL."
  exit 1
fi
export PATH="$PGBIN:$PATH"

# 2. PostgreSQL refuses to run as root, so use the 'postgres' system user in that case
if [ "$(id -u)" -eq 0 ]; then
  id postgres >/dev/null 2>&1 || useradd -m postgres
  PGDATA_DIR="/var/lib/oppe-pgdata"
  mkdir -p "$PGDATA_DIR" /var/run/postgresql
  chown -R postgres:postgres "$PGDATA_DIR" /var/run/postgresql
  as_pg() { su postgres -s /bin/bash -c "PATH='$PGBIN':\$PATH $*"; }
else
  as_pg() { bash -c "$*"; }
fi

# 3. Create the database cluster (first run only)
if [ ! -f "$PGDATA_DIR/PG_VERSION" ]; then
  say "Creating the database cluster..."
  mkdir -p "$PGDATA_DIR"
  as_pg "initdb -D '$PGDATA_DIR' -U $DB_USER --auth=trust >/dev/null"
fi

# 4. Start the server if it is not accepting connections.
#    When the lab is reopened, the old server has been killed but its lock files
#    stay behind, pointing at a dead ("zombie") process or at an ID that now
#    belongs to another program. PostgreSQL then refuses to start, so remove a
#    lock file unless a live PostgreSQL process with that ID is still running.
clear_stale_lock() {  # lock file
  [ -f "$1" ] || return 0
  local pid; pid="$(head -1 "$1" 2>/dev/null | tr -dc '0-9')"
  if [ -z "$pid" ] \
     || ! grep -qa postgres "/proc/$pid/cmdline" 2>/dev/null \
     || grep -q '^State:[[:space:]]*Z' "/proc/$pid/status" 2>/dev/null; then
    rm -f "$1"
  fi
}
if ! pg_isready -q -h localhost -p $PORT; then
  clear_stale_lock "$PGDATA_DIR/postmaster.pid"
  clear_stale_lock "/tmp/.s.PGSQL.$PORT.lock"
  say "Starting PostgreSQL..."
  # setsid: run the server in its own session so closing a terminal does not stop it
  as_pg "setsid pg_ctl -D '$PGDATA_DIR' -o \"-p $PORT -k /tmp -c listen_addresses=localhost\" -l '$PGDATA_DIR/server.log' -w -t 60 start >/dev/null 2>&1 < /dev/null"
  for i in $(seq 1 30); do pg_isready -q -h localhost -p $PORT && break; sleep 1; done
fi
if ! pg_isready -q -h localhost -p $PORT; then
  say "ERROR: PostgreSQL did not start. Details:"
  tail -5 "$PGDATA_DIR/server.log" 2>/dev/null
  exit 1
fi

PSQL="psql -h localhost -p $PORT -U $DB_USER -v ON_ERROR_STOP=1 -q"
$PSQL -d postgres -c "ALTER USER $DB_USER WITH PASSWORD '$DB_PASS';" >/dev/null

# 5. Load each database (first run only)
for DB in eshop flisdb lisdb; do
  if ! $PSQL -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$DB'" | grep -q 1; then
    say "Loading database '$DB'..."
    $PSQL -d postgres -c "CREATE DATABASE $DB;" >/dev/null
    $PSQL -d "$DB" -f "$SETUP_DIR/$DB.sql" >/dev/null
  fi
done

# 6. Connection settings used by the OPPE questions (PGUSER, PGPASSWORD, PGHOST, PGPORT).
#    Saved in ~/.oppe-pg-env, which every terminal (and the test checker) loads.
#    In an interactive terminal it also restarts the database if it is not
#    running (for example after the lab was closed and reopened).
cat > "$HOME/.oppe-pg-env" <<EOF
export PATH="$PGBIN:\$PATH"
export PGUSER=$DB_USER
export PGPASSWORD=$DB_PASS
export PGHOST=localhost
export PGPORT=$PORT
case "\$-" in *i*)
  if [ -z "\$OPPE_DB_STARTING" ] && ! pg_isready -q -h localhost -p $PORT 2>/dev/null \\
     && [ -f "$SETUP_DIR/start-db.sh" ]; then
    OPPE_DB_STARTING=1 bash "$SETUP_DIR/start-db.sh"
  fi ;;
esac
EOF
if ! grep -q "oppe-pg-env" "$HOME/.bashrc" 2>/dev/null; then
  printf '\n# OPPE practice database\n[ -f "$HOME/.oppe-pg-env" ] && . "$HOME/.oppe-pg-env"\n' >> "$HOME/.bashrc"
fi

# 7. psycopg2 for the Python questions
if command -v python3 >/dev/null 2>&1 && ! python3 -c "import psycopg2" 2>/dev/null; then
  say "Installing psycopg2 for Python..."
  python3 -m pip install -q --user psycopg2-binary >/dev/null 2>&1 \
    || python3 -m pip install -q --user --break-system-packages psycopg2-binary >/dev/null 2>&1
fi

say "PostgreSQL is ready. Databases: eshop, flisdb, lisdb"
say "Open a new terminal and type:  psql lisdb   (or psql eshop / psql flisdb)"
