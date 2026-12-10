CREATE DATABASE FINANCIAL_RECONCILIATION_DB;
SHOW DATABASES;
USE FINANCIAL_RECONCILIATION_DB;

SELECT DATABASE();
CREATE TABLE internal_transactions (
    internal_payment_id VARCHAR(100),
    merchant_order_id VARCHAR(100),
    occurred_at DATETIME,
    gross_amount DECIMAL(15,2),
    currency VARCHAR(10),
    payment_status VARCHAR(50),
    payment_method VARCHAR(50),
    synthetic_customer_reference VARCHAR(100)
);

SHOW TABLES;

CREATE TABLE processor_transactions (
    processor_transaction_id VARCHAR(100),
    merchant_order_id VARCHAR(100),
    processor_event_type VARCHAR(50),
    processor_event_time DATETIME,
    gross_amount DECIMAL(15,2),
    fee_amount DECIMAL(15,2),
    net_amount DECIMAL(15,2),
    currency VARCHAR(10),
    settlement_batch_id VARCHAR(100),
    processor_status VARCHAR(50)
);

CREATE TABLE bank_settlements (
    bank_entry_id VARCHAR(100),
    settlement_batch_id VARCHAR(100),
    booked_at DATETIME,
    credited_amount DECIMAL(15,2),
    currency VARCHAR(10),
    bank_reference VARCHAR(100),
    description TEXT
);

CREATE TABLE expected_reconciliation (
    scenario_id VARCHAR(100),
    result VARCHAR(100),
    scope VARCHAR(100),
    work_key VARCHAR(255),
    settlement_batch_id VARCHAR(100),
    internal_payment_id VARCHAR(100),
    processor_transaction_id VARCHAR(100),
    bank_entry_id VARCHAR(100),
    expected_outcome VARCHAR(100),
    expected_reason_code VARCHAR(100),
    expected_difference_explanation TEXT
);

SELECT * FROM internal_transactions 
LIMIT 10;

SELECT * FROM processor_transactions
LIMIT 10;

SELECT * FROM bank_settlements
LIMIT 10;

ALTER TABLE expected_reconciliation
ADD COLUMN expected_difference
DECIMAL(12,2) NULL;

ALTER TABLE expected_reconciliation
MODIFY COLUMN expected_difference
VARCHAR(255) NULL;

SELECT * FROM expected_reconciliation
LIMIT 10;

SELECT COUNT(*) FROM expected_reconciliation;

SELECT 'internal_transactions' AS table_name,
       COUNT(*) AS total_rows
FROM internal_transactions

UNION ALL

SELECT 'processor_transactions',
       COUNT(*)
FROM processor_transactions

UNION ALL

SELECT 'bank_settlements',
       COUNT(*)
FROM bank_settlements

UNION ALL

SELECT 'expected_reconciliation',
       COUNT(*)
FROM expected_reconciliation;

SELECT
    COUNT(*) AS total_rows,
    SUM(internal_payment_id IS NULL) AS missing_payment_id,
    SUM(merchant_order_id IS NULL) AS missing_order_id,
    SUM(occurred_at IS NULL) AS missing_date,
    SUM(gross_amount IS NULL) AS missing_amount,
    SUM(currency IS NULL) AS missing_currency,
    SUM(payment_status IS NULL) AS missing_status
FROM internal_transactions;

SELECT
    internal_payment_id,
    COUNT(*) AS duplicate_count
FROM internal_transactions
GROUP BY internal_payment_id
HAVING COUNT(*) > 1;

SELECT
    processor_transaction_id,
    COUNT(*) AS duplicate_count
FROM processor_transactions
GROUP BY processor_transaction_id
HAVING COUNT(*) > 1;

SELECT
    bank_entry_id,
    COUNT(*) AS duplicate_count
FROM bank_settlements
GROUP BY bank_entry_id
HAVING COUNT(*) > 1;

SELECT
    scenario_id,
    COUNT(*) AS duplicate_count
FROM expected_reconciliation
GROUP BY scenario_id
HAVING COUNT(*) > 1;

SELECT
    i.internal_payment_id,
    i.merchant_order_id,
    i.gross_amount AS internal_amount,
    p.processor_transaction_id,
    p.gross_amount AS processor_amount,
    i.currency
