-- =============================================================
-- Use Case 8: Dataset 2: fact_investors_monthly
-- Grain: month-end x KYC status.
-- Active investor = customer with at least one OPEN position at
-- month-end. Each customer has exactly one KYC status, so these
-- counts add up safely across KYC groups.
-- =============================================================

WITH
bounds AS (
    SELECT DATE_TRUNC('month', MIN(trade_timestamp))::date AS first_month,
           DATE_TRUNC('month', MAX(trade_timestamp))::date AS last_month
    FROM investment_schema.portfolio_holdings
),
months AS (
    SELECT (gs + INTERVAL '1 month' - INTERVAL '1 day')::date AS month_end
    FROM bounds b,
         generate_series(b.first_month::timestamp, b.last_month::timestamp,
                         INTERVAL '1 month') AS gs
),
trades AS (
    SELECT h.account_fk AS account_id,
           h.prod_code  AS product_id,
           h.trade_timestamp::date AS trade_date,
           CASE WHEN h.trade_type = 'BUY' THEN h.units_quantity
                ELSE -h.units_quantity END AS signed_units,
           CASE WHEN h.trade_type = 'BUY' THEN h.total_principal
                ELSE -h.total_principal END AS signed_principal
    FROM investment_schema.portfolio_holdings h
),
positions AS (
    SELECT m.month_end, t.account_id, t.product_id,
           SUM(t.signed_units)     AS net_units,
           SUM(t.signed_principal) AS net_principal
    FROM months m
    JOIN trades t ON t.trade_date <= m.month_end
    GROUP BY m.month_end, t.account_id, t.product_id
    HAVING SUM(t.signed_units) > 0 AND SUM(t.signed_principal) > 0
),
accts AS (
    SELECT account_id, UPPER(TRIM("KYC_Status")) AS kyc_status
    FROM investment_schema.accounts_master
)
SELECT p.month_end,
       a.kyc_status,
       COUNT(DISTINCT p.account_id) AS active_investors
FROM positions p
JOIN accts a ON a.account_id = p.account_id
GROUP BY p.month_end, a.kyc_status
ORDER BY p.month_end, a.kyc_status;