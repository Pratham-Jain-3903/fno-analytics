# F&O Multi-Exchange Database Design

A relational database for storing and analyzing high-volume Futures & Options data across multiple Indian exchanges (NSE, BSE, MCX). The schema is normalized to 3NF for data integrity, with indexing and partitioning strategies that keep analytical queries fast at 2.5M+ rows and beyond.

---

## ER Diagram

![ER Diagram](ERD/ER_diagram.png)

The schema has six tables organized around a central **contract** dimension:

- **exchange**, **symbol**, **instrument_type**, **expiry**  small lookup tables. Attributes shared across millions of rows are stored once here, keeping the fact table lean.
- **contract**  the unique definition of a tradable instrument: which symbol, on which exchange, of which type, at which strike and expiry. Every trade row references exactly one contract.
- **trade**  the fact table. One row = one day's OHLC + volume + open interest for one contract. Partitioned by `exchange_id` so NSE, BSE, and MCX data live in separate physical tables.

---

## Design Decisions

### Normalization (3NF)
Textual attributes like exchange name, instrument description, and symbol name are stored once in lookup tables  not repeated across 2.5M trade rows. This eliminates update anomalies and keeps the fact table narrow.

### Why Not a Star Schema?
A star schema would denormalize expiry dates and symbol names into the fact table. At 2.5M+ rows (targeting 10M+ for HFT workloads), that duplicates data significantly and makes schema changes (e.g. adding a new exchange) update-intensive. 3NF with proper indexing achieves comparable query speed without the redundancy cost.

### Multi-Exchange Support
`exchange` is a first-class dimension. Adding BSE or MCX data requires only inserting rows into `exchange` and loading data  no schema changes needed.

### Controlled Denormalization
`trade.exchange_id` is technically derivable via `trade → contract → exchange`. It is deliberately duplicated on `trade` to satisfy PostgreSQL's partitioning requirement (the partition key must be in the primary key). This is documented in the schema and enforced by the `unique_trade` constraint.

### Data Types & Constraints
- `NUMERIC(10,2)` for all prices and `NUMERIC(20,2)` for value-in-lakh  avoids float rounding errors on financial data.
- `CHECK (option_typ IN ('CE', 'PE', 'XX'))` and `CHECK (asset_class IN ('INDEX', 'STOCK', 'COMMODITY'))`  invalid values are rejected at the DB layer.
- `UNIQUE (contract_id, trade_date, exchange_id)` on `trade`  prevents duplicate daily rows during re-ingestion.

### Partitioning & Indexes
- **LIST partition** on `trade.exchange_id` → `trade_nse`, `trade_bse`, `trade_mcx`. Queries filtered by exchange scan one partition only.
- **BRIN indexes** on `trade_date` and `trade_timestamp`  tiny footprint (~1/100th of B-tree), effective for append-ordered time-series columns.
- **Composite B-tree** `(contract_id, trade_date)`  covers rolling window queries and time-series joins in one index.

---

## Queries

| File | Description |
|------|-------------|
| `q1_top10_oi_change.sql` | Top 10 symbols by OI change across exchanges, anchored to the last 30 days |
| `q2_rolling_stddev.sql` | 7-day rolling std dev of close prices for NIFTY options using `STDDEV() OVER (ROWS BETWEEN 6 PRECEDING AND CURRENT ROW)` |
| `q3_cross_exchange_avg.sql` | Average settle price  MCX Gold Futures vs NSE Equity Index Futures |
| `q4_option_chain_volume.sql` | Option chain view: volume and open interest split by CE/PE at each (expiry, strike) for NIFTY |
| `q5_max_volume_last30d.sql` | Top 10 highest-volume contracts in the last 30 days using `RANK()` window function |
| `q6_top5_oi_per_expiry.sql` | Top 5 strikes by open interest per expiry date, partitioned by CE/PE |
| `q7_daily_oi_pct_change.sql` | Daily % change in aggregate OI for top 5 symbols by volume; `LAG()` result materialized in a CTE to avoid triple window recalculation |

