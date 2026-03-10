CREATE TABLE "exchange" (
  "exchange_id" integer PRIMARY KEY,
  "exchange_code" varchar(10) UNIQUE NOT NULL,
  "exchange_name" varchar(50) NOT NULL
);

CREATE TABLE "instrument_type" (
  "inst_type_id" integer PRIMARY KEY,
  "inst_type_code" varchar(10) UNIQUE NOT NULL,
  "description" varchar(100)
);

CREATE TABLE "symbol" (
  "symbol_id" integer PRIMARY KEY,
  "symbol_code" varchar(20) UNIQUE NOT NULL,
  "symbol_name" varchar(100),
  "asset_class" varchar(20)
);

CREATE TABLE "expiry" (
  "expiry_id" integer PRIMARY KEY,
  "expiry_date" date UNIQUE NOT NULL
);

CREATE TABLE "contract" (
  "contract_id" integer PRIMARY KEY,
  "symbol_id" integer NOT NULL,
  "inst_type_id" integer NOT NULL,
  "expiry_id" integer NOT NULL,
  "strike_pr" numeric(10,2) NOT NULL,
  "option_typ" char(2) NOT NULL,
  "exchange_id" integer NOT NULL
);

CREATE TABLE "trade" (
  "trade_id" bigserial PRIMARY KEY,
  "contract_id" integer NOT NULL,
  "exchange_id" integer NOT NULL,
  "trade_date" date NOT NULL,
  "open" numeric(10,2),
  "high" numeric(10,2),
  "low" numeric(10,2),
  "close" numeric(10,2),
  "settle_pr" numeric(10,2),
  "contracts" bigint,
  "val_inlakh" numeric(20,2),
  "open_int" bigint,
  "chg_in_oi" bigint
);

CREATE UNIQUE INDEX "unique_contract" ON "contract" ("symbol_id", "inst_type_id", "expiry_id", "strike_pr", "option_typ", "exchange_id");

CREATE INDEX ON "contract" ("symbol_id");

CREATE INDEX ON "contract" ("expiry_id");

CREATE INDEX ON "contract" ("exchange_id");

CREATE INDEX ON "contract" ("inst_type_id");

CREATE INDEX ON "trade" ("trade_date");

CREATE INDEX ON "trade" ("contract_id");

CREATE INDEX ON "trade" ("open_int");

CREATE INDEX "idx_trade_date_exchange" ON "trade" ("trade_date", "exchange_id");

CREATE INDEX "idx_trade_contract_date" ON "trade" ("contract_id", "trade_date");

