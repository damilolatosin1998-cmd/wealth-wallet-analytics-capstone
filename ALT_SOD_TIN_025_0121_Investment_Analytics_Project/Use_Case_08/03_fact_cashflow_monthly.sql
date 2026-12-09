-- =============================================================
-- Use Case 8: Dataset 3: fact_cashflow_monthly
-- Grain: month-end x KYC status.
-- Rules (consistent with Use Cases 1 and 6):
--   * SUCCESSFUL transactions only
--   * one row per reference_code (duplicates are exact copies);
--     de-duplicated AFTER the status filter, as in Use Case 1
--   * DEPOSIT and WITHDRAWAL only
--   * INTRA_CUSTOMER_TRANSFER excluded: internal movement between
--     customers, not new money entering the platform
-- Dates are free text (DD/MM/YYYY) and are converted with TO_DATE.
-- =============================================================

WITH
accts AS (
    SELECT account_id, UPPER(TRIM("KYC_Status")) AS kyc_status
    FROM investment_schema.accounts_master
),
txn AS (
    SELECT transaction_id, acct_no AS account_id, txn_type, payment_source, amount,
           TO_DATE(value_date, 'DD/MM/YYYY') AS txn_date,
           reference_code
    FROM investment_schema.wallet_transactions
    WHERE status = 'SUCCESSFUL'
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY reference_code
                              ORDER BY transaction_id) AS rn
    FROM txn
),
clean AS (
    SELECT * FROM ranked
    WHERE rn = 1
      AND txn_type IN ('DEPOSIT', 'WITHDRAWAL')
      AND payment_source <> 'INTRA_CUSTOMER_TRANSFER'
)
SELECT (DATE_TRUNC('month', c.txn_date) + INTERVAL '1 month' - INTERVAL '1 day')::date AS month_end,
       a.kyc_status,
       ROUND(COALESCE(SUM(c.amount) FILTER (WHERE c.txn_type = 'DEPOSIT'),    0), 2) AS deposits,
       ROUND(COALESCE(SUM(c.amount) FILTER (WHERE c.txn_type = 'WITHDRAWAL'), 0), 2) AS withdrawals
FROM clean c
JOIN accts a ON a.account_id = c.account_id
GROUP BY 1, 2
ORDER BY 1, 2;