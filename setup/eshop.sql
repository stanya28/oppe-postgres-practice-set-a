-- E-Shop seed for DBMS Mock OPPE Set A (Q1 and Q8).
-- Synthetic data, not an export of the original Quiz Space database.
-- Load into an empty PostgreSQL database named eshop.
-- Example: psql -X -v ON_ERROR_STOP=1 -d eshop -f eshopDb.sql
--
-- Instructor fixture notes:
-- Q1 expected rows (any order): Frisbee | 10; Foosball Table | 5.
-- Q8 example ID U0001 -> ruby@example.com.
-- Q8 sample test ID U0042 -> avery@example.com. Configure LMS
-- reference outputs from this seed, not the original hidden outputs.
-- Keep this file on the grader side.

BEGIN;

CREATE TABLE public.categories (
    category_id varchar(20) PRIMARY KEY,
    category_name varchar(255) NOT NULL
);

CREATE TABLE public.users (
    user_id varchar(20) PRIMARY KEY,
    user_name varchar(255) NOT NULL,
    email varchar(255) NOT NULL,
    mobile_no varchar(20),
    billing_address varchar(255)
);

CREATE TABLE public.product (
    product_id varchar(25) PRIMARY KEY,
    category_id varchar(20) NOT NULL REFERENCES public.categories (category_id),
    product_name varchar(255) COLLATE "C" NOT NULL,
    price integer NOT NULL CHECK (price >= 0),
    quantity integer NOT NULL CHECK (quantity >= 0)
);

CREATE TABLE public.address (
    user_id varchar(20) PRIMARY KEY REFERENCES public.users (user_id),
    street_address varchar(255),
    city varchar(255),
    state varchar(255),
    pin_code integer,
    country varchar(255)
);

CREATE TABLE public.reviews (
    review_id varchar(20) PRIMARY KEY,
    product_id varchar(20) NOT NULL REFERENCES public.product (product_id),
    user_id varchar(20) NOT NULL REFERENCES public.users (user_id),
    rating integer NOT NULL CHECK (rating BETWEEN 1 AND 5)
);

CREATE TABLE public.orders (
    order_id varchar(20) PRIMARY KEY,
    product_id varchar(20) NOT NULL REFERENCES public.product (product_id),
    user_id varchar(20) NOT NULL REFERENCES public.users (user_id),
    quantity integer NOT NULL CHECK (quantity > 0),
    date_ordered date NOT NULL
);

CREATE TABLE public.payment (
    payment_id varchar(20) PRIMARY KEY,
    user_id varchar(20) NOT NULL REFERENCES public.users (user_id),
    order_id varchar(20) NOT NULL REFERENCES public.orders (order_id),
    payment_date date NOT NULL,
    amount double precision NOT NULL CHECK (amount >= 0),
    payment_method varchar(255) NOT NULL
);

INSERT INTO public.categories (category_id, category_name) VALUES
    ('C001', 'Sports and games'),
    ('C002', 'Household'),
    ('C003', 'Accessories');

INSERT INTO public.users (user_id, user_name, email) VALUES
    ('U0001', 'Ruby Example', 'ruby@example.com'),
    ('U0002', 'Sam Example', 'sam@example.com'),
    ('U0010', 'Jordan Example', 'jordan@example.com'),
    ('U0042', 'Avery Example', 'avery@example.com'),
    ('U0043', 'Taylor Example', 'taylor@example.com');

INSERT INTO public.product (product_id, category_id, product_name, price, quantity) VALUES
    ('P001', 'C001', 'Frisbee',        300, 10),
    ('P002', 'C001', 'Foosball Table', 8500, 5),
    ('P003', 'C002', 'Floor Lamp',    2200, 14),
    ('P004', 'C003', 'Phone Case',     450, 25),
    ('P005', 'C001', 'foam dice',      200, 8),
    ('P006', 'C002', 'Fruit Bowl',     550, 12),
    ('P007', 'C003', 'Notebook',       160, 30);

INSERT INTO public.address (user_id, street_address, city, state, pin_code, country) VALUES
    ('U0001', '1 Example Lane', 'Sample City', 'Sample State', 100001, 'India'),
    ('U0042', '42 Example Lane', 'Sample City', 'Sample State', 100001, 'India');

INSERT INTO public.reviews (review_id, product_id, user_id, rating) VALUES
    ('R001', 'P001', 'U0001', 5),
    ('R002', 'P004', 'U0042', 4);

INSERT INTO public.orders (order_id, product_id, user_id, quantity, date_ordered) VALUES
    ('O001', 'P001', 'U0001', 2, DATE '2025-04-01'),
    ('O002', 'P004', 'U0042', 1, DATE '2025-04-02');

INSERT INTO public.payment (payment_id, user_id, order_id, payment_date, amount, payment_method) VALUES
    ('PAY001', 'U0001', 'O001', DATE '2025-04-01', 600, 'Card'),
    ('PAY002', 'U0042', 'O002', DATE '2025-04-02', 450, 'UPI');

COMMIT;
