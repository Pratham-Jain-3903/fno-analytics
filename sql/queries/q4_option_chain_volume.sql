-- q4_option_chain_volume.sql
-- Option chain summary for NIFTY: volume and open interest split by CE/PE
-- at each (expiry, strike) — the standard option chain view.
SELECT
    ex.exchange_code,
    s.symbol_code,
    e.expiry_date,
    c.strike_pr,
    c.option_typ,
    SUM(t.contracts) AS total_volume,
    SUM(t.open_int)  AS total_open_int,
    SUM(t.val_inlakh) AS total_val_inlakh
FROM trade t
JOIN contract c  ON t.contract_id = c.contract_id
JOIN expiry   e  ON c.expiry_id   = e.expiry_id
JOIN symbol   s  ON c.symbol_id   = s.symbol_id
JOIN exchange ex ON t.exchange_id = ex.exchange_id
WHERE c.option_typ IN ('CE', 'PE')
  AND s.symbol_code = 'NIFTY'
GROUP BY ex.exchange_code, s.symbol_code, e.expiry_date, c.strike_pr, c.option_typ
ORDER BY e.expiry_date, c.strike_pr, c.option_typ;

-- Sample Output (PostgreSQL 18, NIFTY, first 10 rows ordered by expiry/strike/type):
-- exchange_code | symbol_code | expiry_date | strike_pr | option_typ | total_volume | total_open_int | total_val_inlakh
-- --------------|-------------|-------------|-----------|------------|--------------|----------------|------------------
-- NSE           | NIFTY       | 2019-08-01  |  9600.00  | CE         |            0 |              0 |             0.00
-- NSE           | NIFTY       | 2019-08-01  |  9600.00  | PE         |           10 |            750 |            72.00
-- NSE           | NIFTY       | 2019-08-01  |  9700.00  | CE         |            0 |              0 |             0.00
-- NSE           | NIFTY       | 2019-08-01  |  9700.00  | PE         |           63 |           4725 |           458.32
-- NSE           | NIFTY       | 2019-08-08  |  9800.00  | CE         |           16 |           1875 |           117.60
-- ...