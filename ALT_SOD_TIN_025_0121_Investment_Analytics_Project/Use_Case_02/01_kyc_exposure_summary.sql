-- =============================================================
-- Use Case 2: KYC Exposure on Active Investments
-- Question: How much money is invested by customers whose KYC
--           is not VERIFIED, and how many accounts are affected?
--
-- Method:
--   1. Portfolio_Holdings is a BUY/SELL trade ledger, so current
--      holdings are derived: net units and net principal per
--      account + product (BUY positive, SELL negative).
--   2. A position is OPEN only if net_units > 0 AND net_principal > 0.
--      Fully sold or oversold positions are excluded.
--   3. KYC status is normalised (TRIM + UPPER) because the raw
--      column has 8 casing variants for 3 real statuses.
--   4. total_principal is used as the value of each trade (it is the
--      recorded naira value; ~132 rows differ slightly from
--      units x price due to manual adjustment or rounding).
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_accounts AS (
    SELECT account_id,
           UPPER(TRIM("KYC_Status")) AS kyc_status
    FROM accounts_master
),
v_holdings AS (
    SELECT account_fk AS account_id,
           prod_code  AS product_id,
           trade_type, units_quantity, total_principal
    FROM portfolio_holdings
),
positions AS (
    SELECT account_id, product_id,
           SUM(CASE WHEN trade_type = 'BUY' THEN units_quantity
                    ELSE -units_quantity END) AS net_units,
           SUM(CASE WHEN trade_type = 'BUY' THEN total_principal
                    ELSE -total_principal END) AS net_principal
    FROM v_holdings
    GROUP BY account_id, product_id
),
open_positions AS (
    SELECT * FROM positions
    WHERE net_units > 0 AND net_principal > 0
)
SELECT a.kyc_status,
       COUNT(DISTINCT o.account_id)                     AS accounts_with_open_positions,
       COUNT(*)                                         AS open_positions,
       ROUND(SUM(o.net_principal), 2)                   AS principal_at_risk,
       ROUND(100.0 * SUM(o.net_principal)
             / SUM(SUM(o.net_principal)) OVER (), 2)    AS pct_of_total_principal
FROM open_positions o
JOIN v_accounts a ON a.account_id = o.account_id
GROUP BY a.kyc_status
ORDER BY principal_at_risk DESC;