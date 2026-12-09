-- =============================================================
-- Use Case 1: Wallet Balance Reconciliation
-- Question: Which wallets show a balance that the transaction
--           history does not support, and by how much?
--
-- Method:
--   1. Keep only SUCCESSFUL transactions (failed/pending moved no money).
--   2. Remove duplicate reference_code rows (gateway retries), keeping
--      one row per reference. Done AFTER the status filter so a
--      FAILED retry can never knock out the SUCCESSFUL original.
--   3. Sign the amounts: DEPOSIT and INVESTMENT_REDEMPTION add cash,
--      WITHDRAWAL and INVESTMENT_PURCHASE remove cash.
--   4. variance = stated wallet_balance - computed balance.
--      Positive = stated balance is HIGHER than history supports.
--   5. Accounts with no transactions get computed balance 0 (LEFT JOIN).
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_accounts AS (
    SELECT account_id, user_ref_no,
           INITCAP(REGEXP_REPLACE(TRIM(full_name), '\s+', ' ', 'g')) AS full_name,
           wallet_balance,
           UPPER(TRIM("KYC_Status")) AS kyc_status,
           created_on
    FROM accounts_master
),
v_txn AS (
    SELECT transaction_id, acct_no AS account_id, txn_type, payment_source, amount,
           TO_DATE(value_date, 'DD/MM/YYYY') AS txn_date,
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
)
SELECT a.account_id,
       a.wallet_balance                                           AS stated_balance,
       COALESCE(c.computed_balance, 0)                            AS computed_balance,
       a.wallet_balance - COALESCE(c.computed_balance, 0)         AS variance,
       ABS(a.wallet_balance - COALESCE(c.computed_balance, 0))    AS abs_variance
FROM v_accounts a
LEFT JOIN computed c ON c.account_id = a.account_id
ORDER BY abs_variance DESC;