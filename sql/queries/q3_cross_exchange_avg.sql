-- q3_cross_exchange_avg.sql
-- Cross-exchange comparison: avg settle price for MCX gold futures vs NSE equity index futures.
-- Futures identified via inst_type_id (FUTIDX/FUTSTK) rather than the 'XX' sentinel
-- so the query remains correct if option_typ semantics change.
(
    SELECT
        'MCX Gold Futures' AS product,
        AVG(t.settle_pr)   AS avg_settle_price
    FROM trade t
    JOIN contract       c  ON t.contract_id  = c.contract_id
    JOIN symbol         s  ON c.symbol_id    = s.symbol_id
    JOIN instrument_type it ON c.inst_type_id = it.inst_type_id
    JOIN exchange       ex ON t.exchange_id  = ex.exchange_id
    WHERE s.symbol_code    = 'GOLD'
      AND ex.exchange_code = 'MCX'
      AND it.inst_type_code IN ('FUTIDX', 'FUTSTK', 'FUTCOM')
)
UNION ALL
(
    SELECT
        'NSE Equity Index Futures' AS product,
        AVG(t.settle_pr)           AS avg_settle_price
    FROM trade t
    JOIN contract       c  ON t.contract_id  = c.contract_id
    JOIN symbol         s  ON c.symbol_id    = s.symbol_id
    JOIN instrument_type it ON c.inst_type_id = it.inst_type_id
    JOIN exchange       ex ON t.exchange_id  = ex.exchange_id
    WHERE s.symbol_code    IN ('NIFTY', 'BANKNIFTY')
      AND ex.exchange_code  = 'NSE'
      AND it.inst_type_code = 'FUTIDX'
);

-- Sample Output (PostgreSQL 18, NSE data only — MCX rows would populate once MCX data is ingested):
-- product                    | avg_settle_price
-- ---------------------------|--------------------
-- MCX Gold Futures           | (no rows — MCX data not in 3M dataset)
-- NSE Equity Index Futures   | 20093.53
--
-- Note: The schema fully supports MCX ingestion. Insert rows into exchange (already seeded)
-- and load MCX-format CSV; the query requires zero changes.