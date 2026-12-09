-- =============================================================
-- Use Case 6: Yearly roll-up by funding channel
-- Same logic as script 02, grouped by year because monthly samples
-- are small (about 5-24 deposits per channel per month).
-- 2026 is a partial year (data ends in September 2026).
-- =============================================================

SET search_path TO investment_schema, public;

WITH
v_txn AS (
    SELECT transaction_id, txn_type, payment_source,
           TO_DATE(value_date, 'DD/MM/YYYY') AS txn_date,
           reference_code, status
    FROM wallet_transactions
),
txn_ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY reference_code
                              ORDER BY transaction_id) AS rn
    FROM v_txn
),
deposits AS (
    SELECT * FROM txn_ranked
    WHERE rn = 1
      AND txn_type = 'DEPOSIT'
      AND payment_source IN ('CARD', 'BANK_TRANSFER')
)
SELECT EXTRACT(YEAR FROM txn_date)::int                            AS year,
       payment_source,
       COUNT(*)                                                    AS deposit_attempts,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'SUCCESSFUL') / COUNT(*), 2) AS success_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'FAILED')     / COUNT(*), 2) AS failure_rate_pct
FROM deposits
GROUP BY 1, 2
ORDER BY 1, 2;