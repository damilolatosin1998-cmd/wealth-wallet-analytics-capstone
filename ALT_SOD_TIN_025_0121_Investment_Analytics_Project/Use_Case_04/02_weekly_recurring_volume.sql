-- =============================================================
-- Use Case 4: Projected weekly recurring volume
-- Question: What naira volume is scheduled per week if every
--           active rule runs on time?
--
-- Conversion to weekly:
--   DAILY   x 7
--   WEEKLY  x 1
--   MONTHLY x 12/52   (12 runs a year over 52 weeks)
-- Only ENABLED rules are included. is_enabled and frequency are
-- normalised with UPPER(TRIM()) first.
-- ROLLUP adds a TOTAL row; ORDER BY GROUPING puts it last.
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_rules AS (
    SELECT rule_id, account_id,
           UPPER(TRIM(frequency)) AS frequency,
           recurring_amount,
           (UPPER(TRIM(is_enabled)) = 'TRUE') AS is_enabled
    FROM auto_invest_rules
),
rule_weekly AS (
    SELECT rule_id, frequency, recurring_amount,
           recurring_amount * CASE frequency
                                WHEN 'DAILY'   THEN 7
                                WHEN 'WEEKLY'  THEN 1
                                WHEN 'MONTHLY' THEN 12.0 / 52
                              END AS weekly_amount
    FROM v_rules
    WHERE is_enabled
)
SELECT COALESCE(frequency, 'TOTAL')       AS frequency,
       COUNT(*)                           AS enabled_rules,
       ROUND(SUM(recurring_amount), 2)    AS amount_per_run,
       ROUND(SUM(weekly_amount), 2)       AS weekly_volume
FROM rule_weekly
GROUP BY ROLLUP (frequency)
ORDER BY GROUPING(frequency), frequency;