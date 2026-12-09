-- =============================================================
-- Use Case 6: Monthly trend by funding channel
-- Same deposit logic as script 01 (deposits only, de-duplicated).
-- Scope: CARD and BANK_TRANSFER only. INTRA_CUSTOMER_TRANSFER has a
-- median of about 1 deposit per month, so monthly rates would be
-- meaningless; it is covered in the overall summary instead.
-- Rates are per attempt, with attempts shown so thin months are visible.
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_txn AS (
    SELECT transaction_id, txn_type, payment_source, amount,
           TO_DATE(value_date, 'DD/MM/YYYY') AS txn_date,
           reference_code, status
    FROM wallet_transactions
),
txn_ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY reference_code
                              ORDER BY transaction_id) AS rn
    FROM v_txn
),
deposits AS (
    SELECT * FROM txn_ranked
    WHERE rn = 1
      AND txn_type = 'DEPOSIT'
      AND payment_source IN ('CARD', 'BANK_TRANSFER')
)
SELECT TO_CHAR(txn_date, 'YYYY-MM')                                AS month,
       payment_source,
       COUNT(*)                                                    AS deposit_attempts,
       COUNT(*) FILTER (WHERE status = 'SUCCESSFUL')               AS successful,
       COUNT(*) FILTER (WHERE status = 'FAILED')                   AS failed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'SUCCESSFUL') / COUNT(*), 2) AS success_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'FAILED')     / COUNT(*), 2) AS failure_rate_pct,
       ROUND(COALESCE(SUM(amount) FILTER (WHERE status = 'SUCCESSFUL'), 0), 2)   AS successful_value
FROM deposits
GROUP BY 1, 2
ORDER BY 1, 2;