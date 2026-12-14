# MetroEats Analytics Pipeline

End-to-end analytics engineering project for **MetroEats**, a food delivery platform: raw CSV export → profiling and 3NF normalization → star schema built with **dbt + DuckDB** → **Tableau** dashboard.

Author: Justin Hu · Northeastern University · Final Project (Milestones 1–4)

---

## 1. Project overview

MetroEats earns money three ways on every order: item revenue, a commission charged to the restaurant, and tips paid to drivers. The raw export mixes all three at different grains and has data-quality problems that silently inflate or drop revenue. This project builds a tested, dimensional pipeline so the business can answer:

1. **Is monthly revenue growing?** (trend + 3-month moving average)
2. **Which restaurants lead each cuisine, and how much commission do they actually earn us?**
3. **Which Gold and Silver customers have gone quiet for much longer than usual?** (actionable win-back list)
4. **Do higher loyalty tiers actually spend more?**

| Milestone | Deliverable |
|---|---|
| M1 | Data profiling, anomaly log, 3NF normalization (MySQL) |
| M2 | Analytical SQL on the 3NF schema (window functions, CTEs) |
| M3 | Star schema, SCD design, dbt project with 22 tests |
| M4 | Tableau dashboard, this README, presentation |

---

## 2. Data sources

Five CSV files exported from the MetroEats app (one extract, no change history), stored in `metroeats_dbt_submit/data/`:

| File | Rows | Grain |
|---|---|---|
| `orders.csv` | 5,011 | One row per order **line** (2,600 orders) |
| `customers.csv` | 200 | One row per customer |
| `restaurants.csv` | 42 | One row per restaurant |
| `menu_items.csv` | 150 | One row per menu item |
| `drivers.csv` | 30 | One row per driver |

Orders run from **2024-01-01 to 2025-02-04**. `customers_demo.csv` is a copy of `customers.csv` with one simulated change, used only for the SCD Type 2 demo (section 4).

### Data-quality issues found in profiling (M1) and how the pipeline handles them

| Issue | Impact if ignored | Handling |
|---|---|---|
| 62 lines with `quantity = 99` | Worth $85,523, nearly doubling real revenue | Flagged `is_quantity_outlier`; excluded by `is_reportable_sale` |
| `order_status` has 5 spellings of 2 values | DuckDB is case-sensitive; only 23.75% of raw lines match `'Delivered'` exactly | Normalized in `stg_orders`; `accepted_values` test |
| Tip repeated on every line of an order | Tips double counted ($5,803 → $11,163.50 in M2 query C2) | Tip moved to a separate order-grain fact, `fct_order` |
| Restaurants 41 and 42 are casing variants of 1 and 2 | Look like duplicates | Casing fixed in staging; different zips, so kept as separate branches grouped by `brand_name` |
| `discount` NULL on 15.6% of lines, unit undocumented | Net revenue unclear | Assumed dollars, NULL treated as 0; custom test fails if net goes negative |

---

## 3. Dimensional model

Kimball four-step design: **business process** = food order sales; **grain** = one row per order line; **dimensions** = who, where, what, who delivered, when; **facts** = additive dollar amounts.

```mermaid
erDiagram
    fct_order_line }o--|| dim_customer   : customer_key
    fct_order_line }o--|| dim_restaurant : restaurant_key
    fct_order_line }o--|| dim_item       : item_key
    fct_order_line }o--|| dim_driver     : driver_key
    fct_order_line }o--|| dim_date       : date_key
    fct_order      }o--|| dim_customer   : customer_key
    fct_order      }o--|| dim_restaurant : restaurant_key
    fct_order      }o--|| dim_driver     : driver_key
    fct_order      }o--|| dim_date       : date_key
```

![Star schema ERD](star_schema_erd.png)

Full ERD: `star_schema_erd.png` (source: `star_schema_erd.dbml`). DDL: `01_star_schema_ddl.sql`.