FROM internal_transactions i
INNER JOIN processor_transactions p
ON i.merchant_order_id = p.merchant_order_id
LIMIT 10;

SELECT
    merchant_order_id,
    COUNT(*) AS total_count
FROM internal_transactions
GROUP BY merchant_order_id
HAVING COUNT(*) > 1;

SELECT
    merchant_order_id,
    COUNT(*) AS total_count
FROM processor_transactions
GROUP BY merchant_order_id
HAVING COUNT(*) > 1;

SELECT
    i.internal_payment_id,
    i.merchant_order_id,
    i.gross_amount AS internal_amount,
    p.gross_amount AS processor_amount,
    ROUND(i.gross_amount - p.gross_amount, 2) AS amount_difference,
    CASE
        WHEN ABS(i.gross_amount - p.gross_amount) < 0.01
            THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status
FROM internal_transactions i
INNER JOIN processor_transactions p
    ON i.merchant_order_id = p.merchant_order_id
WHERE i.currency = p.currency;

SELECT
    p.settlement_batch_id,
    p.total_net_amount,
    b.total_credited_amount,

    ROUND(
        p.total_net_amount - b.total_credited_amount,
        2
    ) AS amount_difference,

    CASE
        WHEN ABS(
            p.total_net_amount - b.total_credited_amount
        ) < 0.01
        THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status

FROM
(
    SELECT
        settlement_batch_id,
        SUM(net_amount) AS total_net_amount
    FROM processor_transactions
    GROUP BY settlement_batch_id
) p

INNER JOIN
(
    SELECT
        settlement_batch_id,
        SUM(credited_amount) AS total_credited_amount
    FROM bank_settlements
    GROUP BY settlement_batch_id
) b

ON p.settlement_batch_id = b.settlement_batch_id;

SELECT
    p.settlement_batch_id,
    SUM(p.net_amount) AS processor_net_amount,
    'Missing in Bank' AS reconciliation_status
FROM processor_transactions p
LEFT JOIN bank_settlements b
    ON p.settlement_batch_id = b.settlement_batch_id
WHERE b.settlement_batch_id IS NULL
GROUP BY p.settlement_batch_id;

SELECT
    b.settlement_batch_id,
    SUM(b.credited_amount) AS bank_credited_amount,
    'Missing in Processor' AS reconciliation_status
FROM bank_settlements b
LEFT JOIN processor_transactions p
    ON b.settlement_batch_id = p.settlement_batch_id
WHERE p.settlement_batch_id IS NULL
GROUP BY b.settlement_batch_id;

SELECT
    expected_outcome,
    COUNT(*) AS total_records
FROM expected_reconciliation
GROUP BY expected_outcome
ORDER BY total_records DESC;

SELECT
    expected_reason_code,
    COUNT(*) AS total_records
FROM expected_reconciliation
GROUP BY expected_reason_code
ORDER BY total_records DESC;

SELECT
    COUNT(*) AS total_rows,
    SUM(scenario_id IS NULL) AS missing_scenario_id,
    SUM(expected_outcome IS NULL) AS missing_outcome,
    SUM(expected_reason_code IS NULL) AS missing_reason_code,
    SUM(internal_payment_id IS NULL) AS missing_payment_id,
    SUM(processor_transaction_id IS NULL) AS missing_processor_id,
    SUM(bank_entry_id IS NULL) AS missing_bank_id
FROM expected_reconciliation;

SELECT
    e.scenario_id,
    e.expected_outcome,
    e.expected_reason_code,

    i.internal_payment_id,
    i.gross_amount AS internal_amount,

    p.processor_transaction_id,
    p.net_amount AS processor_net_amount,

    b.bank_entry_id,
    b.credited_amount AS bank_amount

FROM expected_reconciliation e

LEFT JOIN internal_transactions i
    ON e.internal_payment_id = i.internal_payment_id

LEFT JOIN processor_transactions p
    ON e.processor_transaction_id = p.processor_transaction_id

LEFT JOIN bank_settlements b
    ON e.bank_entry_id = b.bank_entry_id

LIMIT 20;

