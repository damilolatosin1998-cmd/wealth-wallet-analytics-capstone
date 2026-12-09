-- =============================================================
-- Use Case 6: Funding Channel Performance (overall)
-- Question: Which funding channel converts best, and where is the
--           failure rate concentrated?
--
-- Method:
--   1. Deposits only (txn_type = 'DEPOSIT'): funding = money coming in.
--   2. One row per reference_code (gateway retries are exact copies).
--   3. success/failure/pending rates use ALL attempts as the base.
--      failure_rate_settled_pct uses only settled attempts
--      (SUCCESSFUL + FAILED) as a cross-check.
--   4. share_of_all_failures_pct shows where failures concentrate.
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
    WHERE rn = 1 AND txn_type = 'DEPOSIT'
)
SELECT payment_source,
       COUNT(*)                                                    AS deposit_attempts,
       COUNT(*) FILTER (WHERE status = 'SUCCESSFUL')               AS successful,
       COUNT(*) FILTER (WHERE status = 'FAILED')                   AS failed,
       COUNT(*) FILTER (WHERE status = 'PENDING')                  AS pending,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'SUCCESSFUL') / COUNT(*), 2) AS success_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'FAILED')     / COUNT(*), 2) AS failure_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'PENDING')    / COUNT(*), 2) AS pending_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'FAILED')
             / NULLIF(COUNT(*) FILTER (WHERE status IN ('SUCCESSFUL','FAILED')), 0), 2) AS failure_rate_settled_pct,
       ROUND(SUM(amount), 2)                                       AS attempted_value,
       ROUND(SUM(amount) FILTER (WHERE status = 'SUCCESSFUL'), 2)  AS successful_value,
       ROUND(SUM(amount) FILTER (WHERE status = 'FAILED'), 2)      AS failed_value,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'FAILED')
             / SUM(COUNT(*) FILTER (WHERE status = 'FAILED')) OVER (), 2) AS share_of_all_failures_pct
FROM deposits
GROUP BY payment_source
ORDER BY success_rate_pct DESC;