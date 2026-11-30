Food Nearby ("Їжа Поруч") — Food Delivery Analytics Project

End-to-end data analytics case study for Food Nearby, an online food delivery platform operating across 5 Ukrainian cities (Kyiv, Lviv, Odesa, Kharkiv, Dnipro) in 2024–2025, with out-of-time delivery time forecasting for January 2026 orders. The project covers data cleaning, modular SQL analysis, interactive Tableau dashboards and Story, statistical hypothesis testing & A/B test evaluation, and machine learning delivery time forecasting.

Key Business Questions & Executive Summary

Order, Revenue & AOV Dynamics (2024–2025): In 2025, GMV rose to 19,480,462 UAH (+60.82% vs. 12,113,085 UAH in 2024; 31.59M UAH combined across both years), order count grew to 32,483 (+61.03%), platform revenue reached 4,125,255 UAH (+60.92%), cancellation rate improved to 3.90% (-10.84%), and AOV held steady at 599.71 UAH (-0.13%).

Top Cities, Cuisines & Restaurants: Kyiv (12,742,138 UAH GMV) and Lviv (5,463,625 UAH GMV) lead city volume, Pizza (1,503,166 UAH) and Sushi (1,502,237 UAH) lead cuisines, and 103 of 186 restaurants (55.38%) generate 80% of cumulative GMV (Pareto concentration).

Drivers of Delivery Time & Late Deliveries: Late delivery share peaks during lunch (12–13h, ~36–43%) and evening rush hours (18–20h, ~35–41%). Median delivery duration rises from ~30.5 min (0–2 km) to ~52 min (6+ km), while snow adds ~9.4 min for bike couriers (48.69 min in snow vs. 39.28 min in clear weather).

Impact of Delays & Weather on Ratings and Cancellations: Delays of 20+ min lower average customer ratings by ~1.95 points—dropping from 4.51 on time to 2.56 when delayed by 20+ min—and snow substantially increases late delivery risk across segments.

Customer Acquisition Channels & CAC: referral (1,589.84 UAH revenue per customer vs. 100 UAH CAC; 13.18 orders/customer) and organic (1,177.88 UAH vs. 0 UAH CAC; 9.53 orders/customer) deliver the strongest return, followed by positive-margin google_ads (958.40 UAH vs. 402.95 UAH CAC) and instagram (666.07 UAH vs. 365.80 UAH CAC), whereas tiktok is unprofitable (348.33 UAH revenue per customer vs. 413.77 UAH CAC, -65.44 UAH net gap, 3.00 orders/customer).

Promo Codes & Loyalty Impact: Returning customers grow from ~70% of orders in February 2024 to ~92% in December 2025. First orders have lower average check (558.42 UAH vs. 605.39 UAH on 2+ orders) and higher promo usage (63.30% vs. 14.34%), while loyalty members (loyalty_member = 1) reorder faster across every channel. Promo orders achieve higher average subtotals than non-promo orders (586 UAH across 43,949 orders): led by FRIDAY15 (624 UAH across 2,466 orders) and SUMMER10 (615 UAH, 1,416 orders), with WELCOME20 driving the highest promo order volume (3,626 orders, 370,305 UAH discount) and FREEDEL (593 UAH, 3,442 orders).

New One-Click Checkout A/B Test: Across 32,000 sessions (ab_test_sessions.csv), treatment lifts conversion across all platforms (SQL 2.14b: iOS from 11.45% to 13.46% [+2.01 pp], Web from 9.12% to 10.39% [+1.27 pp], Android from 11.60% to 12.07% [+0.47 pp]; Tableau platform breakdown: Android 12.2% vs. 11.6%, iOS 13.3% vs. 11.4%, Web 10.6% vs. 9.0%) and cuts median checkout time from ~83.3 s (83–84 s in control) to ~70.0 s (70–71 s in treatment).

Delivery Time Prediction Model: Tuned XGBRegressor (CV MAE = 4.2577 ± 0.0516 min, Test MAE = 4.18 min, RMSE = 5.33 min, R² = 0.7928) improves average accuracy by 4.35 min over promised_time_min (8.53 min) and predicts 90 of 300 (30.00%) January 2026 orders will arrive late (45.8% in snow; 55.2% on bike), with outputs exported to predictions.csv.

Data Quality Audit & Cleaning Decisions (Blocks 1 & 2)

Issue Identified

Table / Columns

Scope / Rows Affected

Decision & Action Taken

Duplicate order_id records

orders (order_id)

140 duplicates (55,078 → 54,938)

Removed duplicates via ROW_NUMBER() ordered by order_datetime, keeping the earliest record

Duplicate customer_id records

customers (customer_id)

25 duplicates (7,025 → 7,000)

