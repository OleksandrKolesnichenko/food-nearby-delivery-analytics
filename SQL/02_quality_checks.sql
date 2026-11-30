-- ============================================================================
-- 02_quality_checks.sql
-- Project: "Food Nearby" ("Їжа Поруч") Delivery Analytics
-- Purpose: Data quality audit (NULLs, duplicate keys, MIN/MAX bounds,
--          categorical normalization, weather join coverage, total_uah
--          formula validation, JOIN fan-out check) and reusable clean CTEs
--          (customers_clean, orders_clean).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2.3.1a. Missing / Blank Values in `orders` (columns with null_count > 0)
-- ----------------------------------------------------------------------------
WITH stats AS (
    SELECT
        SUM(CASE WHEN order_id IS NULL OR TRIM(CAST(order_id AS TEXT)) = '' THEN 1 ELSE 0 END) AS order_id,
        SUM(CASE WHEN customer_id IS NULL OR TRIM(CAST(customer_id AS TEXT)) = '' THEN 1 ELSE 0 END) AS customer_id,
        SUM(CASE WHEN restaurant_id IS NULL OR TRIM(CAST(restaurant_id AS TEXT)) = '' THEN 1 ELSE 0 END) AS restaurant_id,
        SUM(CASE WHEN courier_id IS NULL OR TRIM(CAST(courier_id AS TEXT)) = '' THEN 1 ELSE 0 END) AS courier_id,
        SUM(CASE WHEN order_datetime IS NULL OR TRIM(CAST(order_datetime AS TEXT)) = '' THEN 1 ELSE 0 END) AS order_datetime,
        SUM(CASE WHEN platform IS NULL OR TRIM(CAST(platform AS TEXT)) = '' THEN 1 ELSE 0 END) AS platform,
        SUM(CASE WHEN payment_method IS NULL OR TRIM(CAST(payment_method AS TEXT)) = '' THEN 1 ELSE 0 END) AS payment_method,
        SUM(CASE WHEN items_count IS NULL OR TRIM(CAST(items_count AS TEXT)) = '' THEN 1 ELSE 0 END) AS items_count,
        SUM(CASE WHEN subtotal_uah IS NULL OR TRIM(CAST(subtotal_uah AS TEXT)) = '' THEN 1 ELSE 0 END) AS subtotal_uah,
        SUM(CASE WHEN discount_uah IS NULL OR TRIM(CAST(discount_uah AS TEXT)) = '' THEN 1 ELSE 0 END) AS discount_uah,
        SUM(CASE WHEN delivery_fee_uah IS NULL OR TRIM(CAST(delivery_fee_uah AS TEXT)) = '' THEN 1 ELSE 0 END) AS delivery_fee_uah,
        SUM(CASE WHEN total_uah IS NULL OR TRIM(CAST(total_uah AS TEXT)) = '' THEN 1 ELSE 0 END) AS total_uah,
        SUM(CASE WHEN tip_uah IS NULL OR TRIM(CAST(tip_uah AS TEXT)) = '' THEN 1 ELSE 0 END) AS tip_uah,
        SUM(CASE WHEN promo_code IS NULL OR TRIM(CAST(promo_code AS TEXT)) = '' THEN 1 ELSE 0 END) AS promo_code,
        SUM(CASE WHEN distance_km IS NULL OR TRIM(CAST(distance_km AS TEXT)) = '' THEN 1 ELSE 0 END) AS distance_km,
        SUM(CASE WHEN status IS NULL OR TRIM(CAST(status AS TEXT)) = '' THEN 1 ELSE 0 END) AS status,
        SUM(CASE WHEN cancel_reason IS NULL OR TRIM(CAST(cancel_reason AS TEXT)) = '' THEN 1 ELSE 0 END) AS cancel_reason,
        SUM(CASE WHEN prep_time_min IS NULL OR TRIM(CAST(prep_time_min AS TEXT)) = '' THEN 1 ELSE 0 END) AS prep_time_min,
        SUM(CASE WHEN promised_time_mi IS NULL OR TRIM(CAST(promised_time_mi AS TEXT)) = '' THEN 1 ELSE 0 END) AS promised_time_mi,
        SUM(CASE WHEN delivery_time_mi IS NULL OR TRIM(CAST(delivery_time_mi AS TEXT)) = '' THEN 1 ELSE 0 END) AS delivery_time_mi,
        SUM(CASE WHEN customer_rating IS NULL OR TRIM(CAST(customer_rating AS TEXT)) = '' THEN 1 ELSE 0 END) AS customer_rating
    FROM orders
)
SELECT column_name, null_count
FROM (
    SELECT 'order_id' AS column_name, order_id AS null_count FROM stats
    UNION ALL SELECT 'customer_id', customer_id FROM stats
    UNION ALL SELECT 'restaurant_id', restaurant_id FROM stats
    UNION ALL SELECT 'courier_id', courier_id FROM stats
    UNION ALL SELECT 'order_datetime', order_datetime FROM stats
    UNION ALL SELECT 'platform', platform FROM stats
    UNION ALL SELECT 'payment_method', payment_method FROM stats
    UNION ALL SELECT 'items_count', items_count FROM stats
    UNION ALL SELECT 'subtotal_uah', subtotal_uah FROM stats
    UNION ALL SELECT 'discount_uah', discount_uah FROM stats
    UNION ALL SELECT 'delivery_fee_uah', delivery_fee_uah FROM stats
    UNION ALL SELECT 'total_uah', total_uah FROM stats
    UNION ALL SELECT 'tip_uah', tip_uah FROM stats
    UNION ALL SELECT 'promo_code', promo_code FROM stats
    UNION ALL SELECT 'distance_km', distance_km FROM stats
    UNION ALL SELECT 'status', status FROM stats
    UNION ALL SELECT 'cancel_reason', cancel_reason FROM stats
    UNION ALL SELECT 'prep_time_min', prep_time_min FROM stats
    UNION ALL SELECT 'promised_time_mi', promised_time_mi FROM stats
    UNION ALL SELECT 'delivery_time_mi', delivery_time_mi FROM stats
    UNION ALL SELECT 'customer_rating', customer_rating FROM stats
)
WHERE null_count > 0
ORDER BY null_count DESC;

