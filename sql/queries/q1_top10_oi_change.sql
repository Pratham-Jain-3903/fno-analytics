-- q1_top10_oi_change.sql
-- Top 10 symbols by open interest change, broken down per exchange.
-- Anchored to the most recent 30 trading days to make the result actionable.
WITH recent_cutoff AS (
    SELECT MAX(trade_date) - INTERVAL '30 days' AS cutoff FROM trade
)
SELECT
    e.exchange_code,
    s.symbol_code,
    SUM(t.chg_in_oi)  AS total_oi_change,
    SUM(t.open_int)   AS latest_open_int
FROM trade t
JOIN contract c  ON t.contract_id  = c.contract_id
JOIN symbol   s  ON c.symbol_id    = s.symbol_id
JOIN exchange e  ON t.exchange_id  = e.exchange_id
CROSS JOIN recent_cutoff rc
WHERE t.trade_date >= rc.cutoff
GROUP BY e.exchange_code, s.symbol_code
ORDER BY total_oi_change DESC
LIMIT 10;

-- Sample Output (PostgreSQL 18, 2,533,210 rows, last 30 days anchored to 2019-11-14):
-- exchange_code | symbol_code | total_oi_change | latest_open_int
-- --------------|-------------|-----------------|------------------
-- NSE           | IDEA        | 687764000       | 18315976000
-- NSE           | NIFTY       | 169507575       | 2520057900
-- NSE           | ASHOKLEY    | 79606000        | 2386752000
-- NSE           | YESBANK     | 74146600        | 6493005200
-- NSE           | BANKNIFTY   | 66934740        | 336236600
-- NSE           | BHEL        | 62115200        | 2168119900
-- NSE           | TATAPOWER   | 57087000        | 1542807000
-- NSE           | PNB         | 54856100        | 3235606000
-- NSE           | GMRINFRA    | 50085000        | 3802275000
-- NSE           | SAIL        | 41409300        | 2555690400