ALTER TABLE "contract" ADD FOREIGN KEY ("symbol_id") REFERENCES "symbol" ("symbol_id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contract" ADD FOREIGN KEY ("inst_type_id") REFERENCES "instrument_type" ("inst_type_id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contract" ADD FOREIGN KEY ("expiry_id") REFERENCES "expiry" ("expiry_id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contract" ADD FOREIGN KEY ("exchange_id") REFERENCES "exchange" ("exchange_id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "trade" ADD FOREIGN KEY ("contract_id") REFERENCES "contract" ("contract_id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "trade" ADD FOREIGN KEY ("exchange_id") REFERENCES "exchange" ("exchange_id") DEFERRABLE INITIALLY IMMEDIATE;

-- Defer constraint checking for INSERT
-- BEGIN;
-- SET CONSTRAINTS ALL DEFERRED;

-- INSERT INTO "exchange" ("exchange_id", "exchange_code", "exchange_name")
-- VALUES
--   (1, 'NSE', 'National Stock Exchange'),
--   (2, 'BSE', 'Bombay Stock Exchange'),
--   (3, 'MCX', 'Multi Commodity Exchange');
-- INSERT INTO "instrument_type" ("inst_type_id", "inst_type_code", "description")
-- VALUES
--   (1, 'FUTIDX', 'Index Futures'),
--   (2, 'FUTSTK', 'Stock Futures'),
--   (3, 'OPTIDX', 'Index Options'),
--   (4, 'OPTSTK', 'Stock Options');
-- INSERT INTO "symbol" ("symbol_id", "symbol_code", "symbol_name", "asset_class")
-- VALUES
--   (1, 'NIFTY', 'Nifty 50', 'INDEX'),
--   (2, 'BANKNIFTY', 'Bank Nifty', 'INDEX'),
--   (3, 'NIFTYIT', 'Nifty IT', 'INDEX'),
--   (4, 'ACC', 'ACC Ltd', 'STOCK'),
--   (5, 'ADANIENT', 'Adani Enterprises', 'STOCK'),
--   (6, 'ADANIPORTS', 'Adani Ports', 'STOCK'),
--   (7, 'ADANIPOWER', 'Adani Power', 'STOCK'),
--   (8, 'GOLD', 'Gold', 'COMMODITY');
-- INSERT INTO "expiry" ("expiry_id", "expiry_date")
-- VALUES
--   (1, '2019-08-29'),
--   (2, '2019-09-26'),
--   (3, '2019-10-31');
-- INSERT INTO "contract" ("contract_id", "symbol_id", "inst_type_id", "expiry_id", "strike_pr", "option_typ", "exchange_id")
-- VALUES
--   (101, 2, 1, 1, 0, 'XX', 1),
--   (102, 2, 1, 2, 0, 'XX', 1),
--   (103, 2, 1, 3, 0, 'XX', 1),
--   (104, 1, 1, 1, 0, 'XX', 1),
--   (105, 1, 1, 2, 0, 'XX', 1),
--   (106, 1, 1, 3, 0, 'XX', 1),
--   (107, 3, 1, 1, 0, 'XX', 1),
--   (108, 3, 1, 2, 0, 'XX', 1),
--   (109, 3, 1, 3, 0, 'XX', 1),
--   (110, 4, 2, 1, 0, 'XX', 1),
--   (111, 4, 2, 2, 0, 'XX', 1),
--   (112, 4, 2, 3, 0, 'XX', 1),
--   (113, 5, 2, 1, 0, 'XX', 1),
--   (114, 5, 2, 2, 0, 'XX', 1),
--   (115, 5, 2, 3, 0, 'XX', 1),
--   (116, 6, 2, 1, 0, 'XX', 1),
--   (117, 6, 2, 2, 0, 'XX', 1),
--   (118, 6, 2, 3, 0, 'XX', 1),
--   (119, 7, 2, 1, 0, 'XX', 1),
--   (120, 7, 2, 2, 0, 'XX', 1),
--   (121, 7, 2, 3, 0, 'XX', 1);
-- INSERT INTO "trade" ("trade_id", "contract_id", "exchange_id", "trade_date", "open", "high", "low", "close", "settle_pr", "contracts", "val_inlakh", "open_int", "chg_in_oi")
-- VALUES
--   (160393, 101, 1, '2019-08-01', 28805.65, 28924, 28140.55, 28499.3, 28499.3, 214569, 1225914.96, 1675780, 234640),
--   (160394, 102, 1, '2019-08-01', 28926.4, 29030.55, 28251.7, 28611.45, 28611.45, 2484, 14245.95, 51400, -80),
--   (160395, 103, 1, '2019-08-01', 29000, 29105, 28355.55, 28699.05, 28699.05, 598, 3434.43, 9460, 4860),
--   (160396, 104, 1, '2019-08-01', 11098.4, 11098.4, 10901.1, 11015.35, 11015.35, 199881, 1650955.24, 19001400, 1339200),
--   (160397, 105, 1, '2019-08-01', 11136.35, 11145.2, 10955, 11066.6, 11066.6, 5283, 43841.57, 893625, 66750),
--   (160398, 106, 1, '2019-08-01', 11175, 11185.95, 10991.45, 11101.6, 11101.6, 1530, 12746.44, 115725, 47775),
--   (160399, 107, 1, '2019-08-01', 15670, 15670, 15350, 15423, 15423, 159, 1230.09, 13850, 0),
--   (160400, 108, 1, '2019-08-01', 15539, 15545, 15539, 15542, 15542, 2, 15.54, 100, 100),
--   (160401, 109, 1, '2019-08-01', 0, 0, 0, 15754, 15585, 0, 0, 0, 0),
--   (160402, 110, 1, '2019-08-01', 1547.1, 1555.4, 1506.4, 1522.65, 1522.65, 3536, 21691.65, 2292000, 63200),
--   (160403, 111, 1, '2019-08-01', 1558.7, 1558.7, 1518.65, 1528, 1528, 20, 123.28, 10800, 3600),
--   (160404, 112, 1, '2019-08-01', 0, 0, 0, 1613.85, 1540.3, 0, 0, 0, 0),
--   (160405, 113, 1, '2019-08-01', 127.15, 129.25, 122.95, 125.7, 125.7, 2172, 10902.58, 29472000, 24000),
--   (160406, 114, 1, '2019-08-01', 129.1, 129.1, 123.4, 125.8, 125.8, 23, 115.1, 224000, 0),
--   (160407, 115, 1, '2019-08-01', 129.95, 130, 126.65, 126.65, 126.65, 5, 25.84, 20000, 20000),
--   (160408, 116, 1, '2019-08-01', 376, 379.4, 368.25, 373.25, 373.25, 2337, 21794.16, 14905000, -295000),
--   (160409, 117, 1, '2019-08-01', 379, 379.35, 370, 374.75, 374.75, 83, 779.18, 177500, 50000),
--   (160410, 118, 1, '2019-08-01', 0, 0, 0, 386.35, 377.25, 0, 0, 5000, 0),
--   (160411, 119, 1, '2019-08-01', 60.65, 61.2, 58.15, 59.5, 59.5, 1348, 16039.42, 110860000, -960000),
--   (160412, 120, 1, '2019-08-01', 58.95, 60.35, 58.8, 59.75, 59.75, 16, 189.95, 380000, 40000),
--   (160413, 121, 1, '2019-08-01', 0, 0, 0, 63.25, 60.4, 0, 0, 0, 0);

-- SET CONSTRAINTS ALL IMMEDIATE;
-- COMMIT;