-- ----------------------------------------------------------------------------
-- 2.3.1b. Missing / Blank Values in `customers` (columns with null_count > 0)
-- ----------------------------------------------------------------------------
WITH stats AS (
    SELECT
        SUM(CASE WHEN customer_id IS NULL OR TRIM(CAST(customer_id AS TEXT)) = '' THEN 1 ELSE 0 END) AS customer_id,
        SUM(CASE WHEN signup_date IS NULL OR TRIM(CAST(signup_date AS TEXT)) = '' THEN 1 ELSE 0 END) AS signup_date,
        SUM(CASE WHEN city IS NULL OR TRIM(CAST(city AS TEXT)) = '' THEN 1 ELSE 0 END) AS city,
        SUM(CASE WHEN age IS NULL OR TRIM(CAST(age AS TEXT)) = '' THEN 1 ELSE 0 END) AS age,
        SUM(CASE WHEN gender IS NULL OR TRIM(CAST(gender AS TEXT)) = '' THEN 1 ELSE 0 END) AS gender,
        SUM(CASE WHEN acquisition_chan IS NULL OR TRIM(CAST(acquisition_chan AS TEXT)) = '' THEN 1 ELSE 0 END) AS acquisition_chan,
        SUM(CASE WHEN device_os IS NULL OR TRIM(CAST(device_os AS TEXT)) = '' THEN 1 ELSE 0 END) AS device_os,
        SUM(CASE WHEN loyalty_member IS NULL OR TRIM(CAST(loyalty_member AS TEXT)) = '' THEN 1 ELSE 0 END) AS loyalty_member
    FROM customers
)
SELECT column_name, null_count
FROM (
    SELECT 'customer_id' AS column_name, customer_id AS null_count FROM stats
    UNION ALL SELECT 'signup_date', signup_date FROM stats
    UNION ALL SELECT 'city', city FROM stats
    UNION ALL SELECT 'age', age FROM stats
    UNION ALL SELECT 'gender', gender FROM stats
    UNION ALL SELECT 'acquisition_chan', acquisition_chan FROM stats
    UNION ALL SELECT 'device_os', device_os FROM stats
    UNION ALL SELECT 'loyalty_member', loyalty_member FROM stats
)
WHERE null_count > 0
ORDER BY null_count DESC;

-- ----------------------------------------------------------------------------
-- 2.3.2a. Duplicate Primary Keys: `order_id` in `orders`
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) AS duplicate_order_ids,
    COALESCE(SUM(cnt - 1), 0) AS extra_duplicate_rows
FROM (
    SELECT
        order_id,
        COUNT(*) AS cnt
    FROM orders
    GROUP BY order_id
    HAVING COUNT(*) > 1
);

-- ----------------------------------------------------------------------------
-- 2.3.2b. Duplicate Primary Keys: `customer_id` in `customers`
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) AS duplicate_customer_ids,
    COALESCE(SUM(cnt - 1), 0) AS extra_duplicate_rows
FROM (
    SELECT
        customer_id,
        COUNT(*) AS cnt
    FROM customers
    GROUP BY customer_id
    HAVING COUNT(*) > 1
);

