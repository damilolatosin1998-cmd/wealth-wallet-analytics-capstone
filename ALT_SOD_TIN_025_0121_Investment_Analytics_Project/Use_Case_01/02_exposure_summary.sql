-- =============================================================
-- Use Case 1: Exposure summary
-- Two exposure measures are reported on purpose:
--   net_variance      = over- and under-statements offset each other
--   total_abs_exposure = gross mismatch, the true size of the problem
-- A tolerance of 0.01 naira is used to treat rounding as a match.
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_txn AS (
    SELECT transaction_id, acct_no AS account_id, txn_type, amount,
           reference_code, status
    FROM wallet_transactions
),
txn_ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY reference_code
                              ORDER BY transaction_id) AS rn
    FROM v_txn
    WHERE status = 'SUCCESSFUL'
),
computed AS (
    SELECT account_id,
           SUM(CASE
                 WHEN txn_type IN ('DEPOSIT', 'INVESTMENT_REDEMPTION') THEN  amount
                 WHEN txn_type IN ('WITHDRAWAL', 'INVESTMENT_PURCHASE') THEN -amount
                 ELSE 0
               END) AS computed_balance
    FROM txn_ranked
    WHERE rn = 1
    GROUP BY account_id
),
recon AS (
    SELECT a.account_id,
           a.wallet_balance - COALESCE(c.computed_balance, 0) AS variance,
           COALESCE(c.computed_balance, 0)                    AS computed_balance
    FROM accounts_master a
    LEFT JOIN computed c ON c.account_id = a.account_id
)
SELECT COUNT(*)                                             AS accounts_checked,
       COUNT(*) FILTER (WHERE ABS(variance) >= 0.01)        AS accounts_mismatched,
       COUNT(*) FILTER (WHERE variance >  0.01)             AS overstated_accounts,
       COUNT(*) FILTER (WHERE variance < -0.01)             AS understated_accounts,
       COUNT(*) FILTER (WHERE computed_balance < 0)         AS negative_computed_balance,
       ROUND(SUM(variance), 2)                              AS net_variance,
       ROUND(SUM(ABS(variance)), 2)                         AS total_abs_exposure,
       ROUND(AVG(ABS(variance)), 2)                         AS avg_abs_variance
FROM recon;