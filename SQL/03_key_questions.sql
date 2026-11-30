-- ============================================================================
-- File: 03_key_questions.sql (Task 2.20)
-- Final SQL queries for Key Questions 1–7 (save each result to CSV)
-- ============================================================================

-- KQ1. How did orders, revenue, and average order value (AOV) change in 2024–2025? Is there seasonality?
WITH orders_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        d.customer_id,
        d.status,
        d.total_uah,
        STRFTIME('%Y-%m', d.order_datetime) AS order_month,
        d.subtotal_uah * COALESCE(r.commission_rate, 0)
            + COALESCE(d.delivery_fee_uah, 0)
            - ABS(COALESCE(d.discount_uah, 0)) AS platform_revenue
    FROM orders_dedup d
    JOIN restaurants r ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND (d.status != 'delivered' OR (d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300))
)
SELECT
    order_month,
    COUNT(*) AS all_orders,
    SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END) AS delivered_orders,
    ROUND(SUM(CASE WHEN status = 'delivered' THEN total_uah ELSE 0 END), 2) AS gmv_uah,
    ROUND(
        SUM(CASE WHEN status = 'delivered' THEN total_uah ELSE 0 END) * 1.0 /
        NULLIF(SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END), 0),
        2
    ) AS aov_uah,
    ROUND(SUM(CASE WHEN status = 'delivered' THEN platform_revenue ELSE 0 END), 2) AS platform_revenue_uah,
    COUNT(DISTINCT customer_id) AS active_customers
FROM orders_clean
WHERE order_month BETWEEN '2024-01' AND '2025-12'
GROUP BY order_month
ORDER BY order_month;
-- Answer KQ1: In 2025, GMV rose by +60.82% to 19,480,462 UAH (vs. 12,113,085 UAH in 2024) with a steady average check (~600 UAH), a summer dip, and a peak in December (2,339,360 UAH GMV in 2025-12).


-- KQ2. Which cities, cuisines, and restaurants bring the service the most money?
WITH orders_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        r.city,
        r.cuisine,
        d.total_uah,
        d.subtotal_uah * COALESCE(r.commission_rate, 0)
            + COALESCE(d.delivery_fee_uah, 0)
            - ABS(COALESCE(d.discount_uah, 0)) AS platform_revenue
    FROM orders_dedup d
    JOIN restaurants r ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.status = 'delivered'
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300
)
SELECT
    c.city,
    c.population_k,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(COUNT(o.order_id) * 1.0 / NULLIF(c.population_k, 0), 2) AS delivered_orders_per_1k_pop,
    ROUND(COALESCE(SUM(o.total_uah), 0), 2) AS gmv_uah,
    ROUND(COALESCE(SUM(o.total_uah), 0) * 100.0 / NULLIF(SUM(COALESCE(SUM(o.total_uah), 0)) OVER (), 0), 2) AS gmv_share_pct,
    ROUND(COALESCE(SUM(o.platform_revenue), 0), 2) AS platform_revenue_uah,
    ROUND(COALESCE(SUM(o.platform_revenue), 0) * 100.0 / NULLIF(SUM(COALESCE(SUM(o.platform_revenue), 0)) OVER (), 0), 2) AS revenue_share_pct
FROM cities c
LEFT JOIN orders_clean o ON LOWER(TRIM(o.city)) = LOWER(TRIM(c.city))
GROUP BY c.city, c.population_k
ORDER BY gmv_uah DESC;
-- Answer KQ2: Kyiv generates the most money at 12,742,138 UAH GMV (40.33% share) and 2,734,540.88 UAH platform revenue (40.89%), while Sushi (7,676,211 UAH GMV) and Pizza (7,259,661 UAH GMV and 1,503,062.00 UAH platform revenue) lead among cuisines.


-- KQ3. What affects delivery time and late delivery share: distance, weather, hour, or courier vehicle?
WITH orders_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        d.courier_id,
        r.city,
        DATE(d.order_datetime) AS order_date,
        CAST(STRFTIME('%H', d.order_datetime) AS INTEGER) AS order_hour,
        d.distance_km,
        d.delivery_time_mi,
        CASE WHEN d.delivery_time_mi > d.promised_time_mi THEN 1 ELSE 0 END AS is_late
    FROM orders_dedup d
    JOIN restaurants r ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.status = 'delivered'
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300
)
SELECT
    LOWER(TRIM(w.condition)) AS weather_condition,
    LOWER(TRIM(cr.vehicle_type)) AS vehicle_type,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(o.delivery_time_mi), 2) AS avg_delivery_min,
    ROUND(AVG(o.is_late) * 100, 2) AS late_share_pct
FROM orders_clean o
LEFT JOIN weather_daily w
    ON LOWER(TRIM(w.city)) = LOWER(TRIM(o.city))
   AND DATE(w.date) = o.order_date