-- ----------------------------------------------------------------------------
-- 2.3.3. Vertical MIN / MAX Range Audit on Key Columns
-- Findings: negative discount_uah (-150), distance_km up to 392.24,
--           negative delivery_time_mi (-30) and outliers up to 890 min,
--           unrealistic customer age (0 and 150).
-- ----------------------------------------------------------------------------
SELECT 'orders.order_datetime' AS metric, MIN(order_datetime) AS min_val, MAX(order_datetime) AS max_val FROM orders
UNION ALL
SELECT 'orders.subtotal_uah',     CAST(MIN(subtotal_uah) AS TEXT),     CAST(MAX(subtotal_uah) AS TEXT)     FROM orders
UNION ALL
SELECT 'orders.discount_uah',     CAST(MIN(discount_uah) AS TEXT),     CAST(MAX(discount_uah) AS TEXT)     FROM orders
UNION ALL
SELECT 'orders.delivery_fee_uah', CAST(MIN(delivery_fee_uah) AS TEXT), CAST(MAX(delivery_fee_uah) AS TEXT) FROM orders
UNION ALL
SELECT 'orders.total_uah',        CAST(MIN(total_uah) AS TEXT),        CAST(MAX(total_uah) AS TEXT)        FROM orders
UNION ALL
SELECT 'orders.distance_km',      CAST(MIN(distance_km) AS TEXT),      CAST(MAX(distance_km) AS TEXT)      FROM orders
UNION ALL
SELECT 'orders.delivery_time_mi', CAST(MIN(delivery_time_mi) AS TEXT), CAST(MAX(delivery_time_mi) AS TEXT) FROM orders
UNION ALL
SELECT 'customers.signup_date',   MIN(signup_date),                    MAX(signup_date)                    FROM customers
UNION ALL
SELECT 'customers.age',           CAST(MIN(age) AS TEXT),              CAST(MAX(age) AS TEXT)              FROM customers;

-- ----------------------------------------------------------------------------
-- 2.3.4a. Distinct Categorical Values: `payment_method` in `orders`
-- ----------------------------------------------------------------------------
SELECT
    payment_method,
    COUNT(*) AS cnt
FROM orders
GROUP BY payment_method
ORDER BY cnt DESC, payment_method;

-- ----------------------------------------------------------------------------
-- 2.3.4b. Distinct Categorical Values: `city` in `customers`
-- ----------------------------------------------------------------------------
SELECT
    city,
    COUNT(*) AS cnt
FROM customers
GROUP BY city
ORDER BY cnt DESC, city;

-- ----------------------------------------------------------------------------
-- 2.3.5. Weather Join Coverage Check (via restaurant city and order date)
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) AS orders_without_weather
FROM orders o
JOIN restaurants r
    ON r.restaurant_id = o.restaurant_id
LEFT JOIN weather_daily w
    ON LOWER(TRIM(w.city)) = LOWER(TRIM(r.city))
   AND DATE(w.date) = DATE(o.order_datetime)
WHERE w.date IS NULL;

-- ----------------------------------------------------------------------------
-- 2.3.6. Financial Formula Consistency Check
-- Verify total_uah = subtotal_uah - discount_uah + delivery_fee_uah (0 mismatches)
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) AS mismatched_total_rows
FROM orders
WHERE ABS(
    COALESCE(total_uah, 0) -
    (COALESCE(subtotal_uah, 0) - COALESCE(discount_uah, 0) + COALESCE(delivery_fee_uah, 0))
) > 0.01;

-- ----------------------------------------------------------------------------
-- 2.4. Clean CTE Pipeline Verification (`orders_clean`: 54,899 valid rows)
-- ----------------------------------------------------------------------------
WITH orders_dedup AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY order_datetime
        ) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        d.customer_id,
        d.restaurant_id,
        d.courier_id,
        r.city AS city,
        DATE(d.order_datetime) AS order_date,
        d.order_datetime,
        d.platform,
        LOWER(TRIM(d.payment_method)) AS payment_clean,
        d.items_count,
        d.subtotal_uah,
        ABS(COALESCE(d.discount_uah, 0)) AS discount_clean,
        d.delivery_fee_uah,
        d.total_uah,
        d.tip_uah,
        d.promo_code,
        d.distance_km,
        d.status,
        d.cancel_reason,
        d.prep_time_min,
        d.promised_time_mi,
        d.delivery_time_mi,
        d.customer_rating,
        CASE
            WHEN d.status = 'delivered' THEN
                d.subtotal_uah * COALESCE(r.commission_rate, 0) + COALESCE(d.delivery_fee_uah, 0) - ABS(COALESCE(d.discount_uah, 0))
            ELSE NULL
        END AS platform_revenue,
        CASE
            WHEN d.status = 'delivered' AND d.delivery_time_mi IS NOT NULL AND d.promised_time_mi IS NOT NULL THEN
                CASE WHEN d.delivery_time_mi > d.promised_time_mi THEN 1 ELSE 0 END
            ELSE NULL
        END AS is_late
    FROM orders_dedup d
    JOIN restaurants r
        ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND (
          d.status != 'delivered'
          OR (d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300)
      )
)
SELECT COUNT(*) AS orders_clean_cnt
FROM orders_clean;

