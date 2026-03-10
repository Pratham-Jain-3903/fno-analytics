-- q6_top5_oi_per_expiry.sql
-- Top 5 strikes by total open interest for NIFTY options, per expiry date.
-- Uses ROW_NUMBER so ties at rank 5 don't bleed extra rows; swap for RANK() if ties should be preserved.
WITH oi_ranked AS (
    SELECT
        e.expiry_date,
        c.strike_pr,
        c.option_typ,
        SUM(t.open_int) AS total_oi,
        ROW_NUMBER() OVER (
            PARTITION BY e.expiry_date, c.option_typ
            ORDER BY SUM(t.open_int) DESC
        ) AS rn
    FROM trade t
    JOIN contract c ON t.contract_id = c.contract_id
    JOIN symbol   s ON c.symbol_id   = s.symbol_id
    JOIN expiry   e ON c.expiry_id   = e.expiry_id
    WHERE s.symbol_code   = 'NIFTY'
      AND c.option_typ   IN ('CE', 'PE')
    GROUP BY e.expiry_date, c.strike_pr, c.option_typ
)
SELECT
    expiry_date,
    option_typ,
    strike_pr,
    total_oi
FROM oi_ranked
WHERE rn <= 5
ORDER BY expiry_date, option_typ, rn;

-- Sample Output (PostgreSQL 18, NIFTY, first 2 expiries):
-- expiry_date | option_typ | strike_pr | total_oi
-- ------------|------------|-----------|----------
-- 2019-08-01  | CE         | 11000.00  | 4094400
-- 2019-08-01  | CE         | 11100.00  | 3502500
-- 2019-08-01  | CE         | 11200.00  | 2571825
-- 2019-08-01  | CE         | 11050.00  | 2459925
-- 2019-08-01  | CE         | 11300.00  | 2167050
-- 2019-08-01  | PE         | 10900.00  | 2163075
-- 2019-08-01  | PE         | 10950.00  | 1009725
-- 2019-08-01  | PE         | 10850.00  |  667125
-- 2019-08-01  | PE         | 10800.00  |  586275
-- 2019-08-01  | PE         | 10700.00  |  337950
-- 2019-08-08  | CE         | 11200.00  | 13634400
-- 2019-08-08  | CE         | 11100.00  | 12163200
-- 2019-08-08  | PE         | 10800.00  | 9017775
-- 2019-08-08  | PE         | 11000.00  | 7842000
-- ...
