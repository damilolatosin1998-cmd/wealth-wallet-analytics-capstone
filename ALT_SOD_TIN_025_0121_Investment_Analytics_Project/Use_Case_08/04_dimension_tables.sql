-- =============================================================
-- Use Case 8: Lookup tables (run each statement on its own)
-- =============================================================

-- dim_month: one row per month-end, with a sortable label and a
-- months_back counter (0 = latest month) used for "last 24 months".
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
)
SELECT month_end,
       TO_CHAR(month_end, 'YYYY-MM')                    AS month_label,
       EXTRACT(YEAR FROM month_end)::int                AS calendar_year,
       ROW_NUMBER() OVER (ORDER BY month_end DESC) - 1  AS months_back
FROM months
ORDER BY month_end;

-- dim_kyc: the three normalised statuses
SELECT DISTINCT UPPER(TRIM("KYC_Status")) AS kyc_status
FROM investment_schema.accounts_master
ORDER BY 1;