LEFT JOIN couriers cr
    ON cr.courier_id = o.courier_id
WHERE LOWER(TRIM(w.condition)) IN ('clear', 'cloudy', 'rain', 'snow')
  AND LOWER(TRIM(cr.vehicle_type)) IN ('bike', 'car', 'scooter')
GROUP BY LOWER(TRIM(w.condition)), LOWER(TRIM(cr.vehicle_type))
ORDER BY weather_condition, vehicle_type;
-- Answer KQ3: Delays spike highest for bike couriers in snow (71.78% late share and 48.69 min average delivery time), during peak hours (up to 39.33% late share), and on 6+ km distances (36.08% late share and 53.84 min).


-- KQ4. How are delays and weather related to customer ratings and cancellations?
WITH orders_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        r.city,
        DATE(d.order_datetime) AS order_date,
        d.status,
        d.customer_rating,
        CASE
            WHEN d.status = 'delivered' AND d.delivery_time_mi IS NOT NULL AND d.promised_time_mi IS NOT NULL THEN
                CASE WHEN d.delivery_time_mi > d.promised_time_mi THEN 1 ELSE 0 END
            ELSE NULL
        END AS is_late
    FROM orders_dedup d
    JOIN restaurants r ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND (d.status != 'delivered' OR (d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300))
)
SELECT
    COALESCE(LOWER(TRIM(w.condition)), 'no_weather') AS weather_condition,
    COUNT(*) AS all_orders,
    SUM(CASE WHEN o.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
    ROUND(AVG(CASE WHEN o.status = 'cancelled' THEN 1.0 ELSE 0.0 END) * 100, 2) AS cancel_rate_pct,
    ROUND(AVG(CASE WHEN o.status = 'delivered' AND o.is_late = 0 THEN o.customer_rating END), 3) AS rating_on_time,
    ROUND(AVG(CASE WHEN o.status = 'delivered' AND o.is_late = 1 THEN o.customer_rating END), 3) AS rating_late
FROM orders_clean o
LEFT JOIN weather_daily w
    ON LOWER(TRIM(w.city)) = LOWER(TRIM(o.city))
   AND DATE(w.date) = o.order_date
GROUP BY COALESCE(LOWER(TRIM(w.condition)), 'no_weather')
ORDER BY all_orders DESC;
-- Answer KQ4: Late deliveries drop the average customer rating from 4.508 to 3.351 (-1.157 points), while snow raises the cancellation rate to 6.50% (compared to 3.96% in clear weather).


-- KQ5. Which acquisition channels bring the most valuable customers and what is the CAC per customer?
WITH customers_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY signup_date) AS rn
    FROM customers
),
customers_clean AS (
    SELECT
        customer_id,
        LOWER(TRIM(acquisition_chan)) AS channel,
        DATE(signup_date) AS signup_date
    FROM customers_dedup
    WHERE rn = 1 AND acquisition_chan IS NOT NULL
),
orders_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        d.customer_id,
        d.status,
        d.total_uah,
        d.subtotal_uah * COALESCE(r.commission_rate, 0)
            + COALESCE(d.delivery_fee_uah, 0)
            - ABS(COALESCE(d.discount_uah, 0)) AS platform_revenue
    FROM orders_dedup d
    JOIN restaurants r ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND (d.status != 'delivered' OR (d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300))
),
customer_metrics AS (
    SELECT
        c.channel,
        COUNT(DISTINCT c.customer_id) AS customers_cnt,
        ROUND(COUNT(o.order_id) * 1.0 / NULLIF(COUNT(DISTINCT c.customer_id), 0), 2) AS orders_per_customer,
        ROUND(COALESCE(SUM(CASE WHEN o.status = 'delivered' THEN o.total_uah END), 0) * 1.0 / NULLIF(COUNT(DISTINCT c.customer_id), 0), 2) AS gmv_per_customer,
        ROUND(COALESCE(SUM(CASE WHEN o.status = 'delivered' THEN o.platform_revenue END), 0) * 1.0 / NULLIF(COUNT(DISTINCT c.customer_id), 0), 2) AS revenue_per_customer
    FROM customers_clean c
    LEFT JOIN orders_clean o ON o.customer_id = c.customer_id
    GROUP BY c.channel
),
spend_24_25 AS (
    SELECT LOWER(TRIM(channel)) AS channel, SUM(spend_uah) AS spend_2024_2025
    FROM marketing_spend
    WHERE CAST(SUBSTR(TRIM(month), 1, 4) AS INTEGER) IN (2024, 2025)
    GROUP BY LOWER(TRIM(channel))
),
signups_24_25 AS (
    SELECT channel, COUNT(DISTINCT customer_id) AS signups_2024_2025
    FROM customers_clean
    WHERE CAST(STRFTIME('%Y', signup_date) AS INTEGER) IN (2024, 2025)
    GROUP BY channel
),
cac_cte AS (
    SELECT
        su.channel,
        ROUND(COALESCE(sp.spend_2024_2025, 0) * 1.0 / NULLIF(su.signups_2024_2025, 0), 2) AS cac_uah
    FROM signups_24_25 su
    LEFT JOIN spend_24_25 sp ON sp.channel = su.channel
)
SELECT
    cm.channel,
    cm.customers_cnt,
    cm.orders_per_customer,
    cm.gmv_per_customer,
    cm.revenue_per_customer,
    c.cac_uah,
    ROUND(cm.revenue_per_customer - COALESCE(c.cac_uah, 0), 2) AS rev_minus_cac_uah
