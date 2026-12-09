-- =============================================================
-- Use Case 8: Executive AUM and Growth Dashboard
-- Dataset 1: fact_aum_monthly  (grain: month-end x KYC x asset class)
--
-- AUM = net principal (BUY - SELL) of OPEN positions at each
-- month-end, measured at cost. A position (account + product) is
-- open when cumulative net units > 0 AND net principal > 0, the
-- same rule used in Use Case 2.
-- Schema-qualified, no SET statements, so it can run as a Power BI
-- native query.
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
    SELECT h.account_fk  AS account_id,
           h.prod_code   AS product_id,
           p.asset_class,
           h.trade_timestamp::date AS trade_date,
           CASE WHEN h.trade_type = 'BUY' THEN h.units_quantity
                ELSE -h.units_quantity END AS signed_units,
           CASE WHEN h.trade_type = 'BUY' THEN h.total_principal
                ELSE -h.total_principal END AS signed_principal
    FROM investment_schema.portfolio_holdings h
    JOIN investment_schema.investment_products p
      ON p."Product_ID" = h.prod_code
),
positions AS (
    SELECT m.month_end, t.account_id, t.product_id, t.asset_class,
           SUM(t.signed_units)     AS net_units,
           SUM(t.signed_principal) AS net_principal
    FROM months m
    JOIN trades t ON t.trade_date <= m.month_end
    GROUP BY m.month_end, t.account_id, t.product_id, t.asset_class
    HAVING SUM(t.signed_units) > 0 AND SUM(t.signed_principal) > 0
),
accts AS (
    SELECT account_id, UPPER(TRIM("KYC_Status")) AS kyc_status
    FROM investment_schema.accounts_master
)
SELECT p.month_end,
       a.kyc_status,
       p.asset_class,
       ROUND(SUM(p.net_principal), 2) AS aum,
       COUNT(*)                       AS open_positions
FROM positions p
JOIN accts a ON a.account_id = p.account_id
GROUP BY p.month_end, a.kyc_status, p.asset_class
ORDER BY p.month_end, a.kyc_status, p.asset_class;