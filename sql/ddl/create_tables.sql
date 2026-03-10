-- =====================================================
-- Database: fno_analytics
-- Run via: psql -U postgres -d fno_analytics -f create_tables.sql
-- Docker: placed in /docker-entrypoint-initdb.d/ — DB already created by
--         POSTGRES_DB env var, so CREATE DATABASE / \c not needed here.
-- =====================================================

-- -----------------------------------------------------
-- Table exchange
-- -----------------------------------------------------
CREATE TABLE exchange (
    exchange_id   SERIAL PRIMARY KEY,
    exchange_code VARCHAR(10) NOT NULL UNIQUE,
    exchange_name VARCHAR(50) NOT NULL
);

-- -----------------------------------------------------
-- Table instrument_type
-- -----------------------------------------------------
CREATE TABLE instrument_type (
    inst_type_id   SERIAL PRIMARY KEY,
    inst_type_code VARCHAR(10) NOT NULL UNIQUE,
    description    VARCHAR(100)
);

-- -----------------------------------------------------
-- Table symbol
-- -----------------------------------------------------
CREATE TABLE symbol (
    symbol_id    SERIAL PRIMARY KEY,
    symbol_code  VARCHAR(20) NOT NULL UNIQUE,
    symbol_name  VARCHAR(100),
    asset_class  VARCHAR(20) CHECK (asset_class IN ('INDEX', 'STOCK', 'COMMODITY'))
);

-- -----------------------------------------------------
-- Table expiry
-- -----------------------------------------------------
CREATE TABLE expiry (
    expiry_id   SERIAL PRIMARY KEY,
    expiry_date DATE NOT NULL UNIQUE
);

-- -----------------------------------------------------
-- Table contract
-- -----------------------------------------------------
CREATE TABLE contract (
    contract_id   SERIAL PRIMARY KEY,
    symbol_id     INT NOT NULL REFERENCES symbol(symbol_id),
    inst_type_id  INT NOT NULL REFERENCES instrument_type(inst_type_id),
    expiry_id     INT NOT NULL REFERENCES expiry(expiry_id),
    strike_pr     NUMERIC(10,2),          -- NULL for futures
    option_typ    CHAR(2) CHECK (option_typ IN ('CE', 'PE', 'XX')),  -- NULL for futures
    lot_size      INT      NOT NULL DEFAULT 1,
    exchange_id   INT NOT NULL REFERENCES exchange(exchange_id),
    CONSTRAINT unique_contract UNIQUE (symbol_id, inst_type_id, expiry_id, strike_pr, option_typ, exchange_id)
);

-- -----------------------------------------------------
-- Table trade (partitioned by exchange_id)
-- -----------------------------------------------------
CREATE TABLE trade (
    trade_id     BIGSERIAL,
    contract_id  INT NOT NULL REFERENCES contract(contract_id),
    exchange_id  INT NOT NULL REFERENCES exchange(exchange_id),
    trade_date   DATE NOT NULL,
    open         NUMERIC(10,2),
    high         NUMERIC(10,2),
    low          NUMERIC(10,2),
    close        NUMERIC(10,2),
    settle_pr    NUMERIC(10,2),
    contracts    BIGINT,
    val_inlakh   NUMERIC(20,2),
    open_int        BIGINT,
    chg_in_oi       BIGINT,
    trade_timestamp DATE,               -- source TIMESTAMP column (daily granularity in dataset)
    PRIMARY KEY (trade_id, exchange_id),  -- partition key must be in PK
    CONSTRAINT unique_trade UNIQUE (contract_id, trade_date, exchange_id)  -- prevent duplicate daily rows
) PARTITION BY LIST (exchange_id);

-- Create partitions for each exchange
CREATE TABLE trade_nse PARTITION OF trade FOR VALUES IN (1);
CREATE TABLE trade_bse PARTITION OF trade FOR VALUES IN (2);
CREATE TABLE trade_mcx PARTITION OF trade FOR VALUES IN (3);

-- Indexes on trade table
CREATE INDEX idx_trade_date ON trade (trade_date);
CREATE INDEX idx_trade_contract ON trade (contract_id);
CREATE INDEX idx_trade_open_int ON trade (open_int);

-- Composite indexes for common queries
CREATE INDEX idx_trade_date_exchange    ON trade (trade_date, exchange_id);
CREATE INDEX idx_trade_contract_date    ON trade (contract_id, trade_date);

-- BRIN indexes for time-ordered columns (low storage, fast range scans on append-ordered data)
CREATE INDEX idx_trade_date_brin            ON trade USING BRIN (trade_date);
CREATE INDEX idx_trade_timestamp_brin       ON trade USING BRIN (trade_timestamp);

-- Indexes on contract table
CREATE INDEX idx_contract_symbol ON contract (symbol_id);
CREATE INDEX idx_contract_expiry ON contract (expiry_id);
CREATE INDEX idx_contract_exchange ON contract (exchange_id);
CREATE INDEX idx_contract_type ON contract (inst_type_id);