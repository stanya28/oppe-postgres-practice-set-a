# OPPE PostgreSQL Practice (Mock Set A)

This lab gives you a real **PostgreSQL** server with three databases already loaded:

| Database | What it holds |
|---|---|
| `eshop` | online shop: categories, users, product, address, reviews, orders, payment |
| `flisdb` | football league: teams, players, managers, matches, referees |
| `lisdb` | library: books, authors, copies, issues, members, students, faculty, departments |

The first terminal starts PostgreSQL automatically. Wait until it says **"PostgreSQL is ready"**.

## Trying your queries

Open a **new terminal** and connect to a database:

```bash
psql lisdb
```

Useful commands inside `psql`:

| Command | What it does |
|---|---|
| `\dt` | list the tables |
| `\d students` | show the columns of a table |
| `\q` | quit |

Every SQL statement must end with a semicolon `;`.

## Python questions

The connection settings are already set as environment variables, exactly as in the OPPE:

```python
import sys, os, psycopg2

database = sys.argv[1]
user = os.environ.get('PGUSER')
password = os.environ.get('PGPASSWORD')
host = os.environ.get('PGHOST')
port = os.environ.get('PGPORT')

conn = psycopg2.connect(database=database, user=user, password=password, host=host, port=port)
```

Run your program with the database name as the argument:

```bash
python3 solution.py eshop
```

Both Python questions read their input from `id.txt` in this folder. It contains the user ID `U0042` (for the e-shop question). For the student question, change it to a roll number such as `ME03`.

## Remember

- Text comparison in PostgreSQL is **case-sensitive**: `LIKE 'F%'` does not match a name starting with `f`.
- Do not hard-code the database name or the data. Your answer is checked against a **different** database with the same tables.
