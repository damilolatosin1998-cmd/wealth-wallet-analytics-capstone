-- =============================================================
-- Use Case 4: Sensitivity of the headline figures
-- Adoption: any saved card vs ACTIVE card (is_active = 1) as denominator.
-- Weekly volume: monthly rules converted with 12/52 vs 7/30.
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_cards AS (
    SELECT user_id AS account_id, (is_active = 1) AS is_active
    FROM payment_methods
),
v_rules AS (
    SELECT account_id,
           UPPER(TRIM(frequency)) AS frequency,
           recurring_amount,
           (UPPER(TRIM(is_enabled)) = 'TRUE') AS is_enabled
    FROM auto_invest_rules
),
holders_any    AS (SELECT DISTINCT account_id FROM v_cards),
holders_active AS (SELECT DISTINCT account_id FROM v_cards WHERE is_active),
adopters       AS (SELECT DISTINCT account_id FROM v_rules WHERE is_enabled)
SELECT 'Adoption % (any saved card)' AS metric,
       ROUND(100.0 * COUNT(ad.account_id) / COUNT(*), 2) AS value
FROM holders_any h LEFT JOIN adopters ad ON ad.account_id = h.account_id
UNION ALL
SELECT 'Adoption % (active card only)',
       ROUND(100.0 * COUNT(ad.account_id) / COUNT(*), 2)
FROM holders_active h LEFT JOIN adopters ad ON ad.account_id = h.account_id
UNION ALL
SELECT 'Weekly volume (monthly x 12/52)',
       ROUND(SUM(recurring_amount * CASE frequency
                    WHEN 'DAILY' THEN 7 WHEN 'WEEKLY' THEN 1
                    WHEN 'MONTHLY' THEN 12.0 / 52 END), 2)
FROM v_rules WHERE is_enabled
UNION ALL
SELECT 'Weekly volume (monthly x 7/30)',
       ROUND(SUM(recurring_amount * CASE frequency
                    WHEN 'DAILY' THEN 7 WHEN 'WEEKLY' THEN 1
                    WHEN 'MONTHLY' THEN 7.0 / 30 END), 2)
FROM v_rules WHERE is_enabled;