Deduplicated by customer_id (ROW_NUMBER() by signup_date) to prevent row multiplication in JOINs (54,899 vs. 55,094 raw join)

Non-standardized text values

customers.city, orders.payment_method

Mixed casing and spelling variants (Kiev, Odessa, CARD, whitespace)

Standardized to 5 canonical city names (Kyiv, Lviv, Odesa, Kharkiv, Dnipro) and normalized payment_method via LOWER(TRIM(...))

Missing values (NULL / blanks)

customers (gender, age), orders (cancel_reason, promo_code, customer_rating, prep_time_min, delivery_time_mi, courier_id)

gender (563), age (382), cancel_reason (52,829), promo_code (44,091), customer_rating (31,447), prep_time_min & delivery_time_mi (2,249), courier_id (344)

Filled missing gender with unknown; preserved structural nulls (cancel_reason, promo_code, customer_rating); excluded missing delivery times from delivered KPIs; imputed age median in ML

Impossible or anomalous numeric values

orders (discount_uah, distance_km, delivery_time_mi), customers (age)

discount_uah: -150.0 to 381.0; distance_km: 0.0 to 392.24; delivery_time_mi: -30.0 to 890.0; age: 0.0 to 150.0

Normalized negative discounts with ABS(COALESCE(discount_uah, 0)); filtered orders_clean to 54,899 valid rows (0 < distance_km <= 50 and 0 <= delivery_time_mi <= 300 for delivered orders)

Orders without matching weather record

orders + weather_daily (city, order_date)

163 orders (91,406 UAH GMV with w.date IS NULL)

Used LEFT JOIN with weather_daily (on restaurant city and order_date) so no orders or GMV are dropped

Total amount formula check

orders (total_uah vs subtotal_uah - discount_uah + delivery_fee_uah)

Verified across orders (0 mismatches in 2.3.6 check; any historical anomalies logged in quality audit)

Validated total_uah = subtotal_uah - discount_uah + delivery_fee_uah in SQL quality checks

Business Recommendations

Reallocate marketing spend: Reduce or re-target tiktok acquisition (413.77 UAH CAC vs. 348.33 UAH revenue per customer, -65.44 UAH net loss) and scale high-return channels (referral, google_ads, instagram).

Strengthen peak dispatch & update delivery promises: Add courier coverage during lunch (12–13h) and dinner (18–20h) peaks, avoid assigning bike couriers to long distances or snowy conditions (snow), and update promised_time_min using the XGBRegressor forecast (MAE = 4.18 min vs. 8.53 min) to reduce the 30.00% projected late share and protect customer ratings.

Roll out one-click checkout & refine promos: Ship the new checkout flow across Android, iOS, and Web following higher conversion and faster checkout (~70.0 s vs. ~83.3 s), while focusing promo codes (FRIDAY15, SUMMER10, WELCOME20) on retention and order value without eroding unit economics.

Limitations & Next Steps

Limitations: Some historical records contain missing ratings or cancellation reasons, extreme operational outliers before filtering, or unmatched weather dates (163 orders); January 2026 forecasts (300 orders) rely on historical patterns without live traffic or realized weather.

Next steps: Finalize the recommendations slide/screen in Tableau Story, publish to Tableau Public (Step 3.12) and update the link below, verify incognito rendering, run Restart & Run All on notebooks, and finalize presentation/index.html and presentation.pdf.

Repository Structure

├── README.md
├── requirements.txt          # Python dependencies
├── data/                   # Cleaned datasets, raw/processed extracts & predictions.csv
├── docs/
│   ├── data_dictionary.md  # Dataset schema and metric definitions
│   └── er_diagram.png      # Entity-Relationship diagram (9 tables)
├── sql/
│   ├── 01_load.sql         # Schema DDL, data loading & row count checks
│   ├── 02_quality_checks.sql # Data quality audit, JOIN checks & cleaning CTEs
│   └── 03_key_questions.sql  # Final queries answering Key Questions 1–7
├── notebooks/
│   ├── 01_eda_tests.ipynb  # EDA, 12 hypothesis tests & A/B test evaluation
│   └── 02_model.ipynb      # Delivery time regression, XGBoost & new_orders forecast
├── tableau/
│   ├── dashboard.twbx      # Tableau workbook (dashboards & Story)
│   └── screenshots/        # Backup dashboard images
└── presentation/
    ├── index.html          # Presentation deck
    └── presentation.pdf    # Exported PDF copy


Links

Data Repository: https://github.com/OleksandrKolesnichenko/food-nearby-delivery-analytics/tree/main/data

Tableau Public Dashboard: Add published Tableau Public URL after Step 3.12

Presentation: presentation/index.html (presentation/presentation.pdf)