---

## Performance Optimization

**Query:** `q5_max_volume_last30d.sql`  finds top 10 contracts by volume over the last 30 trading days.

**Optimizations applied:**
- `idx_trade_date_brin` (BRIN) on `trade_date` enables fast range filtering on the append-ordered column.
- `idx_trade_contract_date` composite index covers the join between `trade` and `contract`.
- Adding `AND t.exchange_id = 1` activates **partition pruning**  the planner scans only `trade_nse` and skips `trade_bse` and `trade_mcx` entirely.

**Real `EXPLAIN ANALYZE` results on 2,533,210 rows (PostgreSQL 18):**

| Variant | Planning Time | Execution Time |
|---------|--------------|----------------|
| All exchanges (no pruning) | 19.2 ms | 1017.7 ms |
| NSE only (`exchange_id = 1`) | 1.2 ms | 879.2 ms |

The pruned variant also eliminates planning overhead from evaluating all three partition scans, which explains the 15× faster planning time.

Full plan output: [`sql/queries/q5_explain_analyze.txt`](sql/queries/q5_explain_analyze.txt) and [`sql/queries/q5_explain_analyze_pruned.txt`](sql/queries/q5_explain_analyze_pruned.txt).

---

## Scalability Notes

- For 10M+ rows (HFT ingestion), add **range sub-partitioning** on `trade_date` within each exchange partition. PostgreSQL supports nested partitioning natively.
- The ingestion notebook uses `COPY` via a staging table  the fastest bulk-load path in PostgreSQL, achieving ~55K rows/sec on this dataset.
- BRIN indexes scale better than B-tree on very large append-only tables: the `trade_date` BRIN index covers all partitions at a few KB of storage vs. tens of MB for an equivalent B-tree.

---

## Repository Structure

```
ERD/
  ER.sql                  dbdiagram.io source for the ER diagram
  ER_diagram.png          Exported ER diagram (PNG)

sql/
  ddl/
    create_tables.sql     Full schema: tables, partitions, indexes, constraints
  queries/
    q1_top10_oi_change.sql
    q2_rolling_stddev.sql
    q3_cross_exchange_avg.sql
    q4_option_chain_volume.sql
    q5_max_volume_last30d.sql
    q5_explain_analyze.txt          Real EXPLAIN ANALYZE output (full scan)
    q5_explain_analyze_pruned.txt   Real EXPLAIN ANALYZE output (partition pruned)
    q6_top5_oi_per_expiry.sql
    q7_daily_oi_pct_change.sql

notebooks/
  load_kaggle_data.ipynb  Ingests archive/3mfanddo.csv → PostgreSQL 18
                          Idempotent: safe to re-run on an already-loaded DB

docker/
  Dockerfile              PostgreSQL 18 image with schema auto-initialized
docker-compose.yml        Runs the DB locally on port 5432

archive/
  3mfanddo.csv            Source dataset (NSE F&O, 3 months, ~2.5M rows)

requirements.txt          Python dependencies for the ingestion notebook
```

---

## Quick Start

**1. Start the database**
```bash
docker compose up -d
```

**2. Verify schema** (runs automatically on first start)
```bash
docker exec fno_pg psql -U postgres -d fno_analytics -c "\dt"
```

**3. Install Python dependencies**
```bash
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
```

**4. Run the ingestion notebook**

Open `notebooks/load_kaggle_data.ipynb` and run all cells. The notebook is idempotent  re-running skips already-loaded rows without errors.

**5. Run a query**
```bash
docker exec fno_pg psql -U postgres -d fno_analytics \
  -f /dev/stdin < sql/queries/q1_top10_oi_change.sql
```

**Connection string:** `postgresql://postgres:postgres@localhost:5432/fno_analytics`
