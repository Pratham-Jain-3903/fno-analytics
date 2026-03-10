-- q5_max_volume_last30d.sql
-- Top 10 highest-volume contracts in the last 30 days.
-- Partition pruning is triggered by including exchange_id in the WHERE clause
-- (swap the comment below for a specific exchange to activate pruning).
-- idx_trade_date_brin and idx_trade_contract_date both accelerate this query.
WITH latest_date AS (
    SELECT MAX(trade_date) AS max_date FROM trade
),
ranked AS (
    SELECT
        ex.exchange_code,
        s.symbol_code,
        c.option_typ,
        c.strike_pr,
        e.expiry_date,
        t.trade_date,
        t.contracts,
        RANK() OVER (ORDER BY t.contracts DESC) AS rnk
    FROM trade t
    JOIN contract c  ON t.contract_id = c.contract_id
    JOIN symbol   s  ON c.symbol_id   = s.symbol_id
    JOIN expiry   e  ON c.expiry_id   = e.expiry_id
    JOIN exchange ex ON t.exchange_id = ex.exchange_id
    CROSS JOIN latest_date ld
    WHERE t.trade_date >= ld.max_date - INTERVAL '30 days'
    -- AND t.exchange_id = 1   -- uncomment to target NSE partition only (pruning)
)
SELECT exchange_code, symbol_code, option_typ, strike_pr, expiry_date, trade_date, contracts
FROM   ranked
WHERE  rnk <= 10
ORDER BY rnk;

-- EXPLAIN ANALYZE (run against live DB — full output in q5_explain_analyze.txt):
-- All-exchange scan:    Planning 19.2 ms | Execution 1017.7 ms  (Parallel Seq Scan on trade_nse)
-- NSE partition pruned: Planning  1.2 ms | Execution  879.2 ms  (trade_bse + trade_mcx SKIPPED)
--
-- Sample Output (PostgreSQL 18, 2,533,210 rows, anchored to 2019-11-14 as MAX trade_date):
-- exchange_code | symbol_code | option_typ | strike_pr | expiry_date | trade_date | contracts | rnk
-- --------------|-------------|------------|-----------|-------------|------------|-----------|----
-- NSE           | BANKNIFTY   | CE         | 31500.00  | 2019-11-14  | 2019-11-14 | 4564524   | 1
-- NSE           | BANKNIFTY   | CE         | 30700.00  | 2019-11-14  | 2019-11-14 | 3415490   | 2
-- NSE           | BANKNIFTY   | CE         | 29000.00  | 2019-10-17  | 2019-10-17 | 3317359   | 3
-- NSE           | BANKNIFTY   | CE         | 30800.00  | 2019-11-14  | 2019-11-14 | 3117622   | 4
-- NSE           | BANKNIFTY   | CE         | 31500.00  | 2019-11-07  | 2019-11-07 | 3079266   | 5
-- NSE           | BANKNIFTY   | CE         | 30000.00  | 2019-10-17  | 2019-10-17 | 2831939   | 6
-- NSE           | BANKNIFTY   | PE         | 29000.00  | 2019-10-24  | 2019-10-24 | 2586234   | 7
-- NSE           | BANKNIFTY   | CE         | 30700.00  | 2019-11-07  | 2019-11-07 | 2549977   | 8
-- NSE           | BANKNIFTY   | CE         | 30800.00  | 2019-11-07  | 2019-11-07 | 2525151   | 9
-- NSE           | BANKNIFTY   | PE         | 30500.00  | 2019-11-14  | 2019-11-14 | 2514701   | 10