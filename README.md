[README.md](https://github.com/user-attachments/files/35603311/README.md)
# Food Nearby ("Їжа Поруч") — Food Delivery Analytics Project

End-to-end data analytics case study for **Food Nearby**, an online food delivery platform operating across 5 Ukrainian cities (Kyiv, Lviv, Odesa, Kharkiv, Dnipro) in 2024–2025. The project covers data cleaning, SQL exploratory & business analysis, interactive Tableau dashboards, statistical hypothesis testing & A/B test evaluation, and machine learning delivery time forecasting.

---

## Key Business Questions & Executive Summary

1. **Order, Revenue & AOV Dynamics (2024–2025):** *To be updated after SQL/Tableau summary (e.g., GMV grew by __% YoY with a summer dip and a December peak).*
2. **Top Cities, Cuisines & Restaurants:** *Kyiv generates ~40.3% of total GMV (12.74M UAH out of 31.59M UAH), while Pizza and Sushi lead platform revenue.*
3. **Drivers of Delivery Time & Late Deliveries:** *Late delivery share jumps to ~38–39% during lunch (12–13h) and evening (18–20h) peaks; impact of distance, weather, and courier vehicle is validated in SQL & Python.*
4. **Impact of Delays & Weather on Ratings and Cancellations:** *To be updated after SQL step 2.11 and Python tests.*
5. **Customer Acquisition Channels & CAC:** *To be updated after SQL step 2.12.*
6. **Promo Codes & Loyalty Impact:** *Promo codes drive volume (e.g., WELCOME20: 3,472 orders; FREEDEL: 3,298 orders) while reducing net margin; repeat order impact is evaluated in SQL & Python.*
7. **New One-Click Checkout A/B Test:** *To be updated after SQL step 2.14 and Python statistical tests.*
8. **Delivery Time Prediction Model:** *To be updated after Block 5 ML modeling (`predictions.csv`).*


## Data Quality Audit & Cleaning Decisions (Blocks 1 & 2)

| Issue Identified | Table / Columns | Scope / Rows Affected | Decision & Action Taken |
| :--- | :--- | :--- | :--- |
| Duplicate `order_id` records | `orders` (`order_id`) | 140 duplicates (`55,078` → `54,938`) | Removed duplicates via `ROW_NUMBER()` keeping the earliest record |
| Duplicate `customer_id` records | `customers` (`customer_id`) | 25 duplicates (`7,025` → `7,000`) | Deduplicated by `customer_id` to prevent row multiplication in `JOIN`s |
| Non-standardized text values | `customers.city`, `orders.payment_method` | Multiple case and spelling variants (`Kiev`, `Odessa`, `CARD`, etc.) | Standardized to 5 canonical city names (`Kyiv`, `Lviv`, `Odesa`, `Kharkiv`, `Dnipro`) and 4 lowercase payment methods |
| Missing values (`NULL` / blanks) | `customers` (`gender`, `age`), `orders` (`cancel_reason`, `promo_code`, `customer_rating`, `prep_time_min`, `delivery_time_mi`, `courier_id`) | `gender` (563), `age` (382), `cancel_reason` (52,829), `promo_code` (44,091), `customer_rating` (31,447), `prep_time_min` & `delivery_time_mi` (2,249), `courier_id` (344) | Replaced blank `gender` with `unknown`; kept structural nulls (`cancel_reason`, `promo_code`, `customer_rating`) intact; excluded missing delivery times from delivered KPIs |
| Impossible or anomalous numeric values | `orders` (`discount_uah`, `distance_km`, `delivery_time_mi`), `customers` (`age`) | `discount_uah`: `-150.0` to `381.0`; `distance_km`: `0.0` to `392.24`; `delivery_time_mi`: `-30.0` to `890.0`; `age`: `0.0` to `150.0` | Normalized negative discounts with `ABS()`; filtered out invalid distance (`<= 0` or `> 50` km) and delivery time (`< 0` or `> 300` min) in `orders_clean` |
| Orders without matching weather record | `orders` + `weather_daily` (`city`, `order_date`) | 163 orders (`w.date IS NULL`) | Used `LEFT JOIN` with `weather_daily` so no orders or GMV are dropped |
| Total amount formula mismatch | `orders` (`total_uah` vs `subtotal_uah - discount_uah + delivery_fee_uah`) | 6 orders | Documented in the data quality audit log and verified separately |
---

## Repository Structure

```text
├── data/                   # Cleaned datasets & model predictions (predictions.csv)
├── docs/
│   ├── data_dictionary.md  # Dataset schema and metric definitions
│   └── er_diagram.png      # Entity-Relationship diagram (9 tables)
├── sql/
│   ├── 01_load.sql         # Data loading & row count checks
│   ├── 02_quality_checks.sql # Data quality audit & cleaning CTEs
│   └── 03_key_questions.sql  # Final queries answering Key Questions 1–7
├── notebooks/
│   ├── 01_eda_tests.ipynb  # EDA, A/B test & statistical hypothesis testing
│   └── 02_model.ipynb      # Delivery time regression & XGBoost forecasting
├── tableau/                # Dashboard screenshots & Tableau Public link
├── requirements.txt        # Python dependencies
└── README.md
