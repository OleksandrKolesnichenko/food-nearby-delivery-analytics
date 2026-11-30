# Data Dictionary — "Food Nearby" ("Їжа Поруч") Delivery Analytics

## 1. Overview
This document describes the relational schema, tables, keys, columns, data types, units, and known data quality anomalies for the **"Food Nearby" ("Їжа Поруч")** food delivery service dataset (5 Ukrainian cities, period: **2024-01-01 to 2025-12-31**, plus January 2026 forecast inputs in `new_orders` and `weather_daily`). All monetary values are recorded in Ukrainian Hryvnia (**UAH**).

### Dataset Summary (9 Core Tables)
| Table Name | Raw Rows | Grain | Primary Key (PK) | Foreign Keys (FK) |
| :--- | :---: | :--- | :--- | :--- |
| `orders` | 55,078 | One row per food delivery order | `order_id` | `customer_id`, `restaurant_id`, `courier_id` |
| `customers` | 7,025 | One row per registered customer | `customer_id` | `city` → `cities(city)` |
| `restaurants` | 186 | One row per partner restaurant | `restaurant_id` | `city` → `cities(city)` |
| `couriers` | 375 | One row per courier | `courier_id` | `city` → `cities(city)` |
| `cities` | 5 | One row per operating city | `city` | — |
| `weather_daily` | 3,798 | Daily city weather (through 2026-01-31) | `(city, date)` | `city` → `cities(city)` |
| `marketing_spend` | 480 | Monthly ad spend by city and channel | `(month, city, channel)` | `city` → `cities(city)` |
| `ab_test_sessions` | 32,000 | One row per checkout A/B test session | `session_id` | `customer_id` → `customers(customer_id)` |
| `new_orders` | 300 | January 2026 orders without actual delivery time | `order_id` | `customer_id`, `restaurant_id`, `courier_id` |

> **Join Notes:**
> * `orders` does not contain a `city` column directly; order city is resolved via `orders.restaurant_id = restaurants.restaurant_id` (`restaurants.city`).
> * `weather_daily` joins to `orders` via two keys: `restaurants.city = weather_daily.city` and `DATE(orders.order_datetime) = weather_daily.date`.

---

## 2. Table Definitions