SELECT
    e.scenario_id,
    e.expected_outcome,

    CASE
        WHEN e.internal_payment_id IS NULL THEN 'Not Required'
        WHEN i.internal_payment_id IS NOT NULL THEN 'Found'
        ELSE 'Missing'
    END AS internal_status,

    CASE
        WHEN e.processor_transaction_id IS NULL THEN 'Not Required'
        WHEN p.processor_transaction_id IS NOT NULL THEN 'Found'
        ELSE 'Missing'
    END AS processor_status,

    CASE
        WHEN e.bank_entry_id IS NULL THEN 'Not Required'
        WHEN b.bank_entry_id IS NOT NULL THEN 'Found'
        ELSE 'Missing'
    END AS bank_status

FROM expected_reconciliation e

LEFT JOIN internal_transactions i
    ON e.internal_payment_id = i.internal_payment_id

LEFT JOIN processor_transactions p
    ON e.processor_transaction_id = p.processor_transaction_id

LEFT JOIN bank_settlements b
    ON e.bank_entry_id = b.bank_entry_id

LIMIT 20;

SELECT
    COUNT(*) AS total_scenarios,

    SUM(
        CASE WHEN e.internal_payment_id IS NOT NULL
        AND i.internal_payment_id IS NULL
        THEN 1 ELSE 0 END
    ) AS missing_internal,

    SUM(
        CASE WHEN e.processor_transaction_id IS NOT NULL
        AND p.processor_transaction_id IS NULL
        THEN 1 ELSE 0 END
    ) AS missing_processor,

    SUM(
        CASE WHEN e.bank_entry_id IS NOT NULL
        AND b.bank_entry_id IS NULL
        THEN 1 ELSE 0 END
    ) AS missing_bank

FROM expected_reconciliation e

LEFT JOIN internal_transactions i
    ON e.internal_payment_id = i.internal_payment_id

LEFT JOIN processor_transactions p
    ON e.processor_transaction_id = p.processor_transaction_id

LEFT JOIN bank_settlements b
    ON e.bank_entry_id = b.bank_entry_id;
    
CREATE OR REPLACE VIEW reconciliation_view AS
SELECT
    e.scenario_id,
    e.expected_outcome,
    e.expected_reason_code,
    i.internal_payment_id,
    i.gross_amount AS internal_amount,
    p.processor_transaction_id,
    p.net_amount AS processor_net_amount,
    b.bank_entry_id,
    b.credited_amount AS bank_amount,
    ROUND(p.net_amount - b.credited_amount, 2)
        AS amount_difference
FROM expected_reconciliation e
LEFT JOIN internal_transactions i
    ON e.internal_payment_id = i.internal_payment_id
LEFT JOIN processor_transactions p
    ON e.processor_transaction_id = p.processor_transaction_id
LEFT JOIN bank_settlements b
    ON e.bank_entry_id = b.bank_entry_id;

SELECT
     COUNT(*) AS
total_reconciliation_records
FROM reconciliation_view;

SELECT *
FROM reconciliation_view
LIMIT 10;

SELECT
    expected_outcome,
    COUNT(*) AS total_records
FROM reconciliation_view
GROUP BY expected_outcome
ORDER BY total_records DESC;
    
SELECT
    scenario_id,
    internal_amount,
    processor_net_amount,
    bank_amount,
    amount_difference,

    CASE
        WHEN processor_net_amount IS NULL
            THEN 'Missing Processor'
        WHEN bank_amount IS NULL
            THEN 'Missing Bank'
        WHEN ABS(amount_difference) < 0.01
            THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status

FROM reconciliation_view;

SELECT
    CASE
        WHEN processor_net_amount IS NULL
            THEN 'Missing Processor'
        WHEN bank_amount IS NULL
            THEN 'Missing Bank'
        WHEN ABS(amount_difference) < 0.01
            THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status,

    COUNT(*) AS total_records

FROM reconciliation_view

GROUP BY reconciliation_status
ORDER BY total_records DESC;

SELECT
    CASE
        WHEN processor_net_amount IS NULL THEN 'Missing Processor'
        WHEN bank_amount IS NULL THEN 'Missing Bank'
        WHEN ABS(amount_difference) < 0.01 THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status,
    COUNT(*) AS total_records
FROM reconciliation_view
GROUP BY reconciliation_status
ORDER BY total_records DESC;

