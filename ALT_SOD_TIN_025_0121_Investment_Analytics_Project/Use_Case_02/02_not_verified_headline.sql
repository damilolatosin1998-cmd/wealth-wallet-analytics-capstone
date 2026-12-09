-- =============================================================
-- Use Case 2: Headline figure
-- "Not fully verified" = every status other than VERIFIED
-- (i.e. PENDING + REJECTED). Same open-position logic as script 01.
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_accounts AS (
    SELECT account_id, UPPER(TRIM("KYC_Status")) AS kyc_status
    FROM accounts_master
),
positions AS (
    SELECT account_fk AS account_id, prod_code AS product_id,
           SUM(CASE WHEN trade_type = 'BUY' THEN units_quantity
                    ELSE -units_quantity END) AS net_units,
           SUM(CASE WHEN trade_type = 'BUY' THEN total_principal
                    ELSE -total_principal END) AS net_principal
    FROM portfolio_holdings
    GROUP BY account_fk, prod_code
),
open_positions AS (
    SELECT * FROM positions WHERE net_units > 0 AND net_principal > 0
)
SELECT COUNT(DISTINCT o.account_id) FILTER (WHERE a.kyc_status <> 'VERIFIED') AS unverified_accounts,
       ROUND(SUM(o.net_principal) FILTER (WHERE a.kyc_status <> 'VERIFIED'), 2) AS unverified_principal,
       ROUND(SUM(o.net_principal), 2)                                          AS total_principal,
       ROUND(100.0 * SUM(o.net_principal) FILTER (WHERE a.kyc_status <> 'VERIFIED')
             / SUM(o.net_principal), 2)                                        AS pct_unverified
FROM open_positions o
JOIN v_accounts a ON a.account_id = o.account_id;