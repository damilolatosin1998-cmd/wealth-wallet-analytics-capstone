-- =============================================================
-- Use Case 4: Auto Invest Adoption
-- Question: What share of customers with a saved card have an
--           active auto-invest rule?
--
-- Method:
--   1. Denominator = DISTINCT customers with at least one saved card
--      (one customer can hold several cards, so cards are not counted).
--   2. Numerator = DISTINCT customers with at least one ENABLED rule
--      (one customer can hold several rules, so rules are not counted).
--   3. is_enabled is text in mixed casing (TRUE/true/FALSE/false), so it
--      is normalised with UPPER(TRIM()) before filtering.
--   4. LEFT JOIN from card holders ensures the numerator can only
--      contain customers who are in the denominator.
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_cards AS (
    SELECT card_id, user_id AS account_id
    FROM payment_methods
),
v_rules AS (
    SELECT rule_id, account_id,
           UPPER(TRIM(frequency)) AS frequency,
           recurring_amount,
           (UPPER(TRIM(is_enabled)) = 'TRUE') AS is_enabled
    FROM auto_invest_rules
),
card_holders AS (
    SELECT DISTINCT account_id FROM v_cards
),
adopters AS (
    SELECT DISTINCT account_id FROM v_rules WHERE is_enabled
)
SELECT COUNT(*)                                            AS customers_with_saved_card,
       COUNT(ad.account_id)                                AS customers_with_active_rule,
       ROUND(100.0 * COUNT(ad.account_id) / COUNT(*), 2)   AS adoption_rate_pct
FROM card_holders ch
LEFT JOIN adopters ad ON ad.account_id = ch.account_id;