### 2.1. `orders` (55,078 raw rows → 54,899 clean rows; 52,655 delivered)
Transactional log of customer food orders.

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `order_id` | `TEXT` | ID (`PK`) | Unique order identifier | `ORD_00001` | Contains duplicate rows in raw data; deduplicated via `ROW_NUMBER()` keeping earliest `order_datetime`. |
| `customer_id` | `TEXT` | ID (`FK`) | Customer who placed the order | `CUST_0142` | References `customers(customer_id)`. |
| `restaurant_id` | `TEXT` | ID (`FK`) | Partner restaurant fulfilling the order | `REST_008` | References `restaurants(restaurant_id)`. |
| `courier_id` | `TEXT` | ID (`FK`) | Assigned delivery courier | `COUR_019` | References `couriers(courier_id)`. |
| `order_datetime` | `TIMESTAMP` | `YYYY-MM-DD HH:MM:SS` | Date and time when order was placed | `2025-05-14 18:42:10` | Coverage: `2024-01-01` to `2025-12-31`. |
| `platform` | `TEXT` | Category | Ordering client platform | `ios` | Values: `ios`, `android`, `web`. |
| `payment_method` | `TEXT` | Category | Payment method used | `card` | Raw text has mixed casing/spaces; normalized via `LOWER(TRIM(...))` into 4 canonical values. |
| `items_count` | `INTEGER` | Count | Number of food items in the order | `3` | Positive integer. |
| `subtotal_uah` | `REAL` | UAH | Food cost before discounts and delivery fee | `540.00` | Base for restaurant commission. |
| `discount_uah` | `REAL` | UAH | Promo code discount amount | `81.00` | Raw data contains negative values (e.g., `-150`); normalized with `ABS(...)`. |
| `delivery_fee_uah` | `REAL` | UAH | Delivery fee charged to customer | `50.00` | `0.00` for `loyalty_member = 1` or `FREEDEL`. |
| `total_uah` | `REAL` | UAH | Final amount paid by customer | `509.00` | Formula: `subtotal_uah - discount_uah + delivery_fee_uah` (0 formula mismatches). |
| `tip_uah` | `REAL` | UAH | Optional tip paid to courier | `30.00` | Post-delivery variable (excluded from ML features to prevent data leakage). |
| `promo_code` | `TEXT` | Category | Applied promotional code (`NULL` if none) | `WELCOME20` | Values: `WELCOME20` (-20% first order), `FRIDAY15` (-15% Friday), `FREEDEL` (free delivery), `SUMMER10` (-10% summer 2025). |
| `distance_km` | `REAL` | km | Distance from restaurant to customer | `3.45` | Raw data has impossible values (`0` and up to `392.24` km); filtered to `0 < distance_km <= 50`. |
| `status` | `TEXT` | Category | Order fulfillment outcome | `delivered` | Values: `delivered`, `cancelled`. Revenue metrics are computed only for `delivered`. |
| `cancel_reason` | `TEXT` | Category | Reason for cancellation | `customer_changed_mind` | Populated only when `status = 'cancelled'`; `NULL` for delivered orders. |
| `prep_time_min` | `REAL` | minutes | Actual restaurant preparation duration | `16.0` | Post-order metric (excluded from ML prediction features due to target leakage). |
| `promised_time_min` | `REAL` | minutes | Delivery duration promised in app at checkout | `38.0` | Truncated to `promised_time_mi` in some CSV/SQL imports. |
| `delivery_time_min` | `REAL` | minutes | Actual total time from order to delivery | `35.0` | Truncated to `delivery_time_mi` in some imports. `NULL` for cancelled orders; raw data has `< 0` and `> 300` (up to `890` min), filtered to `0 <= delivery_time_min <= 300`. Late if `delivery_time_min > promised_time_min`. |
| `customer_rating` | `REAL` | Stars (1–5) | Post-delivery customer rating | `5.0` | Optional (high share of `NULL`s is expected); post-delivery variable. |

---

### 2.2. `customers` (7,025 raw rows → 7,000 deduplicated rows)
Customer profile and acquisition attributes.

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `customer_id` | `TEXT` | ID (`PK`) | Unique customer identifier | `CUST_0001` | Contains 25 duplicate rows in raw table; deduplicated by earliest `signup_date`. |
| `signup_date` | `DATE` | `YYYY-MM-DD` | Account registration date | `2023-09-12` | Starts from June 2023. |
| `city` | `TEXT` | City name | Customer's city | `Kyiv` | Raw variants (`Kiev`, `kyiv`, `Odessa`, etc.) standardized to 5 canonical cities: `Kyiv`, `Lviv`, `Odesa`, `Kharkiv`, `Dnipro`. |
| `age` | `REAL` | years | Customer age | `29` | Missing values and impossible ages (`< 16` or `> 90`, e.g., `0` and `150`) imputed with median age in ML pipeline. |
| `gender` | `TEXT` | Category | Customer gender | `F` | Values: `F`, `M`; missing values filled as `unknown`. |
| `acquisition_channel` | `TEXT` | Category | Marketing channel that acquired customer | `organic` | Truncated to `acquisition_chan` in some imports. Values: `organic`, `google_ads`, `instagram`, `tiktok`, `referral`. |
| `device_os` | `TEXT` | Category | Primary mobile/web OS | `iOS` | Values: `iOS`, `Android`, `Web`. |
| `loyalty_member` | `INTEGER` | Flag (`0/1`) | Loyalty subscription status (`1` = member) | `1` | Members receive free delivery (`delivery_fee_uah = 0`). |

---

