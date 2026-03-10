-- q7_daily_oi_pct_change.sql
-- Daily % change in aggregate open interest for the top 5 symbols by avg daily volume.
-- LAG result is materialised once in a CTE to avoid recalculating the window 3x.
WITH top_symbols AS (
    SELECT
        c.symbol_id,
        s.symbol_code,
        AVG(t.contracts) AS avg_volume
    FROM trade t
    JOIN contract c ON t.contract_id = c.contract_id
    JOIN symbol   s ON c.symbol_id   = s.symbol_id
    GROUP BY c.symbol_id, s.symbol_code
    ORDER BY avg_volume DESC
    LIMIT 5
),
daily_oi AS (
    SELECT
        s.symbol_code,
        t.trade_date,
        SUM(t.open_int) AS total_oi
    FROM trade t
    JOIN contract c ON t.contract_id = c.contract_id
    JOIN symbol   s ON c.symbol_id   = s.symbol_id
    WHERE c.symbol_id IN (SELECT symbol_id FROM top_symbols)
    GROUP BY s.symbol_code, t.trade_date
),
with_lag AS (
    SELECT
        symbol_code,
        trade_date,
        total_oi,
        LAG(total_oi) OVER (PARTITION BY symbol_code ORDER BY trade_date) AS prev_oi
    FROM daily_oi
)
SELECT
    symbol_code,
    trade_date,
    total_oi,
    prev_oi,
    ROUND(
        100.0 * (total_oi - prev_oi) / NULLIF(prev_oi, 0),
        2
    ) AS pct_change
FROM with_lag
ORDER BY symbol_code, trade_date;

-- Sample Output (PostgreSQL 18, BANKNIFTY, first 8 trading days):
-- symbol_code | trade_date | total_oi | prev_oi  | pct_change
-- ------------|------------|----------|----------|------------
-- BANKNIFTY   | 2019-08-01 | 22578020 | NULL     | NULL
-- BANKNIFTY   | 2019-08-02 | 12539060 | 22578020 | -44.46
-- BANKNIFTY   | 2019-08-05 | 15331360 | 12539060 |  22.27
-- BANKNIFTY   | 2019-08-06 | 16463540 | 15331360 |   7.38
-- BANKNIFTY   | 2019-08-07 | 18974540 | 16463540 |  15.25
-- BANKNIFTY   | 2019-08-08 | 22747300 | 18974540 |  19.88
-- BANKNIFTY   | 2019-08-09 | 12846340 | 22747300 | -43.53
-- BANKNIFTY   | 2019-08-13 | 16979620 | 12846340 |  32.17
-- (large drops on 2019-08-02 and 2019-08-09 correspond to weekly expiry roll-off)
