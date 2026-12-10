AI-Powered Financial Reconciliation & Business Reporting Automation

Project Overview

This project focuses on automating financial reconciliation and identifying high-risk settlement transactions using Python, Machine Learning, MySQL, and Power BI.

The system analyzes financial data from bank settlements, internal transactions, and payment processor records to identify reconciliation differences, missing records, and potential anomalies.

Objectives

- Automate financial data inspection and analysis.
- Identify missing and mismatched settlement records.
- Detect anomalous transactions using Machine Learning.
- Perform reconciliation analysis using MySQL.
- Build interactive Power BI dashboards for business reporting.

Technologies Used

Technology| Purpose
Python| Data processing and analysis
Pandas| Data cleaning and manipulation
Scikit-learn| Isolation Forest anomaly detection
MySQL| Database management and reconciliation
Power BI| Interactive dashboard development

Dataset

The project uses four financial datasets:

1. "bank_settlements.csv"
2. "expected_reconciliation.csv"
3. "internal_transactions.csv"
4. "processor_transactions.csv"

Project Workflow

1. Data Inspection & Processing

- Loaded four CSV datasets using Python.
- Inspected dataset dimensions, columns, missing values, and duplicates.
- Performed data preparation and analysis.

2. AI-Based Anomaly Detection

- Applied the Isolation Forest algorithm.
- Identified normal and anomalous settlement records.
- Analyzed high-risk settlements.
- Exported anomaly and reconciliation reports.

Anomaly Detection Results:

Metric| Result
Total Settlements| 1,614
Normal Transactions| 1,533
Anomalies Detected| 81
Anomaly Percentage| 5.02%

3. SQL Reconciliation Analysis

- Created a MySQL database.
- Imported financial datasets.
- Created reconciliation views.
- Analyzed missing bank records and missing processor records.
- Performed amount comparison and settlement-level analysis.

4. Power BI Dashboard

Developed a two-page interactive dashboard.

Page 1 – Financial Reconciliation Overview

- Total Transactions
- Matched Transactions
- Missing Bank
- Missing Processor
- Amount Mismatch
- Reconciliation Status Analysis
- Expected Reason Code Analysis
- Expected Outcome Analysis
- Bank Settlement Amount Analysis
- Processor Transaction Amount Analysis
- Bank vs Processor Amount Comparison

Page 2 – AI Anomaly & Risk Analysis

- Total Anomalies
- Normal Transactions
- Anomaly Percentage
- High Risk Settlements
- Normal vs Anomaly Settlements
- AI Anomaly vs Reconciliation Status
- High Risk Settlements Details
- High Risk Settlements Amount Difference

Project Outputs

- "final_reconciliation_results.csv"
- "high_risk_settlements.csv"
- MySQL reconciliation views
- Power BI financial reconciliation dashboard

Key Learning Outcomes

- Financial data analysis
- Data quality inspection
- Machine Learning anomaly detection
- SQL-based reconciliation
- Business intelligence reporting
- End-to-end data analytics workflow

Conclusion

This project demonstrates an end-to-end financial reconciliation workflow combining data analytics, machine learning, SQL, and business intelligence to support financial monitoring and risk analysis.
