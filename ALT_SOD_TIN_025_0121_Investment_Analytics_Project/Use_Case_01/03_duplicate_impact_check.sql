-- =============================================================
-- Use Case 1: Impact of removing duplicate reference_code rows
-- Shows which references repeat and the naira value involved.
-- =============================================================

SET search_path TO investment_schema, public;

SELECT reference_code, status, txn_type, acct_no, amount, COUNT(*) OVER (PARTITION BY reference_code) AS copies
FROM wallet_transactions
WHERE reference_code IN (
    SELECT reference_code FROM wallet_transactions
    GROUP BY 1 HAVING COUNT(*) > 1)
ORDER BY reference_code, transaction_id;