### 2.3. `restaurants` (186 rows)
Partner restaurant metadata and commercial terms.

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `restaurant_id` | `TEXT` | ID (`PK`) | Unique restaurant identifier | `REST_001` | Primary key. |
| `restaurant_name` | `TEXT` | Text | Display name of the restaurant | `Royal Roll` | Unique partner brand name. |
| `city` | `TEXT` | City name (`FK`) | City where the restaurant operates | `Kyiv` | Canonical 5 cities; used to determine order city. |
| `cuisine` | `TEXT` | Category | Primary food category | `Sushi` | E.g., `Pizza`, `Sushi`, `Burgers`, `Desserts`, `Ukrainian`, etc. |
| `price_level` | `INTEGER` | Tier (`1–3`) | Relative menu price tier | `2` | `1` = budget, `2` = mid-range, `3` = premium. |
| `avg_prep_time_min` | `REAL` | minutes | Stated average kitchen preparation time | `18.0` | Known at order placement; key predictor in delivery time model. |
| `commission_rate` | `REAL` | Share (`0–1`) | Platform commission share on `subtotal_uah` | `0.22` | Used to calculate `platform_revenue`. |
| `partner_since` | `DATE` | `YYYY-MM-DD` | Partnership start date | `2023-07-01` | Onboarding date. |

---

### 2.4. `couriers` (375 rows)
Courier fleet profile and employment attributes.

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `courier_id` | `TEXT` | ID (`PK`) | Unique courier identifier | `COUR_001` | Primary key. |
| `city` | `TEXT` | City name (`FK`) | Assigned operating city | `Lviv` | Canonical 5 cities. |
| `vehicle_type` | `TEXT` | Category | Delivery transport mode | `bike` | Values: `bike`, `scooter`, `car` (`unknown` if missing after join). |
| `employment_type` | `TEXT` | Category | Work schedule type | `full-time` | Values: `full-time`, `part-time`. |
| `hire_date` | `DATE` | `YYYY-MM-DD` | Courier hiring date | `2024-02-10` | Used to derive `courier_experience_days = order_date - hire_date`. |
| `courier_age` | `INTEGER` | years | Courier age | `26` | Demographic attribute. |

---

### 2.5. `cities` (5 rows)
Reference table of operating cities.

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `city` | `TEXT` | City name (`PK`) | Canonical city name | `Kyiv` | Values: `Kyiv`, `Lviv`, `Odesa`, `Kharkiv`, `Dnipro`. |
| `region` | `TEXT` | Text | Administrative region / oblast | `Kyiv Oblast` | Geographic grouping. |
| `population_k` | `INTEGER` | Thousands | City population (in thousands) | `2952` | Used to normalize orders per 1,000 residents. |
| `latitude` | `REAL` | Degrees | City center latitude | `50.4501` | Geographic role in Tableau maps. |
| `longitude` | `REAL` | Degrees | City center longitude | `30.5234` | Geographic role in Tableau maps. |
| `launch_date` | `DATE` | `YYYY-MM-DD` | Service launch date in the city | `2023-06-01` | Market maturity reference. |

---

### 2.6. `weather_daily` (3,798 rows)
Daily meteorological observations per city (covers 2024-01-01 through 2026-01-31).

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `city` | `TEXT` | City name (`PK`, `FK`) | City name | `Kyiv` | Composite primary key with `date`. |
| `date` | `DATE` | `YYYY-MM-DD` (`PK`) | Observation date | `2025-12-15` | 163 orders lack matching weather rows (`LEFT JOIN` preserves all orders). |
| `condition` | `TEXT` | Category | Dominant daily weather condition | `snow` | Values: `clear`, `cloudy`, `rain`, `snow` (`unknown` when unmatched). |
| `temp_c` | `REAL` | °C | Mean daily air temperature | `-2.5` | Continuous numeric feature. |
| `precipitation_mm` | `REAL` | mm | Daily precipitation volume | `4.2` | Continuous numeric feature. |

---

### 2.7. `marketing_spend` (480 rows)
Monthly customer acquisition spend across cities and paid/referral channels.

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `month` | `DATE` | `YYYY-MM-01` (`PK`) | First day of calendar month | `2025-03-01` | 24 months (2024–2025). |
| `city` | `TEXT` | City name (`PK`, `FK`) | Target city | `Kyiv` | Canonical 5 cities. |
| `channel` | `TEXT` | Category (`PK`) | Marketing acquisition channel | `google_ads` | Paid/incentivized channels (`google_ads`, `instagram`, `tiktok`, `referral`); `organic` has 0 spend. |
| `spend_uah` | `REAL` | UAH | Total monthly spend (or referral bonuses) | `45000.00` | Used to compute CAC = `spend_uah / acquired_customers`. |

