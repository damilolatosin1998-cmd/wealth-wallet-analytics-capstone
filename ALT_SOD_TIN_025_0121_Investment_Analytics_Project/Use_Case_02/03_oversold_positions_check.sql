-- =============================================================
-- Use Case 2: Data-quality check on the trade ledger
-- Oversold = net units below zero (sold more than was bought).
-- =============================================================

SET search_path TO investment_schema, public;

WITH positions AS (
    SELECT account_fk AS account_id, prod_code AS product_id,
           SUM(CASE WHEN trade_type = 'BUY' THEN units_quantity
                    ELSE -units_quantity END) AS net_units,
           SUM(CASE WHEN trade_type = 'BUY' THEN total_principal
                    ELSE -total_principal END) AS net_principal
    FROM portfolio_holdings
    GROUP BY account_fk, prod_code
)
SELECT COUNT(*)                                       AS total_positions,
       COUNT(*) FILTER (WHERE net_units > 0 AND net_principal > 0) AS open_positions,
       COUNT(*) FILTER (WHERE net_units = 0)          AS fully_sold,
       COUNT(*) FILTER (WHERE net_units < 0)          AS oversold,
       COUNT(*) FILTER (WHERE (net_units > 0) <> (net_principal > 0)) AS units_vs_principal_conflict
FROM positions;