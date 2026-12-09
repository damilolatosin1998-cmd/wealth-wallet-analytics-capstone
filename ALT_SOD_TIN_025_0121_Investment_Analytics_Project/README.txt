Wealth & Wallet Analytics Capstone
Learner: Akinsikun Tosin    Learner ID: ALT_SOD_TIN_025_0121

Database:   PostgreSQL, schema "investment_schema"
Approach:   (DQL). The source schema does not allow CREATE, so cleaning is done
            with CTEs. No source table or schema was altered.
Run order:  Set the search path first: SET search_path TO investment_schema, public;
            00_Setup (01 -> 02 -> 03), then each Use_Case folder in numeric order.

Use_Case_01  Wallet Balance Reconciliation
Use_Case_02  KYC Exposure on Active Investments
Use_Case_04  Auto Invest Adoption and Projected Recurring Volume
Use_Case_06  Funding Channel Performance
Use_Case_08  Executive AUM and Growth Dashboard (Power BI)
             SQL scripts 01-04 are the dashboard datasets; 05 holds the DAX measures; the .json
             is the theme. The .pbix is not included (not required).