FROM customer_metrics cm
LEFT JOIN cac_cte c ON c.channel = cm.channel
ORDER BY rev_minus_cac_uah DESC;
-- Answer KQ5: Referral brings the most valuable customers (1,589.84 UAH platform revenue per customer vs. 100.00 UAH CAC, a +1,489.84 UAH margin), while tiktok is the least efficient (348.33 UAH revenue vs. 413.77 UAH CAC, a -65.44 UAH gap).


-- KQ6. Do promo codes work: do they increase order value and repeat orders?
WITH orders_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
    FROM orders
),
orders_clean AS (
    SELECT
        d.order_id,
        d.customer_id,
        d.status,
        d.promo_code,
        d.subtotal_uah,
        ABS(COALESCE(d.discount_uah, 0)) AS discount_clean,
        COALESCE(d.delivery_fee_uah, 0) AS delivery_fee_clean,
        COALESCE(r.commission_rate, 0) AS commission_rate
    FROM orders_dedup d
    JOIN restaurants r ON r.restaurant_id = d.restaurant_id
    WHERE d.rn = 1
      AND d.distance_km > 0 AND d.distance_km <= 50
      AND (d.status != 'delivered' OR (d.delivery_time_mi >= 0 AND d.delivery_time_mi <= 300))
)
SELECT
    CASE
        WHEN promo_code IS NULL OR TRIM(promo_code) = '' THEN 'no_promo'
        ELSE UPPER(TRIM(promo_code))
    END AS promo_group,
    COUNT(*) AS orders_cnt,
    ROUND(AVG(subtotal_uah), 2) AS avg_subtotal_uah,
    ROUND(SUM(discount_clean), 2) AS total_discount_uah,
    ROUND(COALESCE(SUM(
        CASE WHEN status = 'delivered'
             THEN subtotal_uah * commission_rate + delivery_fee_clean - discount_clean
        END
    ), 0), 2) AS platform_revenue_uah
FROM orders_clean
GROUP BY promo_group
ORDER BY orders_cnt DESC;
-- Answer KQ6: Orders with promo codes have a higher average subtotal (594.12–623.11 UAH vs. 586.09 UAH without promo), and 71.46% of WELCOME20 users place at least one repeat order.


-- KQ7. Should we roll out the new checkout to all users (A/B test)?
WITH ab_dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY session_datetime) AS rn
    FROM ab_test_sessions
),
ab_clean AS (
    SELECT
        LOWER(TRIM(test_group)) AS test_group,
        checkout_time_se,
        converted,
        order_value_uah
    FROM ab_dedup
    WHERE rn = 1
),
ranked_time AS (
    SELECT
        test_group,
        checkout_time_se,
        ROW_NUMBER() OVER (PARTITION BY test_group ORDER BY checkout_time_se) AS rn,
        COUNT(*) OVER (PARTITION BY test_group) AS cnt
    FROM ab_clean
    WHERE checkout_time_se IS NOT NULL
),
medians AS (
    SELECT test_group, ROUND(AVG(checkout_time_se), 2) AS median_checkout_sec
    FROM ranked_time
    WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2)
    GROUP BY test_group
)
SELECT
    a.test_group,
    COUNT(*) AS sessions_cnt,
    SUM(CASE WHEN a.converted = 1 THEN 1 ELSE 0 END) AS converted_cnt,
    ROUND(AVG(CASE WHEN a.converted = 1 THEN 1.0 ELSE 0.0 END) * 100, 2) AS conversion_rate_pct,
    ROUND(AVG(CASE WHEN a.converted = 1 THEN a.order_value_uah END), 2) AS avg_order_value_uah,
    m.median_checkout_sec
FROM ab_clean a
LEFT JOIN medians m ON m.test_group = a.test_group
GROUP BY a.test_group, m.median_checkout_sec
ORDER BY a.test_group;
-- Answer KQ7: The new checkout (treatment) lifts conversion from 11.20% to 12.42% (+1.22 percentage points) and cuts median checkout time from 83 to 70 seconds, making rollout promising pending statistical significance testing in Python.