SELECT
    scenario_id,
    expected_reason_code,
    internal_amount,
    processor_net_amount,
    bank_amount,
    amount_difference
FROM reconciliation_view
WHERE processor_net_amount IS NOT NULL
  AND bank_amount IS NOT NULL
  AND ABS(amount_difference) >= 0.01
ORDER BY ABS(amount_difference) DESC
LIMIT 20;

SELECT
    scenario_id,
    expected_reason_code,
    processor_transaction_id,
    processor_net_amount,
    bank_entry_id
FROM reconciliation_view
WHERE processor_net_amount IS NOT NULL
  AND bank_amount IS NULL
LIMIT 20;

SELECT
    scenario_id,
    expected_reason_code,
    internal_payment_id,
    internal_amount,
    processor_transaction_id,
    bank_entry_id,
    bank_amount
FROM reconciliation_view
WHERE processor_net_amount IS NULL
LIMIT 20;

SELECT
    expected_reason_code,
    COUNT(*) AS total_records
FROM reconciliation_view
WHERE expected_reason_code IS NOT NULL
GROUP BY expected_reason_code
ORDER BY total_records DESC;

SELECT
    expected_outcome,
    COUNT(*) AS total_records
FROM reconciliation_view
WHERE expected_outcome IS NOT NULL
GROUP BY expected_outcome
ORDER BY total_records DESC;

SELECT
    p.settlement_batch_id,
    ROUND(p.processor_total, 2) AS processor_total,
    ROUND(b.bank_total, 2) AS bank_total,
    ROUND(p.processor_total - b.bank_total, 2) AS amount_difference,
    CASE
        WHEN b.bank_total IS NULL THEN 'Missing in Bank'
        WHEN ABS(p.processor_total - b.bank_total) < 0.01 THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status
FROM
(
    SELECT
        settlement_batch_id,
        SUM(net_amount) AS processor_total
    FROM processor_transactions
    GROUP BY settlement_batch_id
) p
LEFT JOIN
(
    SELECT
        settlement_batch_id,
        SUM(credited_amount) AS bank_total
    FROM bank_settlements
    GROUP BY settlement_batch_id
) b
ON p.settlement_batch_id = b.settlement_batch_id
ORDER BY ABS(p.processor_total - b.bank_total) DESC;

CREATE OR REPLACE VIEW settlement_summary_view AS
SELECT
    p.settlement_batch_id,
    ROUND(p.processor_total, 2) AS processor_total,
    ROUND(b.bank_total, 2) AS bank_total,
    ROUND(p.processor_total - b.bank_total, 2) AS amount_difference,
    CASE
        WHEN b.bank_total IS NULL THEN 'Missing in Bank'
        WHEN ABS(p.processor_total - b.bank_total) < 0.01 THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status
FROM
(
    SELECT settlement_batch_id, SUM(net_amount) AS processor_total
    FROM processor_transactions
    GROUP BY settlement_batch_id
) p
LEFT JOIN
(
    SELECT settlement_batch_id, SUM(credited_amount) AS bank_total
    FROM bank_settlements
    GROUP BY settlement_batch_id
) b
ON p.settlement_batch_id = b.settlement_batch_id;

SELECT
    reconciliation_status,
    COUNT(*) AS total_batches,
    ROUND(SUM(ABS(amount_difference)), 2) AS total_difference
FROM settlement_summary_view
GROUP BY reconciliation_status
ORDER BY total_batches DESC;

SELECT
    b.settlement_batch_id,
    b.bank_total
FROM
(
    SELECT
        settlement_batch_id,
        SUM(credited_amount) AS bank_total
    FROM bank_settlements
    GROUP BY settlement_batch_id
) b
LEFT JOIN
(
    SELECT DISTINCT settlement_batch_id
    FROM processor_transactions
) p
ON b.settlement_batch_id = p.settlement_batch_id
WHERE p.settlement_batch_id IS NULL;

SELECT
    settlement_batch_id,
    COUNT(*) AS total_processor_transactions,
    ROUND(SUM(gross_amount), 2) AS total_gross_amount,
    ROUND(SUM(fee_amount), 2) AS total_fees,
    ROUND(SUM(net_amount), 2) AS total_net_amount
FROM processor_transactions
GROUP BY settlement_batch_id
ORDER BY total_net_amount DESC;

