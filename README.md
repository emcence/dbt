# shop_analytics — dbt Example Project

A beginner-friendly dbt project demonstrating data transformation with DuckDB. Models a simple e-commerce scenario: raw customers and orders are cleaned in staging layers and joined into a final analytical mart with customer segmentation.

---

## Prerequisites

- Python 3.8+
- pip

No database server required — DuckDB runs as a local file.

---

## Setup

### 1. Install dbt with the DuckDB adapter

```bash
pip install dbt-duckdb
```

Verify the installation:

```bash
dbt --version
```

### 2. Clone or navigate to the project

```bash
cd shop_analytics
```

### 3. Verify the connection

```bash
dbt debug --profiles-dir .
```

You should see `All checks passed!` at the end.

---

## Running the project

Run these three commands in order:

```bash
# 1. Load CSV seed files into the database
dbt seed --profiles-dir .

# 2. Build all transformation models
dbt run --profiles-dir .

# 3. Run data quality tests
dbt test --profiles-dir .
```

Or run everything at once:

```bash
dbt build --profiles-dir .
```

---

## Project structure

```
shop_analytics/
├── dbt_project.yml          # Project name, paths, and model materialization config
├── profiles.yml             # Database connection (DuckDB local file)
│
├── seeds/                   # Raw source data as CSV files
│   ├── raw_customers.csv
│   └── raw_orders.csv
│
└── models/
    ├── staging/             # Layer 1: clean and rename raw data
    │   ├── stg_customers.sql
    │   ├── stg_orders.sql
    │   └── schema.yml       # Column descriptions and data tests
    │
    └── marts/               # Layer 2: joined and aggregated analytical output
        ├── customer_orders.sql
        └── schema.yml
```

---

## Data model

### Source data (seeds)

**`raw_customers`** — 8 rows

| Column        | Type   | Description              |
|---------------|--------|--------------------------|
| id            | int    | Customer identifier      |
| first_name    | string |                          |
| last_name     | string |                          |
| email         | string |                          |
| country       | string | 2-letter country code    |
| signup_date   | date   |                          |

**`raw_orders`** — 15 rows

| Column      | Type    | Description                                        |
|-------------|---------|----------------------------------------------------|
| id          | int     | Order identifier                                   |
| customer_id | int     | Foreign key to customers                           |
| order_date  | date    |                                                    |
| status      | string  | `completed`, `shipped`, `cancelled`, or `pending`  |
| amount      | decimal | Order value in USD                                 |

---

### Staging models (materialized as views)

Staging models do light cleaning only — no business logic. They rename columns, cast types, and derive simple flags.

**`stg_customers`**

```sql
select
    id                              as customer_id,
    first_name,
    last_name,
    first_name || ' ' || last_name  as full_name,   -- derived column
    lower(email)                    as email,        -- normalize case
    country,
    cast(signup_date as date)       as signup_date
from raw_customers
```

**`stg_orders`**

```sql
select
    id                          as order_id,
    customer_id,
    cast(order_date as date)    as order_date,
    status,
    cast(amount as decimal)     as amount,
    status = 'completed'        as is_completed     -- boolean flag
from raw_orders
```

---

### Mart model (materialized as a table)

**`customer_orders`** — one row per customer, the primary analytical output.

Joins `stg_customers` and `stg_orders`, aggregates order metrics per customer, and assigns a `customer_segment` label based on total spend on completed orders.

| Column                 | Description                                       |
|------------------------|---------------------------------------------------|
| customer_id            | Primary key                                       |
| full_name              | First + last name                                 |
| email                  | Lowercased email                                  |
| country                | Country code                                      |
| signup_date            | Date the customer registered                      |
| total_orders           | All orders (any status)                           |
| completed_orders       | Orders with status = completed                    |
| total_spent            | Sum of completed order amounts                    |
| first_order_date       | Date of earliest order                            |
| most_recent_order_date | Date of most recent order                         |
| customer_segment       | `vip` / `regular` / `new` / `no_orders` (see below) |

**Segmentation logic:**

| Segment     | Rule                           |
|-------------|--------------------------------|
| `vip`       | total_spent >= $500            |
| `regular`   | total_spent >= $200            |
| `new`       | total_spent > $0               |
| `no_orders` | No completed orders on record  |

**Example output:**

```
ID   Name            Country  Orders     Spent  Segment
-------------------------------------------------------
3    Carol White     US       3         600.74  vip
1    Alice Johnson   US       4         264.50  regular
2    Bob Smith       UK       2         197.50  new
7    Grace Wilson    UK       1         188.40  new
5    Eva Davis       US       2          42.00  new
4    David Brown     DE       1           0.00  no_orders
6    Frank Miller    FR       1           0.00  no_orders
8    Henry Moore     AU       1           0.00  no_orders
```

---

## Data tests

Tests are defined in `schema.yml` files and run with `dbt test`. There are 11 tests total:

| Test              | Model              | Column           |
|-------------------|--------------------|------------------|
| unique            | stg_customers      | customer_id      |
| not_null          | stg_customers      | customer_id      |
| not_null          | stg_customers      | email            |
| unique            | stg_orders         | order_id         |
| not_null          | stg_orders         | order_id         |
| not_null          | stg_orders         | customer_id      |
| relationships     | stg_orders         | customer_id      |
| accepted_values   | stg_orders         | status           |
| unique            | customer_orders    | customer_id      |
| not_null          | customer_orders    | customer_id      |
| accepted_values   | customer_orders    | customer_segment |

The `relationships` test verifies every `customer_id` in orders exists in the customers table. All 11 tests pass on the sample data.

---

## Querying the output

After `dbt build`, inspect the results directly with DuckDB:

```bash
python3 - <<'EOF'
import duckdb
con = duckdb.connect("shop_analytics.duckdb")
rows = con.execute("SELECT * FROM customer_orders ORDER BY total_spent DESC").fetchall()
for r in rows:
    print(r)
EOF
```

Or open the database file with the [DuckDB CLI](https://duckdb.org/docs/installation/) if installed:

```bash
duckdb shop_analytics.duckdb
SELECT * FROM customer_orders;
```

---

## Useful dbt commands

| Command                              | Description                                  |
|--------------------------------------|----------------------------------------------|
| `dbt build --profiles-dir .`         | Seed + run + test in one command             |
| `dbt run --profiles-dir .`           | Build all models                             |
| `dbt run --select staging`           | Build only staging models                    |
| `dbt run --select customer_orders`   | Build a single model                         |
| `dbt test --profiles-dir .`          | Run all tests                                |
| `dbt seed --profiles-dir .`          | Reload CSV seed data                         |
| `dbt docs generate --profiles-dir .` | Generate documentation site                  |
| `dbt docs serve`                     | Open documentation in the browser            |
| `dbt clean`                          | Delete compiled files and build artifacts    |

---

## Extending the project

Some ideas for next steps:

- **Add a new source** — create another CSV in `seeds/` (e.g. `raw_products.csv`) and a corresponding staging model
- **Add a new mart** — build a `daily_revenue.sql` mart that aggregates orders by day
- **Add a snapshot** — use `dbt snapshot` to track slowly changing dimensions (e.g. customer email changes over time)
- **Add custom tests** — write a SQL file in `tests/` to assert business rules not covered by built-in tests
- **Switch to a real database** — swap the adapter in `profiles.yml` for PostgreSQL, Snowflake, BigQuery, or Redshift without changing any model SQL