---

### 2.8. `ab_test_sessions` (32,000 rows)
Session-level experiment log for the new one-click checkout A/B test (`2025-10-15` to `2025-11-30`).

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `session_id` | `TEXT` | ID (`PK`) | Unique checkout session identifier | `SESS_00001` | Primary key. |
| `customer_id` | `TEXT` | ID (`FK`) | Customer initiating checkout | `CUST_0412` | Joins to `customers(customer_id)` for `device_os` segmentation. |
| `test_group` | `TEXT` | Category | Experiment variant | `treatment` | `control` (legacy checkout) vs `treatment` (new one-click checkout). |
| `checkout_time_sec` | `REAL` | seconds | Time spent on checkout screen | `70.5` | Right-skewed distribution; evaluated via median and Mann–Whitney U test. |
| `converted` | `INTEGER` | Flag (`0/1`) | Whether session completed an order | `1` | `1` = converted, `0` = abandoned. |
| `order_value_uah` | `REAL` | UAH | Order value for converted sessions | `610.00` | Populated only when `converted = 1`; `NULL` otherwise. |

---

### 2.9. `new_orders` (300 rows)
Out-of-time January 2026 orders used for inference in Block 5 (`02_model.ipynb` → `predictions.csv`).

| Column | Type | Unit / Format | Description | Example | Notes & Data Quality Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `order_id` | `TEXT` | ID (`PK`) | Unique new order identifier | `N00178` | Exported alongside `predicted_time_min` in `predictions.csv`. |
| `customer_id` | `TEXT` | ID (`FK`) | Customer placing the order | `CUST_1024` | Joined to `customers` for demographic/channel features. |
| `restaurant_id` | `TEXT` | ID (`FK`) | Fulfilling restaurant | `REST_042` | Joined to `restaurants` for `city`, `cuisine`, `price_level`, `avg_prep_time_min`. |
| `courier_id` | `TEXT` | ID (`FK`) | Assigned courier | `COUR_115` | Joined to `couriers` for `vehicle_type`, `employment_type`, `hire_date`. |
| `order_datetime` | `TIMESTAMP` | `YYYY-MM-DD HH:MM:SS` | Order timestamp in January 2026 | `2026-01-12 19:15:00` | Joined to `weather_daily` (which runs through `2026-01-31`). |
| `platform` | `TEXT` | Category | Client platform | `android` | `ios`, `android`, `web`. |
| `items_count` | `INTEGER` | Count | Number of items ordered | `2` | Numeric feature. |
| `distance_km` | `REAL` | km | Delivery distance | `4.10` | Numeric feature. |
| `promised_time_min` | `REAL` | minutes | Legacy app ETA promise | `39.0` | Used as benchmark against model `predicted_time_min` (not used as a model input feature). |

---

## 3. Key Business Metric Formulas
All revenue metrics are calculated strictly for completed deliveries (`status = 'delivered'`):

* **GMV (Gross Merchandise Value):** $\sum \text{total\_uah}$
* **Average Order Value (AOV):** $\text{GMV} / \text{COUNT(delivered orders)}$
* **Platform Revenue:** $\sum (\text{subtotal\_uah} \times \text{commission\_rate} + \text{delivery\_fee\_uah} - \text{discount\_uah})$
* **Cancellation Rate:** $\text{COUNT(status = 'cancelled')} / \text{COUNT(all orders)}$
* **Late Delivery Share:** $\text{COUNT(delivery\_time\_min > promised\_time\_min)} / \text{COUNT(delivered orders)}$
* **Customer Acquisition Cost (CAC):** $\text{Channel Marketing Spend} / \text{COUNT(new customers acquired via channel)}$
* **A/B Checkout Conversion Rate:** $\text{COUNT(converted = 1)} / \text{COUNT(sessions in group)}$