| Table | Grain | Rows | Key measures / attributes |
|---|---|---|---|
| `fct_order_line` | Order line | 5,011 | `quantity`, `gross_amount`, `discount_amount`, `net_amount`, `commission_amount`, `is_reportable_sale` |
| `fct_order` | Order | 2,600 | `tip_amount`, `line_count` |
| `dim_customer` | Customer version (SCD2) | 200 | `loyalty_tier`, city, state |
| `dim_restaurant` | Restaurant version (SCD2) | 42 | `cuisine`, `brand_name`, `commission_rate`, `is_active` |
| `dim_item` | Menu item | 150 | `item_category`, `price_band` |
| `dim_driver` | Driver | 30 | `vehicle_type`, `region`, `driver_status` |
| `dim_date` | Calendar day | 425 | `year_month`, `is_weekend`, `is_complete_month` |

**Why two fact tables:** tip is paid once per order. At line grain it would be repeated and double counted, so it lives in `fct_order`. `order_id`, `line_number`, `payment_method` and `order_status` stay on the facts as degenerate dimensions.

**Surrogate keys** are 32-character hashes (`macros/surrogate_key.sql`), so dbt rebuilds produce identical keys every run.

---

## 4. SCD decisions

| Dimension | Attribute | Type | Reason |
|---|---|---|---|
| `dim_customer` | `loyalty_tier` | **2** | Orders placed as Silver must stay in Silver revenue after an upgrade |
| `dim_customer` | zip, city, state | **2** | Past orders stay with the old city after a move |
| `dim_customer` | name, email, phone | 1 | Corrections; only the latest value matters |
| `dim_restaurant` | `commission_rate` | **2** | A new rate must not rewrite commission already earned |
| `dim_restaurant` | `is_active` | **2** | 11 inactive restaurants served 705 orders; history shows whether they were active then |
| `dim_restaurant` | name, brand, cuisine, location | 1 | Changes are typo fixes; a new location gets a new id |
| `dim_item`, `dim_driver` | all descriptive | 1 | Current descriptions only; price paid is already on the fact |
| `dim_date` | all | 0 | A day never changes |

Type 2 is implemented with **dbt snapshots** (`snapshots/snap_customers.sql`, `snap_restaurants.sql`) using the **check** strategy, because the source has no reliable `updated_at`. The change date comes from the `extract_date` var.

**Start of history:** each first version is backdated to `1900-01-01`. Using `signup_date` would have orphaned 45.2% of order lines that are dated before signup.

**Demo (M3):** customer 173, Mia Quinn, moves Silver → Gold in a simulated 2025-07-31 extract. The snapshot closes the Silver row (`expiration_date` 2025-07-30, `is_current = 'N'`) and opens a Gold row with a new key. Her 15 delivered orders ($765.20) stay under Silver, and total revenue is unchanged, so there is no double counting. The demo runs against a separate database file (`--target demo`) so it never touches the real tables.

---

## 5. dbt pipeline

```
metroeats_dbt_submit/
├── data/          raw CSVs (read directly as dbt sources)
├── models/
│   ├── staging/       5 views: clean, cast, normalize spellings
│   ├── intermediate/  2 views: order and order-line logic
│   └── marts/         7 tables: the star schema
├── snapshots/     2 SCD Type 2 snapshots
├── tests/         3 custom SQL tests
├── analyses/      Q1–Q3 analytical queries
└── macros/        surrogate_key
```

### DAG

```mermaid
flowchart LR
    subgraph sources[raw CSV sources]
        r1[orders]; r2[customers]; r3[restaurants]; r4[menu_items]; r5[drivers]
    end
    r1 --> s1[stg_orders]
    r2 --> s2[stg_customers]
    r3 --> s3[stg_restaurants]
    r4 --> s4[stg_menu_items]
    r5 --> s5[stg_drivers]
    s2 --> snapC[(snap_customers)]
    s3 --> snapR[(snap_restaurants)]
    s1 --> i1[int_order_lines]
    s1 --> i2[int_orders]
    snapC --> dC[dim_customer]
    s2 --> dC
    snapR --> dR[dim_restaurant]
    s3 --> dR
    s4 --> dI[dim_item]
    s5 --> dD[dim_driver]
    s1 --> dT[dim_date]
    i1 --> fL[fct_order_line]
    i2 --> fO[fct_order]
    dC --> fL; dR --> fL; dI --> fL; dD --> fL; dT --> fL
    dC --> fO; dR --> fO; dD --> fO; dT --> fO
```

