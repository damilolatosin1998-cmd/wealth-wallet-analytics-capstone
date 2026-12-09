-- =============================================================
-- File:    03_clean_layer.sql
-- Purpose: Reference library of cleaning CTEs (pure DQL).
-- Why:     The source schema is read-only (permission denied on
--          CREATE), so cleaning is done in WITH clauses instead
--          of views. Nothing is created or altered.
-- Usage:   Copy the CTEs a use case needs to the top of its script.
-- Fixes:   KYC casing, name whitespace/casing, text dates,
--          epoch timestamps, boolean flags, misnamed keys.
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
           reference_code, dest_bank_code, dest_account_no, status
    FROM wallet_transactions
),
v_products AS (
    SELECT "Product_ID" AS product_id, asset_class, product_name,
           interest_rate_pa, nav_per_unit, maturity_date
    FROM investment_products
),
v_rules AS (
    SELECT rule_id, account_id, saved_card_ref AS card_id, target_product AS product_id,
           UPPER(TRIM(frequency)) AS frequency, recurring_amount,
           TO_TIMESTAMP(next_run_epoch) AS next_run_at,
           (UPPER(TRIM(is_enabled)) = 'TRUE') AS is_enabled
    FROM auto_invest_rules
),
v_cards AS (
    SELECT card_id, user_id AS account_id, masked_pan,
           TO_DATE('01/' || expiry_dt, 'DD/MM/YY') AS expiry_month,
           (is_active = 1) AS is_active
    FROM payment_methods
)
-- Verification: this final SELECT only checks the KYC cleanup
SELECT kyc_status, COUNT(*) AS accounts
FROM v_accounts
GROUP BY 1 ORDER BY 1;