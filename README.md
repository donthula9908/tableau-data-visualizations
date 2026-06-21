# Tableau Data Visualizations

[![Tableau](https://img.shields.io/badge/Tableau-E97627?style=flat-square&logo=tableau&logoColor=white)](https://www.tableau.com)
[![Snowflake](https://img.shields.io/badge/Snowflake-29B5E8?style=flat-square&logo=snowflake&logoColor=white)](https://snowflake.com)
[![AWS Redshift](https://img.shields.io/badge/Redshift-8C4FFF?style=flat-square&logo=amazon&logoColor=white)](https://aws.amazon.com/redshift)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat-square&logo=postgresql&logoColor=white)](https://postgresql.org)
[![SQL](https://img.shields.io/badge/SQL-CC2927?style=flat-square&logo=microsoftsqlserver&logoColor=white)](https://www.microsoft.com/sql-server)

## Overview

Production **Tableau** dashboards and analytics workbooks connected to Snowflake, AWS Redshift, and PostgreSQL. Covers supply chain analytics, customer behavior analysis, and executive-level KPI reporting — with optimized live connections, custom SQL data sources, Tableau Prep flows, and calculated field libraries.

Built from real enterprise BI work across e-commerce and healthcare analytics domains.

---

## Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                      DATA SOURCES                                │
│   Snowflake (dbt Gold models) · AWS Redshift · PostgreSQL        │
│   Google BigQuery · REST APIs (Tableau Bridge)                   │
└────────────────────────────┬─────────────────────────────────────┘
                             │
              ┌──────────────┼──────────────┐
              ▼              ▼              ▼
         Live          Extract        Tableau Prep
      Connection      (TDE/Hyper)      Flows
              └──────────────┼──────────────┘
                             ▼
┌──────────────────────────────────────────────────────────────────┐
│              TABLEAU WORKBOOKS                                   │
│   LOD Expressions · Table Calcs · Custom SQL                    │
│   Parameter Actions · Set Actions · Dashboard Actions            │
└────────────────────────────┬─────────────────────────────────────┘
                             │
        ┌────────────────────┼────────────────────┐
        ▼                    ▼                    ▼
  Supply Chain         Customer             Executive
  Analytics            Behavior             KPI Board
  Dashboard            Analysis             (C-Suite)
```

---

## Repository Structure

```
tableau-data-visualizations/
│
├── tableau-prep-flows/
│   ├── prep_supply_chain_data.tfl      # Tableau Prep — supplier + inventory blend
│   ├── prep_customer_360.tfl           # Tableau Prep — CRM + transactional join
│   └── prep_flow_documentation.md      # Flow design and refresh schedule
│
├── calculated-fields/
│   ├── supply_chain_calculations.txt   # Inventory turnover, OTIF, lead time calcs
│   ├── customer_analytics_calcs.txt    # CLV, churn score, cohort retention calcs
│   └── lod_expressions.txt             # FIXED, INCLUDE, EXCLUDE LOD patterns
│
├── sql-datasources/
│   ├── supply_chain_initial_sql.sql    # Snowflake custom SQL — supply chain facts
│   ├── customer_behavior_initial_sql.sql  # Redshift custom SQL — customer events
│   └── kpi_executive_initial_sql.sql   # Multi-source federated SQL
│
└── dashboard-docs/
    ├── supply_chain_dashboard.md       # Dashboard spec and KPI definitions
    ├── customer_behavior_dashboard.md  # Dashboard spec — acquisition to retention
    └── performance_tips.md             # Live vs extract, Hyper API, query optimizer
```

---

## Dashboards Built

### 1. Supply Chain Analytics Dashboard
- **Audience:** Supply Chain VP, Operations Managers
- **Connection:** Live to Snowflake (dbt gold models)
- **Key metrics:** OTIF %, Inventory Turnover, Days Inventory Outstanding, Supplier scorecard
- **Features:** Parameter actions for supplier drill-through, set actions for region filtering, map view with fill density

### 2. Customer Behavior Analysis
- **Audience:** Marketing Analytics, Product teams
- **Connection:** Live to AWS Redshift (event warehouse)
- **Key metrics:** Acquisition funnel conversion, session depth, repeat purchase rate, cohort LTV
- **Features:** LOD expressions for cohort retention, sequential event analysis, histogram with dynamic bins

### 3. Executive KPI Board
- **Audience:** C-Suite
- **Connection:** Extract (Hyper) refreshed every 4 hours via Tableau Server
- **Key metrics:** Revenue, Cost, NPS, Headcount, Key risk indicators
- **Features:** KPI sparklines, conditional coloring, Viz in Tooltip for quick drill, scrolling marquee for alerts

### 4. Healthcare Claims Analysis
- **Audience:** Revenue Cycle Management team
- **Connection:** Live to PostgreSQL (claims warehouse)
- **Key metrics:** Claims denial rate, days-in-AR, clean claim rate, payer mix
- **Features:** Control charts for anomaly detection, reference lines, annotation actions

---

## Key Techniques

- **LOD Expressions** — `FIXED`, `INCLUDE`, `EXCLUDE` for independent aggregations (cohort retention, market share, running totals without table calcs)
- **Table Calculations** — Running total, percent of total, period-over-period difference with dynamic partition/addressing
- **Parameter Actions** — Clickable dashboard elements update parameters to drill into sub-segments
- **Set Actions** — Highlight cross-dashboard selections for compare-and-contrast analysis
- **Custom SQL** — Pushdown filtering, pre-aggregation, and partitioned queries in Snowflake / Redshift
- **Tableau Prep** — Multi-source blends, pivot/unpivot, fuzzy matching for supplier name deduplication
- **Hyper API** — Programmatic extract refresh via Python for large fact tables

---

## Calculated Field Patterns

| Pattern | Use Case |
|---------|----------|
| `FIXED LOD` | Customer revenue regardless of date filter |
| `INCLUDE LOD` | Avg orders per customer within region selection |
| `EXCLUDE LOD` | National benchmark unaffected by local filter |
| Table Calc: Running Total | Cumulative revenue / units over time |
| Table Calc: YoY % | Period comparison without LOD overhead |
| `DATEDIFF` / `DATETRUNC` | Consistent date-grain grouping |
| `IIF` / `CASE WHEN` | Traffic-light KPI coloring |
| Parameter + `CASE` | Switchable measure axes |

---

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Visualization | Tableau Desktop / Tableau Server |
| Data Sources | Snowflake · AWS Redshift · PostgreSQL · Google BigQuery |
| Prep | Tableau Prep Builder |
| Extract Format | Tableau Hyper |
| Custom SQL | Snowflake SQL · Redshift SQL |
| Deployment | Tableau Server / Tableau Cloud |
| Refresh | Tableau Prep flows + Hyper API (Python) |
| Security | Row-level security via user filters + Tableau permissions |
