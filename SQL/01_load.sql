-- ============================================================================
-- 01_load.sql
-- Project: "Food Nearby" ("Їжа Поруч") Delivery Analytics
-- Purpose: Schema creation (DDL) and row-count / load verification across all
--          9 source tables (SQLite / DBeaver compatible).
-- ============================================================================

-- Note: When importing CSV files via DBeaver or SQLite CLI (.import),
-- the DDL below defines the expected schema, primary keys, and foreign keys
-- corresponding to the ER diagram (docs/er_diagram.png).

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS cities (
    city            TEXT PRIMARY KEY,
    region          TEXT,
    population_k    INTEGER,
    launch_date     TEXT
);

CREATE TABLE IF NOT EXISTS restaurants (
    restaurant_id   TEXT PRIMARY KEY,
    restaurant_name TEXT,
    city            TEXT,
    cuisine         TEXT,
    rating          REAL,
    commission_rate REAL,
    avg_prep_min    INTEGER,
    is_partner_plus INTEGER,
    FOREIGN KEY (city) REFERENCES cities(city)
);

CREATE TABLE IF NOT EXISTS couriers (
    courier_id      TEXT PRIMARY KEY,
    city            TEXT,
    vehicle_type    TEXT,
    hire_date       TEXT,
    rating          REAL,
    is_active       INTEGER,
    FOREIGN KEY (city) REFERENCES cities(city)
);

CREATE TABLE IF NOT EXISTS customers (
    customer_id      TEXT,
    signup_date      TEXT,
    city             TEXT,
    age              REAL,
    gender           TEXT,
    acquisition_chan TEXT,
    device_os        TEXT,
    loyalty_member   INTEGER
);

CREATE TABLE IF NOT EXISTS orders (
    order_id         TEXT,
    customer_id      TEXT,
    restaurant_id    TEXT,
    courier_id       TEXT,
    order_datetime   TEXT,
    platform         TEXT,
    payment_method   TEXT,
    items_count      INTEGER,
    subtotal_uah     REAL,
    discount_uah     REAL,
    delivery_fee_uah REAL,
    total_uah        REAL,
    tip_uah          REAL,
    promo_code       TEXT,
    distance_km      REAL,
    status           TEXT,
    cancel_reason    TEXT,
    prep_time_min    REAL,
    promised_time_mi REAL,
    delivery_time_mi REAL,
    customer_rating  REAL
);

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id   TEXT PRIMARY KEY,
    order_id        TEXT,
    item_name       TEXT,
    category        TEXT,
    quantity        INTEGER,
    unit_price_uah  REAL
);

CREATE TABLE IF NOT EXISTS weather_daily (
    city            TEXT,
    date            TEXT,
    condition       TEXT,
    temp_c          REAL,
    precipitation_mm REAL,
    wind_kmh        REAL,
    PRIMARY KEY (city, date)
);

CREATE TABLE IF NOT EXISTS marketing_spend (
    month           TEXT,
    channel         TEXT,
    spend_uah       REAL,
    clicks          INTEGER,
    impressions     INTEGER,
    PRIMARY KEY (month, channel)
);

CREATE TABLE IF NOT EXISTS ab_test_sessions (
    session_id       TEXT,
    customer_id      TEXT,
    session_datetime TEXT,
    device_os        TEXT,
    test_group       TEXT,
    checkout_time_se REAL,
    converted        INTEGER,
    order_value_uah  REAL
);

-- ============================================================================
-- Load Verification: Row Counts & Date Coverage Across All 9 Tables
-- ============================================================================

SELECT 'cities'           AS table_name, COUNT(*) AS row_count FROM cities
UNION ALL
SELECT 'restaurants'      AS table_name, COUNT(*) AS row_count FROM restaurants
UNION ALL
SELECT 'couriers'         AS table_name, COUNT(*) AS row_count FROM couriers
UNION ALL
SELECT 'customers'        AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'orders'           AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL
SELECT 'order_items'      AS table_name, COUNT(*) AS row_count FROM order_items
UNION ALL
SELECT 'weather_daily'    AS table_name, COUNT(*) AS row_count FROM weather_daily
UNION ALL
SELECT 'marketing_spend'  AS table_name, COUNT(*) AS row_count FROM marketing_spend
UNION ALL
SELECT 'ab_test_sessions' AS table_name, COUNT(*) AS row_count FROM ab_test_sessions
ORDER BY row_count DESC;