To view the interactive DAG: `dbt docs generate --profiles-dir . && dbt docs serve --profiles-dir .`

Materializations: staging and intermediate are **views**; marts are **tables**.

---

## 6. Testing strategy

`dbt build` runs **22 tests**. Each test is annotated in the YAML with the specific business failure it prevents.

| Type | Count | Example of what it protects |
|---|---|---|
| `unique` | 7 | `fct_order.order_id`, so tips are never double counted again |
| `not_null` | 5 | `fct_order_line.customer_key`, which would be empty if two SCD versions left a date gap |
| `accepted_values` | 3 | `order_status` (case-sensitive DuckDB); `loyalty_tier` (a new spelling would open a false SCD2 version) |
| `relationships` | 4 | `item_key` → `dim_item`, because `item_category` exists only in the dimension |
| Custom SQL | 3 | Facts reconcile to source (5,011 lines, $182,668.14 gross, $6,587.50 tips); no overlapping customer versions; no negative net amounts |

The reconciliation test (`assert_facts_match_source.sql`) is the safety net for the whole model: any fan-out from an SCD2 join or lost line fails the build.

---

## 7. Dashboard

**Tableau Public:** [ALY6600 Final Report Dashboard](https://public.tableau.com/views/ALY6600_FinalReport_Dashboard/Dashboard1)

The dashboard reads only the **seven dbt mart tables**, never the raw CSVs. Because Tableau Public cannot connect to DuckDB, the marts are exported to CSV (section 9, step 4) and joined in Tableau with **relationships** on the surrogate keys (`fct_order` ↔ `fct_order_line` on `order_id`). Relationships aggregate each table at its own grain, so tips are not duplicated across order lines.

| View | Business question | Key finding |
|---|---|---|
| KPI cards | Platform totals | $86,176 revenue · $13,299 commission (15.4%) · 2,291 orders · $5,803 tips |
| Revenue trend | Is monthly revenue growing? | Flat: monthly revenue moves between $5.7K and $7.5K; the 3-month average shows no growth |
| Top restaurants | Which restaurants lead each cuisine, and what do they earn us? | Revenue rank ≠ commission rank: Smoke Stack #4 leads BBQ revenue but earns less commission than #2 (12% vs 20% rate) |
| Lapsing customers | Which Gold/Silver customers are going quiet? | Sofia Torres (Silver, Austin) usually orders every 22.7 days but has been silent 110 days (4.8×) |
| Revenue per customer by tier | Do higher tiers spend more? | No: Bronze $420 · Gold $425 · Silver $446 |

**Interactive filters:** `Cuisine` (dim_restaurant) and `Loyalty Tier` (dim_customer) apply to the KPIs, trend, restaurant and tier views. The lapsing list keeps its own Gold/Silver filter and full date range.

**Metric definitions used in Tableau**

```
Revenue        = SUM(IF [is_reportable_sale] THEN [gross_amount] END)
Commission     = SUM(IF [is_reportable_sale] THEN [commission_amount] END)
Tips           = SUM(IF order_status (fct_order) = "Delivered" THEN [tip_amount] END)
Revenue 3M MA  = IF INDEX() >= 3 THEN WINDOW_AVG([Revenue], -2, 0) END
Usual Gap Days = DATEDIFF('day', [First Order], [Last Order]) / ([Delivered Orders] - 1)
Silence Ratio  = [Days Silent] / [Usual Gap Days]
```

`Usual Gap Days` is mathematically equal to the average of consecutive gaps (the LAG approach in `analyses/q3_lapsing_customers.sql`), which lets Tableau compute it without a table calculation. The results match the dbt query exactly.

---

## 8. Assumptions and limitations

- **No real SCD2 history yet.** The source is a single extract, so every customer and restaurant has one version. The loyalty tier on the dashboard is effectively the *current* tier. Type 2 is proven only by the demo; history starts accumulating with the next extract.
- **Backdated first versions** (`1900-01-01`) assume each customer was always in today's tier and each restaurant always had today's commission rate. This is probably wrong for some of them.
- **Inactive entities:** 26% of revenue ($22,465) comes from restaurants now flagged inactive, and 868 of 2,600 orders were delivered by drivers now inactive. Without history, we can't tell when they became inactive. `driver_status` is Type 1; it should be Type 2.
- **Discount unit** is assumed to be dollars; NULL discounts (15.6%) are treated as 0, so total discount is a lower bound.
- **February 2025 is incomplete** (data ends 2025-02-04) and is excluded from the trend using `is_complete_month`.
- **`extract_date`** (2025-06-30) is assumed: the files carry no extract date.
- **Tableau Public** requires CSV export of the marts rather than a live DuckDB connection, so the dashboard is a snapshot of the last export.

---

## 9. Setup and run

**Requirements:** Python 3.9+, `dbt-duckdb`, `duckdb`; Tableau Desktop or Tableau Public (free).

```bash
# 1. Clone and enter the dbt project
git clone https://github.com/ChihChiaHu/ALY6600_metroeats-analytics.git
cd ALY6600_metroeats-analytics/metroeats_dbt_submit

# 2. Install (a virtual environment is recommended)
python -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install dbt-duckdb duckdb

# 3. Build everything: snapshots, 14 models, 22 tests
#    profiles.yml lives in this folder, so --profiles-dir . is required
dbt build --profiles-dir .
#    Expected: all models built, 22 tests PASS, metroeats.duckdb created

# 4. Export the star schema for Tableau
mkdir -p export
python -c "
import duckdb
c = duckdb.connect('metroeats.duckdb', read_only=True)
for t in ['fct_order_line','fct_order','dim_customer','dim_restaurant','dim_item','dim_driver','dim_date']:
    c.execute(f\"COPY {t} TO 'export/{t}.csv' (HEADER)\")
    print(t, c.execute(f'select count(*) from {t}').fetchone()[0])
"
```

Expected row counts: `fct_order_line` 5,011 · `fct_order` 2,600 · `dim_customer` 200 · `dim_restaurant` 42 · `dim_item` 150 · `dim_driver` 30 · `dim_date` 425.

**5. Open the dashboard:** open the workbook from Tableau Public (link in section 7), or rebuild it by connecting Tableau to `export/fct_order_line.csv`, adding the other six CSVs as related tables on their `*_key` columns (`fct_order` on `order_id`), and using the metric definitions above.

**SCD Type 2 demo (optional):** runs against `metroeats_demo.duckdb` only.

```bash
dbt build --profiles-dir . --target demo
dbt build --profiles-dir . --target demo --vars '{"customers_file": "customers_demo", "extract_date": "2025-07-31"}'
```

**Analytical queries:** `dbt compile --profiles-dir .` then run the compiled SQL in `target/compiled/metroeats/analyses/`.

---

## 10. Repository contents

| Path | Contents |
|---|---|
| `metroeats_dbt_submit/` | dbt project (models, snapshots, tests, analyses, data) |
| `01_star_schema_ddl.sql` | Star schema DDL |
| `03_analytical_queries.sql` | Q1–Q3 on the star schema |
| `star_schema_erd.png`, `.dbml` | ERD |
| `00_*` – `05_*.sql` | M1 profiling, anomaly checks and 3NF normalization (MySQL) |
| `Milestone * Report_Justin Hu.pdf` | Milestone reports with Design Decision Log and Evolution Notes |