-- ----------------------------------------------------------------------------
-- 2.8. JOIN Fan-Out Trap: Raw `customers` (55,094) vs Deduplicated `customers_clean` (54,899)
-- ----------------------------------------------------------------------------
WITH customers_dedup AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY signup_date
        ) AS rn
    FROM customers
),
customers_clean AS (
    SELECT
        customer_id,
        signup_date,
        CASE
            WHEN LOWER(TRIM(city)) IN ('kyiv', 'kiev') THEN 'Kyiv'
            WHEN LOWER(TRIM(city)) IN ('lviv', 'lvov') THEN 'Lviv'
            WHEN LOWER(TRIM(city)) IN ('odesa', 'odessa') THEN 'Odesa'
            WHEN LOWER(TRIM(city)) IN ('kharkiv', 'kharkov') THEN 'Kharkiv'
            WHEN LOWER(TRIM(city)) IN ('dnipro', 'dnepr') THEN 'Dnipro'
            ELSE TRIM(city)
        END AS city_clean,
        age,
        CASE
            WHEN gender IS NULL OR TRIM(gender) = '' THEN 'unknown'
            ELSE LOWER(TRIM(gender))
        END AS gender_clean,
        acquisition_chan,
        device_os,
        loyalty_member
    FROM customers_dedup
    WHERE rn = 1
),
orders_dedup AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY order_datetime
        ) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        d.customer_id
    FROM orders_dedup d
    JOIN restaurants r
        ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND (
          d.status != 'delivered'
          OR (d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300)
      )
)
SELECT
    (SELECT COUNT(*) FROM orders_clean) AS orders_clean_rows,
    (SELECT COUNT(*) FROM orders_clean o JOIN customers c ON c.customer_id = o.customer_id) AS after_join_raw_customers,
    (SELECT COUNT(*) FROM orders_clean o JOIN customers_clean cc ON cc.customer_id = o.customer_id) AS after_join_clean_customers;

-- ----------------------------------------------------------------------------
-- 2.9. INNER vs LEFT JOIN with `weather_daily` (163 orders / 91,406 UAH GMV dropped by INNER JOIN)
-- ----------------------------------------------------------------------------
WITH orders_dedup AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY order_datetime
        ) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        r.city AS city,
        DATE(d.order_datetime) AS order_date,
        d.status,
        d.total_uah
    FROM orders_dedup d
    JOIN restaurants r
        ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND (
          d.status != 'delivered'
          OR (d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300)
      )
)
SELECT
    (SELECT COUNT(*) FROM orders_clean) AS total_orders_clean,
    (
        SELECT COUNT(*)
        FROM orders_clean o
        JOIN weather_daily w
            ON LOWER(TRIM(w.city)) = LOWER(TRIM(o.city))
           AND DATE(w.date) = o.order_date
    ) AS inner_join_rows,
    (
        SELECT COUNT(*)
        FROM orders_clean o
        LEFT JOIN weather_daily w
            ON LOWER(TRIM(w.city)) = LOWER(TRIM(o.city))
           AND DATE(w.date) = o.order_date
    ) AS left_join_rows,
    (
        SELECT COUNT(*)
        FROM orders_clean o
        LEFT JOIN weather_daily w
            ON LOWER(TRIM(w.city)) = LOWER(TRIM(o.city))
           AND DATE(w.date) = o.order_date
        WHERE w.date IS NULL
    ) AS dropped_by_inner_join,
    (
        SELECT ROUND(SUM(CASE WHEN o.status = 'delivered' THEN o.total_uah ELSE 0 END), 2)
        FROM orders_clean o
        JOIN weather_daily w
            ON LOWER(TRIM(w.city)) = LOWER(TRIM(o.city))
           AND DATE(w.date) = o.order_date
    ) AS gmv_inner_join,
    (
        SELECT ROUND(SUM(CASE WHEN o.status = 'delivered' THEN o.total_uah ELSE 0 END), 2)
        FROM orders_clean o
        LEFT JOIN weather_daily w
            ON LOWER(TRIM(w.city)) = LOWER(TRIM(o.city))
           AND DATE(w.date) = o.order_date
    ) AS gmv_left_join;
