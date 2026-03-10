-- q2_rolling_stddev.sql
-- 7-day rolling std dev of close prices for NIFTY options.
-- Window: ROWS BETWEEN 6 PRECEDING AND CURRENT ROW (7 rows = 7 trading days).
-- Partitioned by contract_id so each strike/expiry/type has an independent window.
WITH nifty_options AS (
    SELECT 
        c.contract_id,
        s.symbol_code,
        c.option_typ,
        c.strike_pr,
        e.expiry_date,
        t.trade_date,
        t.close
    FROM trade t
    JOIN contract c ON t.contract_id = c.contract_id
    JOIN symbol s ON c.symbol_id = s.symbol_id
    JOIN expiry e ON c.expiry_id = e.expiry_id
    WHERE s.symbol_code = 'NIFTY' 
      AND c.option_typ IN ('CE', 'PE')
)
SELECT 
    contract_id,
    symbol_code,
    option_typ,
    strike_pr,
    expiry_date,
    trade_date,
    close,
    ROUND(
        STDDEV(close) OVER (
            PARTITION BY contract_id 
            ORDER BY trade_date 
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        )::NUMERIC, 2
    ) AS rolling_stddev_7d
FROM nifty_options
ORDER BY contract_id, trade_date;

-- Sample Output (PostgreSQL 18, NIFTY CE options, first 8 rows):
-- contract_id | symbol_code | option_typ | strike_pr | expiry_date | trade_date | close   | rolling_stddev_7d
-- ------------|-------------|------------|-----------|-------------|------------|---------|------------------
-- 1607        | NIFTY       | CE         | 9600.00   | 2019-08-01  | 2019-08-01 | 1514.65 | NULL
-- 1608        | NIFTY       | CE         | 9650.00   | 2019-08-01  | 2019-08-01 | 1438.65 | NULL
-- 1609        | NIFTY       | CE         | 9700.00   | 2019-08-01  | 2019-08-01 | 1494.10 | NULL
-- 1610        | NIFTY       | CE         | 9750.00   | 2019-08-01  | 2019-08-01 | 1534.45 | NULL
-- 1611        | NIFTY       | CE         | 9800.00   | 2019-08-01  | 2019-08-01 | 1484.50 | NULL
-- 1612        | NIFTY       | CE         | 9850.00   | 2019-08-01  | 2019-08-01 | 1512.85 | NULL
-- 1613        | NIFTY       | CE         | 9900.00   | 2019-08-01  | 2019-08-01 | 1537.65 | NULL
-- 1614        | NIFTY       | CE         | 9950.00   | 2019-08-01  | 2019-08-01 | 1487.75 | NULL
-- (stddev is NULL for the first row of each contract — fewer than 2 data points in window)