SELECT
    settlement_batch_id,
    COUNT(*) AS total_bank_entries,
    ROUND(SUM(credited_amount), 2) AS total_credited_amount
FROM bank_settlements
GROUP BY settlement_batch_id
ORDER BY total_credited_amount DESC;

SELECT 'Internal Transactions' AS table_name, COUNT(*) AS total_rows
FROM internal_transactions

UNION ALL

SELECT 'Processor Transactions', COUNT(*)
FROM processor_transactions

UNION ALL

SELECT 'Bank Settlements', COUNT(*)
FROM bank_settlements

UNION ALL

SELECT 'Expected Reconciliation', COUNT(*)
FROM expected_reconciliation;

CREATE OR REPLACE VIEW powerbi_reconciliation_report AS
SELECT
    scenario_id,
    expected_outcome,
    expected_reason_code,
    internal_payment_id,
    internal_amount,
    processor_transaction_id,
    processor_net_amount,
    bank_entry_id,
    bank_amount,
    amount_difference,
    CASE
        WHEN processor_net_amount IS NULL THEN 'Missing Processor'
        WHEN bank_amount IS NULL THEN 'Missing Bank'
        WHEN ABS(amount_difference) < 0.01 THEN 'Matched'
        ELSE 'Amount Mismatch'
    END AS reconciliation_status
FROM reconciliation_view;

SELECT *
FROM powerbi_reconciliation_report
LIMIT 10;

SELECT
    reconciliation_status,
    COUNT(*) AS total_records,
    ROUND(SUM(ABS(amount_difference)), 2) AS total_amount_difference
FROM powerbi_reconciliation_report
GROUP BY reconciliation_status
ORDER BY total_records DESC;

SELECT
    DATE_FORMAT(occurred_at, '%Y-%m') AS transaction_month,
    COUNT(*) AS total_transactions,
    ROUND(SUM(gross_amount), 2) AS total_transaction_amount,
    ROUND(AVG(gross_amount), 2) AS average_transaction_amount
FROM internal_transactions
WHERE occurred_at IS NOT NULL
GROUP BY DATE_FORMAT(occurred_at, '%Y-%m')
ORDER BY transaction_month;

SELECT
    DATE_FORMAT(processor_event_time, '%Y-%m') AS transaction_month,
    COUNT(*) AS total_transactions,
    ROUND(SUM(gross_amount), 2) AS total_gross_amount,
    ROUND(SUM(fee_amount), 2) AS total_fees,
    ROUND(SUM(net_amount), 2) AS total_net_amount
FROM processor_transactions
WHERE processor_event_time IS NOT NULL
GROUP BY DATE_FORMAT(processor_event_time, '%Y-%m')
ORDER BY transaction_month;

SELECT
    DATE_FORMAT(booked_at, '%Y-%m') AS settlement_month,
    COUNT(*) AS total_bank_entries,
    ROUND(SUM(credited_amount), 2) AS total_credited_amount,
    ROUND(AVG(credited_amount), 2) AS average_credit_amount
FROM bank_settlements
WHERE booked_at IS NOT NULL
GROUP BY DATE_FORMAT(booked_at, '%Y-%m')
ORDER BY settlement_month;

SELECT
    payment_status,
    COUNT(*) AS total_transactions,
    ROUND(SUM(gross_amount), 2) AS total_amount,
    ROUND(AVG(gross_amount), 2) AS average_amount
FROM internal_transactions
GROUP BY payment_status
ORDER BY total_transactions DESC;

SELECT
    processor_status,
    COUNT(*) AS total_transactions,
    ROUND(SUM(gross_amount), 2) AS total_gross_amount,
    ROUND(SUM(fee_amount), 2) AS total_fees,
    ROUND(SUM(net_amount), 2) AS total_net_amount
FROM processor_transactions
GROUP BY processor_status
ORDER BY total_transactions DESC;

SELECT
    currency,
    COUNT(*) AS total_transactions,
    ROUND(SUM(gross_amount), 2) AS total_gross_amount,
    ROUND(SUM(fee_amount), 2) AS total_fees,
    ROUND(SUM(net_amount), 2) AS total_net_amount
FROM processor_transactions
GROUP BY currency
ORDER BY total_net_amount DESC;
