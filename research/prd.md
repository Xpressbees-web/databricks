# PRD: XpressBees Profitability AI Agent on Databricks Genie

**Version:** 2.0
**Date:** 2026-05-11
**Author:** Vishesh Arya (Databricks Solutions Architect)
**Status:** Build specification for Databricks Genie Code
**Prior Art:** Snowflake Intelligence POC (https://github.com/SagarP170201/Amazon-Q-in-QuickSight---Snowflake-Intelligence-)

---

## Table of Contents

1. [Document Purpose](#1-document-purpose)
2. [Customer Context](#2-customer-context)
3. [Workshop Goals and Success Criteria](#3-workshop-goals-and-success-criteria)
4. [Architecture](#4-architecture)
5. [Repo Layout](#5-repo-layout)
6. [Configuration and Parameterization](#6-configuration-and-parameterization)
7. [README Specification](#7-readme-specification)
8. [Notebook Markdown Cell Specification](#8-notebook-markdown-cell-specification)
9. [Module 01: Setup Workspace](#9-module-01-setup-workspace)
10. [Module 02: Upload Data](#10-module-02-upload-data)
11. [Module 03: Data Pipeline (Bronze to Silver to Gold)](#11-module-03-data-pipeline)
12. [Module 04: Unity Catalog Metadata](#12-module-04-unity-catalog-metadata)
13. [Module 05: Metric Views](#13-module-05-metric-views)
14. [Module 06: AI/BI Dashboard](#14-module-06-dashboard)
15. [Module 07: Genie Space](#15-module-07-genie-space)
16. [Module 08: Knowledge Assistant](#16-module-08-knowledge-assistant)
17. [Module 09: Supervisor Agent](#17-module-09-supervisor-agent)
18. [Module 10: Evaluation and Benchmarking](#18-module-10-evaluation)
19. [Module 11: Monitoring](#19-module-11-monitoring)
20. [Data Model Reference](#20-data-model-reference)
21. [Complete Question Catalog](#21-complete-question-catalog)
22. [System Prompt Specification](#22-system-prompt-specification)
23. [Knowledgebase Specification](#23-knowledgebase-specification)
24. [SQL Examples Catalog](#24-sql-examples-catalog)
25. [Benchmark Questions](#25-benchmark-questions)

---

## 1. Document Purpose

### 1.1 What This PRD Is

A comprehensive build specification for a Databricks Genie workshop that takes XpressBees from their current Snowflake/QuickSight AI agent to a production-grade Databricks Genie + Knowledge Assistant + Supervisor Agent stack.

This PRD is consumed by **Databricks Genie Code** (https://docs.databricks.com/aws/en/genie-code/) to build out the entire workshop. Genie Code should read this file end-to-end, then build each module in sequence.

### 1.2 How to Use This PRD with Genie Code

Recommended invocation:

> "Read `workshop/PRD.md` end-to-end. Build the repo at `workshop/xpressbees-databricks-genie-workshop/` following every module spec. For each module, create the script file with markdown cells as specified in Section 8. Stop after each module to validate before proceeding."

### 1.3 Key Principles

- **Parameterized**: All scripts use variables from Section 6 so they deploy to any workspace
- **Idempotent**: Every script uses `IF NOT EXISTS` / `CREATE OR REPLACE` patterns
- **Self-documenting**: Every notebook has markdown cells explaining what each code cell does and why
- **Structured like Snowflake**: Numbered scripts (01-11), single rich README, similar flow to the reference repo
- **More thorough than Snowflake**: Adds metric views, evaluation harness, monitoring, Knowledge Assistant with RCA methodology, and a multi-agent supervisor

---

## 2. Customer Context

### 2.1 XpressBees Overview

- **Company**: XpressBees (https://www.xpressbees.com), Indian B2B logistics unicorn valued at $1.4B
- **Scale**: 3-4 million shipments/day across India
- **Business model**: Pickup (first mile) -> mid-mile (linehaul) -> last mile (delivery), plus reverse logistics
- **Data scope**: 11 months of operational data (April 2025 to March 2026), 7 source file types per month
- **Top customers**: Flipkart, Pickrr, Digital Age Retail, Trackon, Qwik Supply, Arvind Lifestyle, Macleods Pharmaceuticals, Eris Lifesciences, Buzil Rossari, Brainbees

### 2.2 Their Current State

- **Snowflake reference**: Migrated from Amazon Q in QuickSight to Snowflake Cortex Analyst + Cortex Search + Cortex Agent. The repo has 6 SQL scripts, 1 YAML semantic model with 35 VQRs (Verified Query Records), and an agent with 2 tools (data querying via Cortex Analyst + knowledge search via Cortex Search).
- **Databricks POC**: An existing Genie space at workspace `dbc-7ce5cace-b70b.cloud.databricks.com`, catalog `xb_workspace_ai_poc`, schema `final_table`. This is prior art, not a substitute for rebuilding.
- **Knowledge assets**: Two .docx files: `XB Guide FINAL.docx` (operational playbook, ~24 sections covering RCA methodology) and `XB Prompt FINAL.docx` (agent behavior rules, response format templates).
- **Question catalog**: ~35 questions from 3 stakeholder groups (main team, Mayank-sir, Uday-sir).

### 2.3 Data Quirks (Critical for All Modules)

| # | Quirk | Impact | Fix Layer |
|---|---|---|---|
| 1 | All numeric columns stored as VARCHAR/String | Every aggregation needs casting | Silver layer (Module 03) |
| 2 | Indian numeric conventions (lakhs = 100K, crores = 10M) | Agent responses must handle conversions | System prompt + formatting |
| 3 | Month/year as strings, not dates | Source uses `month = 'january'`, `year = '2026'` | Silver layer derives proper date columns |
| 4 | National vs Regional derivation | `origin_terr != dest_terr` = National; `origin_city != dest_city AND origin_terr = dest_terr` = Regional; `origin_city = dest_city` = Same City | Gold layer materializes as `route_type` |
| 5 | AWB values have trailing spaces | Joins fail without trimming | Bronze layer applies TRIM |
| 6 | October 2025 has no Daily Load file | Missing month for linehaul cost analysis | Pipeline marks as gap; document |
| 7 | Weighted Utilization has 2-row header and #DIV/0! errors | Parsing errors on ingest | Bronze layer skips junk rows |
| 8 | B2B Revenue XLSX files are 75-102 MB each | Need adequate compute for reading | Use XL warehouse |

### 2.4 Workshop Participants

| Person | Role | Key Interest |
|---|---|---|
| Anmol Agnihotri | XpressBees data/IT lead | Working chatbot + process for continuous feedback |
| Aniket Jain | Databricks (virtual) | Smooth workshop + hackathon readiness |
| Vishesh Arya | Databricks SA, workshop author | Parameterized, production-grade solution |

### 2.5 Snowflake-to-Databricks Capability Mapping

| Capability | Snowflake (Current) | Databricks (This Workshop) |
|---|---|---|
| Data Warehouse | Snowflake Tables | Unity Catalog Delta Tables |
| Semantic Layer | YAML in stage (single 1,201-line file) | Metric Views in UC (governed, versioned, lineage-tracked) |
| NL to SQL | Cortex Analyst | Genie Space with trusted assets + benchmark questions |
| AI Agent | Cortex Agent (single-agent, 2 tools) | Multi-Agent Supervisor (Genie + KA + UC functions) |
| Knowledge Base / RAG | Cortex Search Service | Knowledge Assistant on Agent Bricks (managed, governed, citation-rich) |
| BI Dashboard | Snowsight Intelligence | AI/BI Lakeview Dashboard with Genie chip |
| Evaluation | Manual (38 hand-tested questions) | MLflow GenAI evaluate + benchmark suite |
| Monitoring | None | Production Monitoring + Lakeview dashboard on traces |
| Security | Single role | Row filters + column masks at UC level |

---

## 3. Workshop Goals and Success Criteria

### 3.1 Primary Outcome: Working Production-Grade Chatbot

- Customer can ask any of the 35+ questions and get answers following the XB response format (Summary, Unit Economics, RCA, Benchmark Comparison, Operational Recommendations, Business Decision Statement)
- Genie Space benchmark accuracy > 80% on the 53-question evaluation set
- Knowledge Assistant correctly answers RCA methodology questions
- Supervisor Agent combines data + knowledge for complex questions

### 3.2 Secondary Outcome: Customer Understands Continuous Improvement

- Anmol can describe the closed loop: user feedback -> monitoring captures it -> eval dataset grows -> next version is tested
- Anmol can independently iterate on Genie accuracy by adding SQL examples and refining instructions

### 3.3 Anti-Goals

- NOT building a multi-tenant agent (single tenant = XpressBees)
- NOT replacing operational dashboards (Lakeview is a complement)
- NOT migrating Snowflake data (re-ingest from source CSVs)
- NOT building a custom UI (use Databricks built-in surfaces)

---

## 4. Architecture

### 4.1 Reference Architecture

```
Users (Anmol, ops, finance, customer success)
         |
         v
  +----------------------------------------------+
  |  Surfaces                                      |
  |  - AI Playground (built-in)                    |
  |  - Genie Space (Module 07)                     |
  |  - Lakeview Dashboard with Genie chip (Mod 06) |
  +-------------------+---------------------------+
                      |
                      v
  +----------------------------------------------+
  |  Multi-Agent Supervisor (Module 09)            |
  |  "XB Profitability Supervisor"                 |
  |                                                |
  |  Routes per user turn to one of:               |
  |    - Genie Space agent (NL to SQL)             |
  |    - Knowledge Assistant (RCA methodology)     |
  |    - Both, in sequence (data + knowledge)      |
  +-----+----------------+----------+-------------+
        |                |          |
        v                v          v
  +-----------+   +----------+   +-----------+
  |Genie Space|   |Knowledge |   |UC Function|
  |"XB Profit-|   |Assistant |   |format_    |
  | ability   |   |"XB Op'l  |   |response_xb|
  | Analyst"  |   | Knowledge|   |           |
  |(Module 07)|   |(Module 08)|  |           |
  +-----+-----+  +-----+----+   +-----------+
        |               |
        v               v
  +-----------+   +-----------+
  |Metric     |   |Volume kb/ |
  |Views      |   |XB_Guide.md|
  |(Module 05)|   |XB_Prompt  |
  |mv_profit- |   |XB_KB.md   |
  | ability   |   |           |
  |mv_utiliz- |   |           |
  | ation     |   |           |
  +-----------+   +-----------+
        |
        v
  +----------------------------------------------+
  |  Lakeflow SDP Pipeline (Module 03)             |
  |  revenue_enriched (AWB-grain: B2B Rev +        |
  |    FM/LM/MM/AWB joins + derived cols)          |
  |  weighted_util_enriched (trip-leg grain)        |
  |       ^              ^              ^          |
  |  silver_revenue  silver_util  silver_journeys  |
  |       ^              ^              ^          |
  |  bronze_revenue  bronze_util  bronze_fm/lm/mm  |
  |  (Auto Loader, schema-evolution-tolerant)      |
  +----------------------------------------------+
                      ^
                      |
  +----------------------------------------------+
  |  UC Volume `workshop` (Module 02)              |
  |  raw/  <- 7 file types x 11 months             |
  |  kb/   <- XB_Guide.md, XB_Prompt.md, XB_KB.md |
  +----------------------------------------------+
```

### 4.2 Data Flow

```
CSV/XLSX (UC Volume raw/)
  -> Auto Loader bronze (all columns as STRING, raw ingest)
  -> SDP silver (try_cast numerics, derive dates, join dims, add route_type + lane)
  -> SDP gold: revenue_enriched (B2B Revenue + FM/LM/MM/AWB joins + derived columns)
            +  weighted_util_enriched (cleaned utilization at trip-leg grain)
  -> Metric Views (ratio measures: CPK, yield, margin%, utilization% — computed at query time)
  -> Genie Space (NL to SQL using metric views for ratios, tables for additive measures)
  <-> Supervisor Agent <-> Knowledge Assistant <- Volume kb/ (XB doctrine docs)

KEY PRINCIPLE: Tables store ADDITIVE measures only (can be SUMmed).
              Metric views define RATIO measures (computed as ratio-of-sums).
              This ensures correct aggregation at any GROUP BY grain.
```

### 4.3 Components Summary

| # | Component | Module |
|---|---|---|
| 1 | UC Catalog + Schema + Volume | 01 |
| 2 | Raw data files (7 types x 11 months + 2 dims) | 02 |
| 3 | Bronze (9 streaming), Silver (9 cleaned), Gold (2 enriched: `revenue_enriched` + `weighted_util_enriched`) | 03 |
| 4 | Table/column comments + tags | 04 |
| 5 | 2 Metric Views (`mv_profitability` on revenue_enriched, `mv_utilization` on weighted_util_enriched) | 05 |
| 6 | Lakeview Dashboard with Genie chip | 06 |
| 7 | Genie Space with instructions + SQL examples + benchmarks (queries `revenue_enriched` + metric views) | 07 |
| 8 | Knowledge Assistant with RCA methodology docs | 08 |
| 9 | Multi-Agent Supervisor (Genie + KA) | 09 |
| 10 | Evaluation harness (53 benchmark Qs + custom scorers) | 10 |
| 11 | Production Monitoring + feedback loop | 11 |

---

## 5. Repo Layout

```
xpressbees-databricks-genie-workshop/
├── README.md                              # Main workshop guide
├── docs/
│   ├── test_questions.md                  # 53+ Q&A from customer sheets
│   ├── architecture.md                    # Diagrams
│   ├── data_model.md                      # Table + column reference + KPI formulas
│   └── kb_source/                         # Source for Module 08 Knowledge Assistant
│       ├── xb_guide.md                    # Operational playbook (RCA framework)
│       ├── xb_prompt.md                   # Agent behavior rules
│       └── xb_knowledgebase.md            # Business metrics and rules
├── scripts/
│   ├── 01_setup_workspace.sql
│   ├── 02_upload_data.sh
│   ├── 03_pipeline.py                     # SDP notebook
│   ├── 04_uc_metadata.sql
│   ├── 05_metric_views.sql
│   ├── 06_dashboard.py
│   ├── 07_genie_space.py
│   ├── 08_knowledge_assistant.py
│   ├── 09_supervisor_agent.py
│   ├── 10_evaluation.py
│   ├── 11_monitoring.py
│   └── run_all.sh                         # Orchestrator
├── semantic/
│   ├── lane_profitability.sql
│   ├── customer_profitability.sql
│   └── awb_journey.sql
├── eval/
│   ├── benchmark_questions.json           # 53 Qs with expected SQL
│   └── scorers.py                         # Custom MLflow scorers
└── monitoring/
    └── scorers.py                         # Continuous monitoring scorer defs
```

---

## 6. Configuration and Parameterization

### 6.1 Global Variables (Single Source of Truth)

Every script reads from these variables. To deploy to a different workspace, change only these values.

| Variable | Default | Description |
|---|---|---|
| `CATALOG` | `dbdemos_vishesh` | Unity Catalog name |
| `SCHEMA` | `xpressbees` | Schema within the catalog |
| `VOLUME` | `workshop` | UC Volume name |
| `RAW_PATH` | `/Volumes/${CATALOG}/${SCHEMA}/${VOLUME}/raw` | Path to raw data files |
| `KB_PATH` | `/Volumes/${CATALOG}/${SCHEMA}/${VOLUME}/kb` | Path to knowledge base docs |
| `WAREHOUSE_NAME` | `dbdemos-shared-endpoint` | SQL warehouse name |
| `OWNER_EMAIL` | `vishesh.arya@databricks.com` | Resource owner |
| `GENIE_SPACE_NAME` | `XB Profitability Analyst` | Genie Space display name |
| `KA_NAME` | `XB Operational Knowledge` | Knowledge Assistant name |
| `SUPERVISOR_NAME` | `XB Profitability Supervisor` | Supervisor Agent name |
| `ENV` | `dev` | Environment tag (dev/staging/prod) |
| `PROJECT_TAG` | `xpressbees-genie-workshop` | Project tag for all resources |

### 6.2 How Parameters Flow Across Languages

**SQL scripts** (top of file):
```sql
DECLARE OR REPLACE VARIABLE catalog STRING DEFAULT 'dbdemos_vishesh';
DECLARE OR REPLACE VARIABLE schema_name STRING DEFAULT 'xpressbees';
-- ... etc
```

**Python notebooks** (top of file):
```python
dbutils.widgets.text("catalog", "dbdemos_vishesh")
dbutils.widgets.text("schema", "xpressbees")
CATALOG = dbutils.widgets.get("catalog")
SCHEMA = dbutils.widgets.get("schema")
```

**Shell scripts** (top of file):
```bash
: "${CATALOG:=dbdemos_vishesh}"
: "${SCHEMA:=xpressbees}"
```

### 6.3 Tag Standard

Every resource gets these tags:
```python
TAGS = {
    "project": "xpressbees-genie-workshop",
    "env": "dev",
    "owner": OWNER_EMAIL,
    "module": "NN-module-name"
}
```

---

## 7. README Specification

### 7.1 README Structure

The README.md should follow this structure, mirroring the Snowflake repo but more thorough:

```markdown
# XpressBees Profitability AI Agent on Databricks

## Overview
[1 paragraph: what this repo does, who it's for, what the outcome is]

## Architecture
[Embed the architecture diagram from Section 4.1]
[Components table from Section 4.3]

## Prerequisites
- Databricks workspace with Unity Catalog enabled
- Serverless SQL warehouse (XL recommended)
- MLflow >= 3.5
- Agent Bricks enabled (for Knowledge Assistant + Supervisor)

## Quick Start
```bash
# 1. Clone this repo
# 2. Configure variables in scripts/01_setup_workspace.sql
# 3. Run modules in order:
bash scripts/run_all.sh
```

## Modules

### Module 01 - Setup Workspace (~5 min)
[Goal, steps, verify, gotchas]

### Module 02 - Upload Data (~10 min)
[Goal, steps, verify, gotchas]

... [for each module]

## Data Model
[Link to docs/data_model.md]
[Summary table of 7 source files + 2 enriched gold tables]

## Test Questions
[Link to docs/test_questions.md]
[Summary of question categories]

## Handover Checklist
| Item | Status | Owner |
|---|---|---|
| Data pipeline running | Done | Workshop |
| Metric views created | Done | Workshop |
| Genie Space configured | Done | Workshop |
| Row-level security | TO DO | XpressBees |
| Production warehouse sizing | TO DO | XpressBees |

## Glossary
[XpressBees + Databricks terms: AWB, CPK, RPK, Lane, Connection, KAM, etc.]
```

### 7.2 README Voice and Tone

- 2nd person, present-tense imperative for steps ("Run the cell", not "We run the cell")
- Explanations before code: tell the reader what they are about to see and why
- Validation cell after every code cell
- Callouts for gotchas use `> **Gotcha:** ...` blockquotes
- Cross-references use module numbers (see Module 5), not file paths
- No emojis except check/cross in checklists

---

## 8. Notebook Markdown Cell Specification

### 8.1 Required Markdown Cells Per Notebook

Every Python/SQL notebook script MUST have the following markdown cells:

1. **Title cell** (first cell, always markdown):
   ```markdown
   # Module NN: [Module Name]
   
   **Goal:** [1-sentence goal]
   **Time:** ~X minutes
   **Prerequisites:** Module NN-1 complete
   **What gets created:** [bullet list of resources]
   ```

2. **Configuration section** (before any code):
   ```markdown
   ## Configuration
   
   Update the variables below to match your workspace. These are the only values
   you need to change to deploy this module in a different environment.
   ```

3. **Step headers** (before each code cell):
   ```markdown
   ## Step N: [What This Step Does]
   
   [1-2 sentences explaining WHY this step exists and WHAT happens when you run it]
   ```

4. **Validation section** (after all code):
   ```markdown
   ## Verify
   
   Run the cell below to confirm everything was created successfully.
   If any check fails, see the troubleshooting section.
   ```

5. **Troubleshooting section** (last markdown cell):
   ```markdown
   ## Troubleshooting
   
   > **Gotcha 1:** [common issue + fix]
   > **Gotcha 2:** [common issue + fix]
   
   ## Next Steps
   
   Proceed to **Module NN+1: [Next Module Name]** (`scripts/NN+1_*.sql`)
   ```

### 8.2 Markdown Cell Guidelines

- Keep each markdown cell focused on one concept
- Use blockquotes for important callouts
- Include expected output descriptions (e.g., "Expected: 3 rows, one per gold table")
- Reference the XpressBees domain context where relevant (e.g., "CPK = Cost Per Kilogram, the key unit economics metric for logistics")

---

## 9. Module 01: Setup Workspace

### 9.1 Goal
Create/verify the UC catalog, schema, volume, and SQL warehouse.

### 9.2 Resources Created
- UC Catalog `${CATALOG}`
- UC Schema `${CATALOG}.${SCHEMA}`
- UC Volume `${CATALOG}.${SCHEMA}.${VOLUME}` with subdirs `raw/` and `kb/`
- Warehouse verification
- Grants for workshop attendees

### 9.3 Script: `scripts/01_setup_workspace.sql`

```sql
-- =========================================================================
-- Module 01: Setup Workspace
-- =========================================================================
-- Markdown cell: # Module 01: Setup Workspace
-- Goal: Create the UC objects the rest of the workshop relies on.
-- Time: ~5 minutes
-- Idempotent: safe to re-run; uses IF NOT EXISTS everywhere.
-- =========================================================================

-- Configuration
DECLARE OR REPLACE VARIABLE catalog        STRING DEFAULT 'dbdemos_vishesh';
DECLARE OR REPLACE VARIABLE schema_name    STRING DEFAULT 'xpressbees';
DECLARE OR REPLACE VARIABLE volume_name    STRING DEFAULT 'workshop';
DECLARE OR REPLACE VARIABLE warehouse_name STRING DEFAULT 'dbdemos-shared-endpoint';
DECLARE OR REPLACE VARIABLE owner_email    STRING DEFAULT 'vishesh.arya@databricks.com';
DECLARE OR REPLACE VARIABLE env            STRING DEFAULT 'dev';
DECLARE OR REPLACE VARIABLE project_tag    STRING DEFAULT 'xpressbees-genie-workshop';

-- Step 1: Create Catalog
CREATE CATALOG IF NOT EXISTS IDENTIFIER(catalog)
  COMMENT 'Workshop catalog for XpressBees Profitability Genie + KA + Supervisor workshop';
USE CATALOG IDENTIFIER(catalog);

-- Step 2: Create Schema
CREATE SCHEMA IF NOT EXISTS IDENTIFIER(catalog || '.' || schema_name)
  COMMENT 'Profitability domain: bronze/silver/gold tables + metric views + agent artifacts';

-- Step 3: Create Volume (managed)
CREATE VOLUME IF NOT EXISTS IDENTIFIER(catalog || '.' || schema_name || '.' || volume_name)
  COMMENT 'Single volume containing raw/ (CSVs/XLSX) and kb/ (knowledge base docs)';

-- Step 4: Tags
ALTER CATALOG IDENTIFIER(catalog) SET TAGS (
  'project' = project_tag, 'env' = env, 'owner' = owner_email, 'module' = '01-setup'
);

-- Step 5: Warehouse verification
SELECT name, cluster_size, state, warehouse_type
FROM system.compute.warehouses WHERE name = warehouse_name;

-- Step 6: Grants
GRANT USE CATALOG ON CATALOG IDENTIFIER(catalog) TO `account users`;
GRANT USE SCHEMA ON SCHEMA IDENTIFIER(catalog || '.' || schema_name) TO `account users`;
GRANT READ VOLUME ON VOLUME IDENTIFIER(catalog || '.' || schema_name || '.' || volume_name)
  TO `account users`;

-- Verify
SELECT 'Module 01 complete' AS status;
```

### 9.4 Validation
```sql
SELECT * FROM system.information_schema.catalogs WHERE catalog_name = '${CATALOG}';
SELECT * FROM system.information_schema.schemata WHERE catalog_name = '${CATALOG}' AND schema_name = '${SCHEMA}';
```

---

## 10. Module 02: Upload Data

### 10.1 Goal
Upload all 11 months of data (7 file types per month) plus 2 dimension files to the volume.

### 10.2 Source Data Structure

Each month folder contains these 7 files:

| # | File Type | Grain | Key Columns | Typical Size |
|---|---|---|---|---|
| 1 | B2B Revenue | AWB-level | awb_no, client_name, net_charges, total_cost, margin, all cost components | 75-102 MB (XLSX) |
| 2 | Daily Load | AWB x connection leg | connectionid, awb, lh_cost, loading_city, unloading_city | 23-285 MB (CSV) |
| 3 | Weighted Utilization | Trip leg | connectionid, lane, route_type, vehiclename, all weight/capacity cols | 19-74 MB (XLSX) |
| 4 | AWB/PDD | AWB | parentawbno, pdd | 1.8-33 MB (XLSX) |
| 5 | FM Journey | AWB | awb, pickupdate, originhub, pickuppincode, oda/normal | 7.7-13.7 MB (XLSX) |
| 6 | MM Journey | AWB x leg | awb, connectionid, connectiontype, depart/arrival locations | 17.7-25.3 MB (XLSX) |
| 7 | LM Journey | AWB | awb, raddate, desthub, deliverydatetime, oda/normal, appt/normal | 15-21 MB (XLSX) |

Plus 2 root-level reference files:
- `Hub-city mapping.csv` (4 cols: HubName, HubState, HubCity, Territory)
- `Hub to zone mapping.CSV` (6 cols: hubid, hubname, hubzoneid, hubzonename, centertype, isactive)

### 10.3 Script: `scripts/02_upload_data.sh`

```bash
#!/usr/bin/env bash
# Module 02: Upload Data to UC Volume
set -euo pipefail

: "${CATALOG:=dbdemos_vishesh}"
: "${SCHEMA:=xpressbees}"
: "${VOLUME:=workshop}"
: "${DATABRICKS_CONFIG_PROFILE:?Set DATABRICKS_CONFIG_PROFILE}"
: "${LOCAL_DATA_DIR:?Set LOCAL_DATA_DIR to your local dataset folder}"

RAW_PATH="/Volumes/${CATALOG}/${SCHEMA}/${VOLUME}/raw"
KB_PATH="/Volumes/${CATALOG}/${SCHEMA}/${VOLUME}/kb"

echo "Uploading data to ${RAW_PATH}..."

for src in "$LOCAL_DATA_DIR"/*/; do
  month_dir=$(basename "$src" | tr 'A-Z ' 'a-z_' | sed 's/__*/_/g')
  databricks fs mkdir "${RAW_PATH}/${month_dir}/" --profile "$DATABRICKS_CONFIG_PROFILE" 2>/dev/null || true
  for f in "$src"/*.csv "$src"/*.xlsx; do
    [ -f "$f" ] || continue
    fname=$(basename "$f" | tr 'A-Z ' 'a-z_' | sed 's/__*/_/g')
    databricks fs cp "$f" "${RAW_PATH}/${month_dir}/${fname}" \
      --profile "$DATABRICKS_CONFIG_PROFILE" --overwrite
  done
done

echo "Uploading dimension files..."
databricks fs mkdir "${RAW_PATH}/dims/" --profile "$DATABRICKS_CONFIG_PROFILE" 2>/dev/null || true
databricks fs cp "$LOCAL_DATA_DIR/Hub-city mapping.csv" "${RAW_PATH}/dims/hub_city_mapping.csv" --overwrite
databricks fs cp "$LOCAL_DATA_DIR/Hub to zone mapping.CSV" "${RAW_PATH}/dims/hub_to_zone_mapping.csv" --overwrite

echo "Module 02 complete. Verify with: LIST '${RAW_PATH}/'"
```

---

## 11. Module 03: Data Pipeline

### 11.0 Architecture Decision: Why the Source Files Are Already "Gold"

> **Critical insight:** The B2B Revenue files XpressBees has shared are already AWB-grain fact data with pre-computed margin, all cost components, client mapping, and geography. They are NOT raw transactional logs; they are the output of XpressBees' internal data engineering pipeline. The journey files (FM, MM, LM) and utilization files are similarly pre-processed.
>
> This means our ETL pipeline does NOT need to re-derive cost components or compute margin from raw inputs. Instead, the pipeline's job is:
> 1. **Clean** (type casting, trimming, date parsing, junk row removal)
> 2. **Enrich** (join journey tables to revenue for ODA flags, delivery metrics, hop count, PDD)
> 3. **Classify** (derive route_type, lane, and other GROUP BY keys)
> 4. **NOT pre-aggregate** into lane-level or customer-level rollups; let metric views handle all aggregation with correct ratio-of-sums semantics

### 11.0.1 Why Ratio Metrics Must NOT Be Stored in Tables

Ratio metrics like `cpk`, `yield_rpk`, `margin_pct`, and `margin_per_kg` are computed as **ratio of two SUMs** (e.g., `SUM(total_cost) / SUM(bill_weight)`). If these are pre-computed at a per-row or per-group level and stored in a table column, they **cannot be correctly re-aggregated** by Genie.

Example of the problem:
- Row 1: client A, total_cost=100, bill_weight=10, pre-computed cpk=10.0
- Row 2: client B, total_cost=200, bill_weight=50, pre-computed cpk=4.0
- User asks: "What is the overall CPK?"
- WRONG: `SUM(cpk) = 14.0` or `AVG(cpk) = 7.0`
- CORRECT: `SUM(total_cost) / SUM(bill_weight) = 300/60 = 5.0`

If Genie picks up the pre-computed `cpk` column instead of the metric view formula, it produces incorrect results. Therefore:
- **Tables store only ADDITIVE measures** (values that can be correctly SUMmed): net_charges, total_cost, margin, bill_weight, all cost components
- **Metric views define all RATIO measures** (computed as ratio-of-sums at query time): cpk, yield_rpk, margin_pct, margin_per_kg, all component CPKs, all cost-%-of-revenue

### 11.0.2 What Belongs in ETL vs Metric Views

| Transformation | Where | Rationale |
|---|---|---|
| VARCHAR to DECIMAL casting | ETL (silver) | Data quality fix; one-time conversion |
| TRIM on AWB values | ETL (bronze) | Data quality fix; required for joins |
| Date derivation (event_date from month/year) | ETL (silver) | Used as GROUP BY key in every query |
| Skip junk rows / #DIV/0! handling | ETL (bronze/silver) | Data quality fix |
| Excel serial date conversion | ETL (silver) | Data quality fix |
| `route_type` classification | ETL (silver) | Used as GROUP BY key in ~40% of questions |
| `lane` (origin_city \|\| ' - ' \|\| dest_city) | ETL (silver) | Used as GROUP BY key in ~30% of questions |
| `is_national` flag | ETL (silver) | Convenience boolean for common filter |
| Join FM Journey for pickup_oda | ETL (gold) | ~15 questions reference ODA; avoids repeated join |
| Join LM Journey for delivery_oda, delivery_appt, raddate, deliverydatetime, attempt_count | ETL (gold) | ~20 questions reference delivery metrics |
| Join AWB file for pdd | ETL (gold) | PDD analysis; avoids repeated join |
| `hop_count` (from MM Journey per AWB) | ETL (gold) | Handling cost RCA requires hop count |
| `delivery_days` (DATEDIFF) | ETL (gold) | SLA analysis; recomputing per query is wasteful |
| `days_at_dest_hub` (DATEDIFF from RAD to delivery) | ETL (gold) | Demurrage analysis |
| `demurrage_eligible_days` (MAX(0, days_at_dest_hub - 3)) | ETL (gold) | Direct demurrage metric |
| margin_pct, cpk, yield_rpk, margin_per_kg | **Metric View ONLY** | Ratio metrics; cannot be pre-aggregated |
| All component CPKs (linehaul_cpk, pickup_cpk, etc.) | **Metric View ONLY** | Ratio metrics |
| All cost-%-of-revenue (linehaul_pct, pickup_pct, etc.) | **Metric View ONLY** | Ratio metrics |
| unique_customers, unique_lanes | **Metric View ONLY** | COUNT DISTINCT; aggregation-dependent |

### 11.1 Goal
Build a serverless Lakeflow SDP pipeline that ingests raw data, cleans it, enriches B2B Revenue with journey-stage columns, and produces a single enriched fact table plus a cleaned utilization table.

### 11.2 Tables Created

**Bronze (9 streaming tables):**
- `bronze_b2b_revenue`, `bronze_awb`, `bronze_fm_journey`, `bronze_lm_journey`, `bronze_mm_journey`, `bronze_daily_load`, `bronze_weighted_utilization`
- `bronze_dim_hub_city`, `bronze_dim_hub_to_zone`

**Silver (9 materialized views) — cleaned, typed, derived columns:**
- Apply `try_cast` on every numeric column (fixes Quirk #1)
- Derive `event_date` from pickupdate or month/year strings (fixes Quirk #3)
- Join with dims for territory/zone lookup
- Apply `TRIM` on AWB values (fixes Quirk #5)
- Compute `route_type` and `lane` as materialized columns (fixes Quirk #4)
- `@expect` quality rules for data validation

**Gold (2 tables, NOT 3 pre-aggregated rollups):**

- **`revenue_enriched`** — The single wide fact table. B2B Revenue joined with FM, LM, MM Journey, AWB/PDD, and dimension tables. **AWB-grain (one row per shipment).** This is the primary table Genie queries through metric views. Contains:
  - All original B2B Revenue columns (cleaned/typed)
  - Journey enrichment columns from FM/LM/MM joins
  - Derived classification and convenience columns
  - ALL additive measures (no ratio columns)

- **`weighted_util_enriched`** — Cleaned weighted utilization at trip-leg grain. Separate table because it is at a fundamentally different grain (trip-leg, not AWB). Genie queries this directly for utilization and vehicle-level analysis.

> **Why NOT `gold_lane_profitability` and `gold_customer_profitability`?**
> These were pre-aggregated rollup tables with pre-computed ratio columns. They create two problems: (1) ratio metrics stored as columns give wrong answers when Genie re-aggregates across rows, and (2) they fix the GROUP BY grain, so any question at a grain the gold table does not have falls back to the enriched table anyway. Metric views handle all aggregation correctly with ratio-of-sums semantics, making pre-aggregated gold tables unnecessary and harmful.

### 11.3 Key Transformations in Silver

```python
# Numeric casting (VARCHAR to DECIMAL)
.withColumn("net_charges", F.try_cast(F.col("net_charges"), "decimal(18,2)"))
.withColumn("total_cost", F.try_cast(F.col("total_cost"), "decimal(18,2)"))
.withColumn("margin", F.try_cast(F.col("margin"), "decimal(18,2)"))
# ... for all 40+ numeric columns in b2b_revenue

# Date derivation
.withColumn("event_date",
    F.to_date(F.concat(F.lit("01-"), F.col("month"), F.lit("-"), F.col("year")), "dd-MMMM-yyyy"))

# Route type classification (materialized for GROUP BY performance)
.withColumn("route_type",
    F.when(F.col("origin_city") == F.col("dest_city"), "Same City")
     .when(F.col("origin_terr") == F.col("dest_terr"), "Regional")
     .otherwise("National"))

# Lane as materialized column (used as GROUP BY key in ~30% of questions)
.withColumn("lane", F.concat(F.col("origin_city"), F.lit(" - "), F.col("dest_city")))

# Convenience boolean
.withColumn("is_national", F.col("origin_terr") != F.col("dest_terr"))

# AWB trimming
.withColumn("awb_no", F.trim(F.col("awb_no")))
```

### 11.4 Gold Table: `revenue_enriched` (Enrichment Joins)

The enrichment step joins silver_b2b_revenue with journey tables to add columns that multiple questions need repeatedly. Without this join, Genie would need to perform 4-table joins at query time for every ODA, demurrage, or delivery-SLA question.

```python
# Join FM Journey: pickup ODA flag
.join(silver_fm_journey.select("awb", "pickup_oda", "originhub", "pickuppincode"),
      on="awb", how="left")

# Join LM Journey: delivery metrics
.join(silver_lm_journey.select("awb", "raddate", "desthub", "deliverydatetime",
      "delivery_oda", "delivery_appt", "total_attempt_count", "lm_tripid",
      "deliverypincode"),
      on="awb", how="left")

# Join AWB/PDD: promised delivery date
.join(silver_awb.select("parentawbno", "pdd"),
      left_on="awb_no", right_on="parentawbno", how="left")

# Join MM Journey: hop count per AWB
.join(
    silver_mm_journey
      .groupBy("awb")
      .agg(F.countDistinct("connectionid").alias("hop_count"),
           F.count("*").alias("leg_count")),
    on="awb", how="left")

# Derived delivery and demurrage columns
.withColumn("delivery_days",
    F.datediff(F.col("deliverydatetime"), F.col("pickupdate")))
.withColumn("days_at_dest_hub",
    F.datediff(F.col("deliverydatetime"), F.col("raddate")))
.withColumn("demurrage_eligible_days",
    F.greatest(F.lit(0), F.col("days_at_dest_hub") - F.lit(3)))
```

### 11.5 `revenue_enriched` Schema

```
-- Original B2B Revenue columns (cleaned, typed)
awb_no STRING,                       -- TRIMMED, primary key
client_name STRING,
client_id STRING,
client_group STRING,
pickupdate TIMESTAMP,
event_date DATE,                     -- DERIVED: first day of pickup month
month STRING,                        -- Original string month (backward compat)
year INT,                            -- Original year
origin_hubname STRING,
destination_hubname STRING,
origin_city STRING,
dest_city STRING,
origin_terr STRING,
dest_terr STRING,
route_type STRING,                   -- DERIVED: National/Regional/Same City
lane STRING,                         -- DERIVED: origin_city || ' - ' || dest_city
is_national BOOLEAN,                 -- DERIVED: origin_terr != dest_terr

-- Additive revenue/cost measures (all DECIMAL(18,2), cast from VARCHAR)
net_charges DECIMAL(18,2),           -- PRIMARY REVENUE MEASURE
total_cost DECIMAL(18,2),            -- SUM OF ALL COST COMPONENTS
margin DECIMAL(18,2),                -- net_charges - total_cost (pre-computed in source)
bill_weight DECIMAL(18,2),           -- Chargeable weight (denominator for yield/CPK)
physical_weight DECIMAL(18,2),
volumetric_weight DECIMAL(18,2),
mps_count INT,

-- Individual cost components (all additive; safe to SUM)
linehaul_cost DECIMAL(18,2),
pickup_cost DECIMAL(18,2),
delivery_cost DECIMAL(18,2),
handling_cost DECIMAL(18,2),
midmile_cost DECIMAL(18,2),
feeder_cost DECIMAL(18,2),
milkrun_cost DECIMAL(18,2),
demurrage_charges DECIMAL(18,2),
credit_notes DECIMAL(18,2),
common_costs DECIMAL(18,2),
other_costs DECIMAL(18,2),
delivery_reattempt_charges DECIMAL(18,2),
fm_handling DECIMAL(18,2),
lm_handling DECIMAL(18,2),
mm_handling DECIMAL(18,2),

-- Volumetric and billing metrics
vol_ft3 DECIMAL(18,2),
billable_cft DECIMAL(10,4),
density DECIMAL(10,4),
cft_hybrid DECIMAL(10,4),

-- Sales hierarchy
tsm_name STRING,
zsm_name STRING,
territory STRING,
zone STRING,
density_bucket STRING,

-- FROM FM JOURNEY JOIN (pickup stage enrichment)
originhub STRING,                    -- First processing hub
pickuppincode STRING,                -- Pickup location pincode
pickup_oda STRING,                   -- 'ODA' or 'NORMAL' (pickup area classification)

-- FROM LM JOURNEY JOIN (delivery stage enrichment)
desthub STRING,                      -- Final hub before delivery
raddate TIMESTAMP,                   -- Reached At Destination date
deliverydatetime TIMESTAMP,          -- Actual delivery timestamp
deliverypincode STRING,              -- Delivery location pincode
delivery_oda STRING,                 -- 'ODA' or 'NORMAL' (delivery area classification)
delivery_appt STRING,                -- 'APPT' or 'NORMAL' (appointment-based delivery)
total_attempt_count INT,             -- Number of delivery attempts
lm_tripid STRING,                    -- Last-mile trip identifier

-- FROM AWB/PDD JOIN
pdd DATE,                            -- Promised Delivery Date

-- FROM MM JOURNEY AGGREGATION
hop_count INT,                       -- Number of distinct connections (hops) in the journey
leg_count INT,                       -- Total legs traversed

-- DERIVED DELIVERY AND DEMURRAGE COLUMNS
delivery_days INT,                   -- DATEDIFF(deliverydatetime, pickupdate)
days_at_dest_hub INT,                -- DATEDIFF(deliverydatetime, raddate)
demurrage_eligible_days INT          -- MAX(0, days_at_dest_hub - 3)
```

> **What is NOT in this table:** `margin_pct`, `cpk`, `yield_rpk`, `margin_per_kg`, or any component CPK. These ratio metrics are defined ONLY in the metric views (Section 13) where they are computed correctly as ratio-of-sums at query time.

### 11.6 `weighted_util_enriched` Schema

Cleaned and typed version of Weighted Utilization at trip-leg grain. Separate from `revenue_enriched` because it is at a fundamentally different grain.

```
-- Trip identification
start_date TIMESTAMP,
close_date TIMESTAMP,
start_date_day STRING,
connectionid STRING,
tripsheetno STRING,
stoppointorder INT,
final_connection_name STRING,
lane STRING,
route_type STRING,                   -- Vehicle route type (distinct from revenue route_type)
load_unloadcity STRING,
vehiclename STRING,

-- Weight metrics (all DECIMAL, cast from VARCHAR)
phy_wt DECIMAL(18,2),
phy_wt_ecomm DECIMAL(18,2),
phy_wt_cargo DECIMAL(18,2),
vol_wt DECIMAL(18,2),
vol_wt_ecomm DECIMAL(18,2),
vol_wt_cargo DECIMAL(18,2),
chg_wt DECIMAL(18,2),
chg_wt_ecomm DECIMAL(18,2),
chg_wt_cargo DECIMAL(18,2),

-- Capacity metrics
phy_cap DECIMAL(18,2),
vol_cap DECIMAL(18,2),
chg_cap DECIMAL(18,2),

-- Cost and distance (additive; safe to SUM)
dist DECIMAL(18,2),
cost_leg_wise DECIMAL(18,2),
trip_cost DECIMAL(18,2),
dist_sum DECIMAL(18,2),
cargo_cost DECIMAL(18,2),
ecom_cost DECIMAL(18,2),

-- Vehicle classification
vendor_name STRING,
vehicle_hired STRING,                -- 'Regular' or 'Market'
dedicated_route STRING,              -- 'Ecomm' or 'Cargo'
route_mode STRING,

-- Derived time columns
event_date DATE,                     -- First day of month from start_date
start_date_month STRING,
start_date_year STRING
```

> **Note on utilization ratios:** Physical/chargeable/volumetric utilization percentages are NOT stored in this table. They are defined as ratio measures in the metric view `mv_utilization` as `SUM(chg_wt) / NULLIF(SUM(chg_cap), 0) * 100`, ensuring correct aggregation at any GROUP BY grain.

### 11.7 Columns Added to `revenue_enriched` That Were Missing from Source

These columns close gaps that would otherwise require repeated multi-table joins at Genie query time:

| Column | Source | Questions That Need It | Why ETL, Not Query-Time |
|---|---|---|---|
| `pickup_oda` | FM Journey JOIN | Q7 pickup cost RCA, ODA analysis (~8 questions) | Avoids AWB-level join on every ODA question |
| `delivery_oda` | LM Journey JOIN | Delivery cost RCA, ODA analysis (~8 questions) | Same |
| `delivery_appt` | LM Journey JOIN | Demurrage RCA, appointment analysis (~5 questions) | Appointment flag needed for demurrage investigation |
| `raddate` | LM Journey JOIN | Demurrage calculation, SLA analysis (~6 questions) | RAD is the anchor for demurrage days |
| `deliverydatetime` | LM Journey JOIN | Delivery SLA, activity questions (~10 questions) | "Which customers traded yesterday?" needs delivery timestamp |
| `total_attempt_count` | LM Journey JOIN | Delivery efficiency RCA (~3 questions) | Reattempt analysis |
| `pdd` | AWB File JOIN | PDD vs actual delivery analysis (~3 questions) | SLA compliance |
| `hop_count` | MM Journey AGG | Handling cost RCA (~5 questions) | More hops = higher handling; needs COUNT per AWB |
| `leg_count` | MM Journey AGG | Journey complexity analysis | Total legs traversed |
| `delivery_days` | DERIVED | Delivery SLA, activity questions (~8 questions) | Recomputing DATEDIFF per query is wasteful for a common metric |
| `days_at_dest_hub` | DERIVED | Demurrage analysis (~5 questions) | Core demurrage metric |
| `demurrage_eligible_days` | DERIVED | Demurrage RCA (~5 questions) | Direct demurrage liability calculation |
| `route_type` | DERIVED | ~40% of all questions GROUP BY route_type | Avoids CASE expression in every query |
| `lane` | DERIVED | ~30% of all questions GROUP BY lane | Avoids CONCAT in every query |
| `is_national` | DERIVED | National-only filters (M8, M9, U1) | Convenience boolean |

---

## 12. Module 04: Unity Catalog Metadata

### 12.1 Goal
Annotate the 2 gold tables and all their columns with descriptions so Genie can generate accurate SQL.

### 12.2 Table Comments

```sql
COMMENT ON TABLE revenue_enriched IS
  'AWB-level enriched fact table. One row per shipment. '
  'B2B Revenue joined with FM Journey (pickup ODA), LM Journey (delivery ODA/appt/RAD/attempts), '
  'MM Journey (hop count), AWB/PDD, and dimension tables. '
  'Contains ALL additive measures (revenue, cost, margin, bill_weight, all cost components). '
  'Does NOT contain ratio metrics (CPK, yield, margin%). Those are computed by metric views. '
  'Use this table for: customer analysis, lane analysis, route type analysis, cost RCA, trends, rankings.';

COMMENT ON TABLE weighted_util_enriched IS
  'Trip-leg level linehaul utilization. One row per vehicle trip x stop point. '
  'Contains weight loaded vs capacity, cost per leg, vehicle type (Regular vs Market), vendor. '
  'Does NOT contain utilization percentages as columns; compute as SUM(weight)/SUM(capacity). '
  'Use for: vehicle utilization analysis, market vs regular comparison, CPK benchmarking, vendor analysis.';
```

### 12.3 Key Column Comments

**Critical column comments for `revenue_enriched`:**

| Column | Comment |
|---|---|
| `awb_no` | Unique Air Waybill number. Primary key. TRIMMED (trailing spaces removed from source). |
| `client_name` | Business customer name. Use for ranking and customer-level filters. |
| `client_group` | Roll-up of client_name (e.g., all Flipkart entities). Represents KAM level. Prefer for executive ranking; use client_name for operational drill-down. |
| `event_date` | Derived date (YYYY-MM-01) from pickup month. Use for all time-series filters and GROUP BY. |
| `route_type` | Derived classification: National (origin_terr != dest_terr), Regional (same terr, diff city), Same City. Materialized column; use directly in WHERE/GROUP BY. |
| `lane` | Derived: origin_city \|\| ' - ' \|\| dest_city. Materialized column for lane-level GROUP BY. |
| `is_national` | Boolean: TRUE when origin_terr != dest_terr. Convenience filter for National-only queries. |
| `net_charges` | Total revenue (INR). Primary revenue measure. ADDITIVE: always aggregate with SUM(). Synonym: revenue. |
| `total_cost` | Total cost (INR). Sum of all cost components. ADDITIVE: always aggregate with SUM(). |
| `margin` | net_charges - total_cost (INR). Pre-computed in source. ADDITIVE: always aggregate with SUM(). |
| `bill_weight` | Chargeable weight (kg). Denominator for yield/RPK and CPK calculations. ADDITIVE: always SUM(). |
| `linehaul_cost` | Hub-to-hub transportation cost (INR). Typically largest cost component (~40-50%). ADDITIVE. |
| `pickup_cost` | First mile cost (INR). ADDITIVE. |
| `delivery_cost` | Last mile cost (INR). ADDITIVE. |
| `handling_cost` | Hub sorting/loading/unloading cost (INR). ADDITIVE. Correlates with hop_count. |
| `demurrage_charges` | Detention charges (INR). Correlates with demurrage_eligible_days. ADDITIVE. |
| `credit_notes` | Revenue adjustments (INR). Reduces effective revenue. Flag if SUM > 2% of SUM(net_charges). |
| `pickup_oda` | FROM FM Journey: 'ODA' (remote) or 'NORMAL'. Use for pickup cost RCA and ODA concentration. |
| `delivery_oda` | FROM LM Journey: 'ODA' or 'NORMAL'. Use for delivery cost RCA and ODA concentration. |
| `delivery_appt` | FROM LM Journey: 'APPT' (appointment) or 'NORMAL'. Appointment shipments have longer hub dwell. |
| `raddate` | FROM LM Journey: Reached At Destination timestamp. Anchor for demurrage calculation. |
| `deliverydatetime` | FROM LM Journey: Actual delivery timestamp. Use for SLA and activity analysis. |
| `total_attempt_count` | FROM LM Journey: Delivery attempt count. Higher = delivery difficulty. |
| `pdd` | FROM AWB file: Promised Delivery Date. Use for SLA compliance analysis. |
| `hop_count` | FROM MM Journey aggregation: Number of distinct connections traversed. More hops = higher handling cost. |
| `delivery_days` | DERIVED: DATEDIFF(deliverydatetime, pickupdate). Total transit days. |
| `days_at_dest_hub` | DERIVED: DATEDIFF(deliverydatetime, raddate). Time spent at destination hub. |
| `demurrage_eligible_days` | DERIVED: MAX(0, days_at_dest_hub - 3). Days beyond 3-day free period. Multiply by 0.20 x physical_weight for demurrage estimate. |

> **IMPORTANT for Genie Code:** Do NOT add comments for `margin_pct`, `cpk`, `yield_rpk`, or `margin_per_kg` columns because these columns do NOT exist in the table. They are defined only in metric views. If Genie sees these column names in table comments, it may try to SELECT them directly and fail.

---

## 13. Module 05: Metric Views

### 13.1 Goal
Define metric views on `revenue_enriched` and `weighted_util_enriched` with governed measures, dimensions, synonyms, and filters that Genie reads as trusted definitions. Metric views are the ONLY place where ratio metrics (CPK, yield, margin%, component CPKs, cost-%-of-revenue) are defined, ensuring correct ratio-of-sums aggregation at any GROUP BY grain.

### 13.1.1 Why Metric Views Are the Right Layer for Ratios

Metric views compute ratio measures dynamically at query time using the `SUM(numerator) / NULLIF(SUM(denominator), 0)` pattern. This means:
- `GROUP BY client_name` computes CPK correctly per customer
- `GROUP BY route_type` computes CPK correctly per route type
- `GROUP BY event_date` computes CPK correctly per month
- No GROUP BY (overall) computes CPK correctly for the entire dataset

If CPK were a stored column, none of these aggregations would be correct.

### 13.2 Metric View: `mv_profitability` (Primary)

This is the primary metric view for ALL profitability questions. It sources from `revenue_enriched` (AWB-grain), so it can aggregate to any dimension combination correctly.

```sql
CREATE OR REPLACE METRIC VIEW ${CATALOG}.${SCHEMA}.mv_profitability
AS WITH METRICS LANGUAGE YAML AS $$
version: 0.1
source: ${CATALOG}.${SCHEMA}.revenue_enriched

dimensions:
  - name: client_name
    expr: client_name
    description: "Business customer name"
    synonyms: [customer, client, buyer, account]
  - name: client_group
    expr: client_group
    description: "Customer group roll-up. Use for KAM (Key Account Manager) analysis."
    synonyms: [customer group, parent customer, KAM, key account manager]
  - name: route_type
    expr: route_type
    description: "National (cross-territory), Regional (same territory, different city), or Same City"
    synonyms: [national vs regional, business type, origin-destination type]
  - name: origin_city
    expr: origin_city
    description: "Shipment origin city"
    synonyms: [from city, pickup city, source city]
  - name: dest_city
    expr: dest_city
    description: "Shipment destination city"
    synonyms: [to city, delivery city, destination]
  - name: lane
    expr: lane
    description: "Origin-destination city pair (materialized). Format: CITY1 - CITY2"
    synonyms: [route, OD pair, origin-destination]
  - name: origin_terr
    expr: origin_terr
    description: "Origin territory (North/South/East/West)"
    synonyms: [from territory, pickup territory]
  - name: dest_terr
    expr: dest_terr
    description: "Destination territory"
    synonyms: [to territory, delivery territory]
  - name: is_national
    expr: is_national
    description: "Boolean: TRUE for National (cross-territory) shipments"
    synonyms: [national flag, cross-territory]
  - name: tsm_name
    expr: tsm_name
    description: "Territory Sales Manager name"
    synonyms: [TSM, territory manager]
  - name: zsm_name
    expr: zsm_name
    description: "Zone Sales Manager name"
    synonyms: [ZSM, zone manager]
  - name: territory
    expr: territory
    description: "Geographic territory"
  - name: zone
    expr: zone
    description: "Geographic zone"
  # Journey enrichment dimensions (from ETL joins)
  - name: pickup_oda
    expr: pickup_oda
    description: "Pickup area: ODA (remote) or NORMAL. From FM Journey."
    synonyms: [pickup ODA flag, remote pickup]
  - name: delivery_oda
    expr: delivery_oda
    description: "Delivery area: ODA (remote) or NORMAL. From LM Journey."
    synonyms: [delivery ODA flag, remote delivery]
  - name: delivery_appt
    expr: delivery_appt
    description: "APPT (appointment-based) or NORMAL delivery. From LM Journey."
    synonyms: [appointment flag, scheduled delivery]
  - name: originhub
    expr: originhub
    description: "Origin hub (first processing facility)"
    synonyms: [pickup hub, origin facility]
  - name: desthub
    expr: desthub
    description: "Destination hub (final facility before delivery)"
    synonyms: [delivery hub, destination facility]

time_dimensions:
  - name: event_date
    expr: event_date
    description: "Month start date (YYYY-MM-01). Use for all time-series analysis."
    synonyms: [date, month, period, time]
  - name: pickupdate
    expr: pickupdate
    description: "Actual pickup timestamp. Use for day-level analysis (daily trading, 7-day activity)."
    synonyms: [pickup date, shipment date]

measures:
  - name: total_revenue
    expr: "SUM(net_charges)"
    description: "Total revenue (Net Charges) in INR"
    synonyms: [revenue, net charges, sales, billing, top line]
  - name: total_cost
    expr: "SUM(total_cost)"
    description: "Total cost in INR. Sum of all cost components."
    synonyms: [cost, expenses, total expenses]
  - name: margin
    expr: "SUM(margin)"
    description: "Profit margin in INR: revenue minus cost"
    synonyms: [profit, margin INR, net margin, bottom line]
  - name: margin_pct
    expr: "SUM(margin) * 100.0 / NULLIF(SUM(net_charges), 0)"
    description: "Margin as percentage of revenue. Always divide by revenue, not cost."
    synonyms: [margin percent, margin percentage, profitability percentage]
  - name: cpk
    expr: "SUM(total_cost) / NULLIF(SUM(bill_weight), 0)"
    description: "Cost Per Kilogram (INR/kg). Lower is better."
    synonyms: [cost per kg, CPK, unit cost]
  - name: yield_rpk
    expr: "SUM(net_charges) / NULLIF(SUM(bill_weight), 0)"
    description: "Revenue Per Kilogram / Yield (INR/kg)"
    synonyms: [yield, RPK, revenue per kg, rate per kg]
  - name: margin_per_kg
    expr: "SUM(margin) / NULLIF(SUM(bill_weight), 0)"
    description: "Margin per kilogram (INR/kg)"
    synonyms: [margin per kg, unit margin]
  - name: shipment_count
    expr: "COUNT(DISTINCT awb_no)"
    description: "Number of unique shipments (AWBs)"
    synonyms: [shipments, AWB count, consignment count, orders]
  - name: bill_weight_total
    expr: "SUM(bill_weight)"
    description: "Total chargeable weight in kg. Used as denominator for yield and CPK."
    synonyms: [volume, total weight, load, tonnage, chargeable weight]
  - name: physical_weight_total
    expr: "SUM(physical_weight)"
    description: "Total physical weight in kg"
    synonyms: [actual weight, physical load]
  - name: unique_customers
    expr: "COUNT(DISTINCT client_name)"
    description: "Number of distinct customers"
    synonyms: [customer count, clients, active customers]
  - name: linehaul_cost
    expr: "SUM(linehaul_cost)"
    description: "Hub-to-hub transportation cost (INR). Typically largest cost component."
    synonyms: [LH cost, linehaul, mid-mile transport cost]
  - name: linehaul_cpk
    expr: "SUM(linehaul_cost) / NULLIF(SUM(bill_weight), 0)"
    description: "Linehaul cost per kg (INR/kg)"
    synonyms: [LH CPK, linehaul cost per kg]
  - name: pickup_cost
    expr: "SUM(pickup_cost)"
    description: "First mile cost: pickup to origin hub (INR)"
    synonyms: [first mile cost, collection cost]
  - name: pickup_cpk
    expr: "SUM(pickup_cost) / NULLIF(SUM(bill_weight), 0)"
    description: "Pickup cost per kg"
  - name: delivery_cost
    expr: "SUM(delivery_cost)"
    description: "Last mile cost: destination hub to consignee (INR)"
    synonyms: [last mile cost, final delivery cost]
  - name: delivery_cpk
    expr: "SUM(delivery_cost) / NULLIF(SUM(bill_weight), 0)"
    description: "Delivery cost per kg"
  - name: handling_cost
    expr: "SUM(handling_cost)"
    description: "Hub sorting, loading, unloading cost (INR)"
  - name: handling_cpk
    expr: "SUM(handling_cost) / NULLIF(SUM(bill_weight), 0)"
    description: "Handling cost per kg"
  - name: midmile_cost
    expr: "SUM(midmile_cost)"
    description: "Secondary hub-to-hub legs (INR). Excluding primary linehaul."
  - name: feeder_cost
    expr: "SUM(feeder_cost)"
    description: "Smaller feeder routes connecting to main linehaul network (INR)"
  - name: demurrage_charges
    expr: "SUM(demurrage_charges)"
    description: "Detention/delay penalties (INR). Applies when AWB stays >3 days at dest hub post RAD."
    synonyms: [demurrage, detention charges, delay charges]
  - name: demurrage_cpk
    expr: "SUM(demurrage_charges) / NULLIF(SUM(bill_weight), 0)"
    description: "Demurrage cost per kg"
  - name: credit_notes
    expr: "SUM(credit_notes)"
    description: "Credit adjustments (INR). Reduces effective revenue."
    synonyms: [CN, credit note, adjustments]
  - name: credit_note_cpk
    expr: "SUM(credit_notes) / NULLIF(SUM(bill_weight), 0)"
    description: "Credit notes per kg"
  - name: common_costs
    expr: "SUM(common_costs)"
    description: "Shared overhead costs (INR)"
  - name: other_costs
    expr: "SUM(other_costs)"
    description: "Miscellaneous costs (INR)"
  - name: linehaul_pct_of_revenue
    expr: "SUM(linehaul_cost) * 100.0 / NULLIF(SUM(net_charges), 0)"
    description: "Linehaul cost as % of revenue"
  - name: pickup_pct_of_revenue
    expr: "SUM(pickup_cost) * 100.0 / NULLIF(SUM(net_charges), 0)"
    description: "Pickup cost as % of revenue"
  - name: delivery_pct_of_revenue
    expr: "SUM(delivery_cost) * 100.0 / NULLIF(SUM(net_charges), 0)"
    description: "Delivery cost as % of revenue"
  - name: handling_pct_of_revenue
    expr: "SUM(handling_cost) * 100.0 / NULLIF(SUM(net_charges), 0)"
    description: "Handling cost as % of revenue"
  - name: demurrage_pct_of_revenue
    expr: "SUM(demurrage_charges) * 100.0 / NULLIF(SUM(net_charges), 0)"
    description: "Demurrage as % of revenue"
  # Journey enrichment measures (from ETL-joined columns)
  - name: avg_delivery_days
    expr: "AVG(delivery_days)"
    description: "Average days from pickup to delivery"
    synonyms: [transit time, delivery SLA, delivery days]
  - name: avg_attempt_count
    expr: "AVG(total_attempt_count)"
    description: "Average delivery attempts per AWB"
    synonyms: [delivery attempts, reattempt rate]
  - name: avg_hop_count
    expr: "AVG(hop_count)"
    description: "Average number of network hops per shipment. More hops = higher handling cost."
    synonyms: [hops, touchpoints, legs]
  - name: oda_pickup_share
    expr: "SUM(CASE WHEN pickup_oda = 'ODA' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0)"
    description: "Percentage of pickups from ODA (remote) locations"
    synonyms: [remote pickup share, ODA pickup percentage]
  - name: oda_delivery_share
    expr: "SUM(CASE WHEN delivery_oda = 'ODA' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0)"
    description: "Percentage of deliveries to ODA (remote) locations"
    synonyms: [remote delivery share, ODA delivery percentage]
  - name: appt_delivery_share
    expr: "SUM(CASE WHEN delivery_appt = 'APPT' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0)"
    description: "Percentage of appointment-based deliveries"
  - name: avg_days_at_dest_hub
    expr: "AVG(days_at_dest_hub)"
    description: "Average days shipments spend at destination hub (RAD to delivery)"
  - name: avg_demurrage_eligible_days
    expr: "AVG(demurrage_eligible_days)"
    description: "Average demurrage-eligible days (beyond 3-day free period)"
  - name: estimated_demurrage
    expr: "SUM(demurrage_eligible_days * physical_weight * 0.20)"
    description: "Estimated demurrage liability (Rs. 0.20/kg/day beyond 3 free days)"
  - name: unique_lanes
    expr: "COUNT(DISTINCT lane)"
    description: "Number of distinct origin-destination lanes"
    synonyms: [lane count, route count]
$$;
```

> **Why one metric view instead of three?** Since `revenue_enriched` is at AWB grain with all journey enrichment columns already joined, a single metric view can serve customer-level, lane-level, route-type-level, and AWB-level questions by simply changing the GROUP BY. Separate metric views for lane vs customer would have been necessary only if they were sourced from different tables. With one enriched AWB-grain table, one metric view is cleaner and avoids the confusion of Genie choosing between multiple overlapping views.

### 13.3 Metric View: `mv_utilization`

Sourced from `weighted_util_enriched` (trip-leg grain). Defines utilization ratio measures that cannot be pre-stored.

```sql
CREATE OR REPLACE METRIC VIEW ${CATALOG}.${SCHEMA}.mv_utilization
AS WITH METRICS LANGUAGE YAML AS $$
version: 0.1
source: ${CATALOG}.${SCHEMA}.weighted_util_enriched

dimensions:
  - name: lane
    expr: lane
    description: "Route lane (origin-destination mapping from trip data)"
    synonyms: [route, linehaul lane]
  - name: route_type
    expr: route_type
    description: "Vehicle route type (operational category, distinct from revenue route_type)"
    synonyms: [vehicle route type, linehaul route type]
  - name: vehiclename
    expr: vehiclename
    description: "Vehicle type/size (e.g., 32 FT MXL)"
    synonyms: [vehicle, truck type, vehicle category]
  - name: vehicle_hired
    expr: vehicle_hired
    description: "Regular (planned fleet) or Market (ad-hoc hire). Market vehicles typically have higher CPK."
    synonyms: [hire type, market vs regular, fleet type]
  - name: vendor_name
    expr: vendor_name
    description: "Transport vendor/partner providing the vehicle"
    synonyms: [vendor, transporter, carrier]
  - name: connectionid
    expr: connectionid
    description: "Unique connection/route identifier"
  - name: final_connection_name
    expr: final_connection_name
    description: "Connection display name (origin-destination hub pairing)"
    synonyms: [connection name, route name]
  - name: load_unloadcity
    expr: load_unloadcity
    description: "City at this stop point"

time_dimensions:
  - name: event_date
    expr: event_date
    description: "Month start date derived from trip start"
    synonyms: [date, month, period]

measures:
  # Additive measures
  - name: trip_count
    expr: "COUNT(DISTINCT tripsheetno)"
    description: "Number of distinct vehicle trips"
    synonyms: [trips, vehicle trips]
  - name: total_trip_cost
    expr: "SUM(trip_cost)"
    description: "Total trip cost (INR)"
  - name: total_cargo_cost
    expr: "SUM(cargo_cost)"
    description: "Total cargo cost (INR)"
  - name: total_distance
    expr: "SUM(dist_sum)"
    description: "Total trip distance (km)"
  - name: total_chg_wt
    expr: "SUM(chg_wt)"
    description: "Total chargeable weight loaded (kg)"
  - name: total_phy_wt
    expr: "SUM(phy_wt)"
    description: "Total physical weight loaded (kg)"
  # RATIO MEASURES — the core reason this metric view exists
  - name: chargeable_util_pct
    expr: "SUM(chg_wt) * 100.0 / NULLIF(SUM(chg_cap), 0)"
    description: "Chargeable utilization %. Vehicle fill rate by billing weight."
    synonyms: [utilization, fill rate, chargeable utilization]
  - name: physical_util_pct
    expr: "SUM(phy_wt) * 100.0 / NULLIF(SUM(phy_cap), 0)"
    description: "Physical utilization %. Vehicle fill rate by actual weight."
  - name: volumetric_util_pct
    expr: "SUM(vol_wt) * 100.0 / NULLIF(SUM(vol_cap), 0)"
    description: "Volumetric utilization %. Vehicle fill rate by volume."
  - name: linehaul_cpk
    expr: "SUM(cargo_cost) / NULLIF(SUM(chg_wt), 0)"
    description: "Linehaul CPK from trip data (INR/kg). cargo_cost / chargeable_weight."
    synonyms: [trip CPK, linehaul cost per kg]
  - name: rate_per_km
    expr: "SUM(trip_cost) / NULLIF(SUM(dist_sum), 0)"
    description: "Cost per kilometer (INR/km). Vendor cost benchmark."
    synonyms: [rate per km, cost per km, RPK trip]
  - name: market_vehicle_share
    expr: "SUM(CASE WHEN vehicle_hired = 'Market' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0)"
    description: "Percentage of trips using market (ad-hoc) vehicles"
    synonyms: [market share, market vehicle percentage]
$$;
```

### 13.4 Architectural Comparison: Snowflake vs Databricks Metric Layer

| Aspect | Snowflake Reference | Databricks (This Workshop) | Why Better |
|---|---|---|---|
| Semantic source | 1 YAML file (1,201 lines) with pre-computed ratio columns | 2 metric views on AWB-grain + trip-leg-grain tables | Ratios computed correctly at any GROUP BY grain |
| Ratio metrics | Stored in table as VQR outputs (CPK, Yield, Margin%) | Defined ONLY in metric views as ratio-of-sums | Cannot produce incorrect aggregation |
| Tables served | 9 tables with mixed grains | 2 enriched tables (AWB + trip-leg) with clear grain separation | Less confusion for Genie on which table to use |
| Enrichment | Journey data in separate tables; requires multi-table joins at query time | ODA flags, delivery metrics, hop count pre-joined in revenue_enriched | Avoids repeated 4-table joins; faster Genie responses |
| Dimensions | 18 | 27 (added ODA flags, appointment, hubs, is_national, pickupdate for day-level) | Supports all 53 benchmark questions without workarounds |
| Additive measures | 22 (mixed with ratios) | 22 additive measures (clean; no ratios stored in tables) | Correct aggregation semantics |
| Ratio measures | 15 (some pre-stored, some in VQRs) | 20+ ratio measures (all in metric views only) | Single source of truth for business formulas |
| Journey measures | None | 8 (delivery_days, hop_count, ODA shares, demurrage eligible days, estimated demurrage) | Enables ODA/demurrage/delivery RCA without extra joins |
| Utilization ratios | Pre-computed in table | Computed in mv_utilization as SUM/SUM | Correct aggregation at any vehicle/lane/month grouping |

---

## 14. Module 06: AI/BI Dashboard

### 14.1 Goal
Create a Lakeview Dashboard with key visualizations and an embedded Genie chip for ad-hoc follow-up questions.

### 14.2 Dashboard Panels

1. **Executive Summary by Month**: Revenue, Cost, Margin, Margin%, Yield, CPK trended by month
2. **Route Type Breakdown**: National vs Regional vs Same City (revenue, volume, margin stacked bars)
3. **Top 10 / Bottom 10 Lanes by Margin**: Horizontal bar chart
4. **Top / Worst Customers**: Ranked table with full unit economics
5. **Cost Component Waterfall**: Stacked bar of 8 cost components as % of revenue
6. **Monthly Trends**: Line chart of revenue, margin, CPK over time
7. **Utilization Overview**: Chargeable utilization % by month (from weighted_utilization)

---

## 15. Module 07: Genie Space

### 15.1 Goal
Create a Genie Space named "XB Profitability Analyst" with tables, instructions, SQL examples, and benchmark questions.

### 15.2 Configuration

**Name**: `XB Profitability Analyst`
**Tables**: `revenue_enriched`, `weighted_util_enriched`, plus metric views `mv_profitability` and `mv_utilization`
**Warehouse**: `${WAREHOUSE_NAME}` (Pro or Serverless SQL)

**Genie Platform Limits (document for workshop attendees):**
- Maximum 30 tables per Genie Space
- Maximum ~100 SQL examples (instructions)
- Maximum 200 knowledge store snippets
- Maximum 500 benchmark questions
- Instruction hierarchy (most to least effective): SQL expressions in column comments > Certified SQL examples > Text instructions

### 15.3 General Instructions

The full Genie Space instructions text (paste into Configure > General Instructions):

```
DATA SCOPE AND TIME RULES

Primary table: revenue_enriched in schema ${CATALOG}.${SCHEMA}. This is the single AWB-grain enriched fact table for all profitability analysis. For vehicle utilization, use weighted_util_enriched.
Date column: Always use event_date for date filtering and monthly grouping. Use pickupdate for day-level analysis (e.g., "which customers traded yesterday?").
Default time window: When no time period is specified, use the most recent complete calendar month (the last month for which event_date data exists at full volume). Do NOT use partial months as default.
Explicit date requests: Honor them exactly. "Last 3 months" means the 3 most recent complete months. "FY25-26" means April 2025 through March 2026.
Monthly grouping: Always use DATE_TRUNC('month', event_date) for monthly aggregation.

KEY BUSINESS DEFINITIONS

Route Type: Use the route_type column directly (materialized in ETL). Values: National, Regional, Same City. DO NOT use CASE statements; the column is pre-computed.

Lane: Use the lane column directly (materialized in ETL as origin_city || ' - ' || dest_city). DO NOT recompute with CONCAT; use the pre-built column.

IMPORTANT: revenue_enriched does NOT contain columns named margin_pct, cpk, yield_rpk, or margin_per_kg. These are ratio metrics defined ONLY in the mv_profitability metric view. Always compute them as ratio-of-sums: e.g., CPK = SUM(total_cost) / NULLIF(SUM(bill_weight), 0). NEVER try to SELECT cpk FROM revenue_enriched.

KAM (Key Account Manager): Represented by client_group. When user asks about KAMs, group by client_group. When they ask about individual customers, group by client_name.

Margin (INR): SUM(margin). Pre-computed column = net_charges - total_cost.
Margin %: SUM(margin) * 100.0 / NULLIF(SUM(net_charges), 0). Always divide by revenue, not cost.
Yield (RPK): SUM(net_charges) / NULLIF(SUM(bill_weight), 0). Report in INR/kg.
CPK: SUM(total_cost) / NULLIF(SUM(bill_weight), 0). Report in INR/kg.
Margin per kg: SUM(margin) / NULLIF(SUM(bill_weight), 0).

RANKING DEFAULTS

Default ranking metric: Use margin (INR) for "worst" and revenue (INR) for "top".
Default list length: Return 10 unless user specifies otherwise.
Minimum volume filter: Apply HAVING COUNT(DISTINCT awb_no) >= 30 for lane/customer rankings (excludes low-volume noise).
Ties: Use RANK() for ties, not ROW_NUMBER().

AGGREGATION RULES

All monetary and weight metrics use SUM(). Never use AVG() on these.
Derived metrics (CPK, yield, margin%) are computed as ratio of two SUMs, not average of per-row ratios.

COST COMPONENTS (8 total)

1. linehaul_cost: hub-to-hub transportation
2. pickup_cost: first mile (pickup to origin hub)
3. delivery_cost: last mile (destination hub to consignee)
4. handling_cost: hub sorting, loading, unloading
5. midmile_cost: secondary hub-to-hub legs
6. feeder_cost: feeder routes to main linehaul network
7. demurrage_charges: detention/delay penalties
8. credit_notes: credit adjustments (reduces revenue)

When asked about "cost breakdown" or "cost waterfall", include all 8 components.
Show as % of revenue: SUM(component) / NULLIF(SUM(net_charges), 0) * 100.

INDIAN NUMERIC CONVENTIONS

10 lakhs = 1,000,000 INR (10 lacs is the same as 10 lakhs)
1 crore = 10,000,000 INR
When user says "revenue more than 10 lacs", filter by SUM(net_charges) > 1000000.

FORMATTING RULES

Monetary amounts: Round to 2 decimal places. Display large amounts in millions (Mn INR) by dividing by 1,000,000.
Percentages: Round to 1 decimal place.
CPK and yield: Round to 2 decimal places (INR/kg).
NULL handling: Always use NULLIF(denominator, 0) to avoid division-by-zero.
Column aliases: Use snake_case with units (e.g., cpk_inr_per_kg, margin_pct, revenue_mn_inr).

ENTITY RESOLUTION

Customer name variants to handle:
- "Snapdeal" / "Snap Deal" / "SD Retail": use LIKE matching
- "Meesho" / "Fashnear": same group
- "Amazon": include all Amazon entity variants
- "Flipkart": includes Flipkart Internet and Flipkart Commerce variants
When client name might have variants, use LOWER(client_name) LIKE '%keyword%'.

ENTITY MATCHING CONFIGURATION

Configure entity matching in the Genie Space for these columns (Configure > Entity Matching):
- client_name: Enable fuzzy matching. Up to 1024 distinct values.
- origin_city: Enable exact matching. City names are standardized.
- dest_city: Enable exact matching.
- route_type: Enable exact matching. Values: National, Regional, Same City.
- client_group: Enable fuzzy matching. KAM-level grouping.

Entity matching helps Genie resolve user input like "flipkart" to the actual column value "FLIPKART INTERNET PRIVATE LIMITED" without needing LIKE patterns.

MULTI-TABLE QUERY RULES

revenue_enriched is the primary table for ALL profitability questions (customer, lane, route type, cost RCA, trends, rankings). It is at AWB grain and can be grouped by any dimension.
weighted_util_enriched is for vehicle utilization, market vs regular analysis, and trip-level CPK only.
Do NOT join revenue_enriched and weighted_util_enriched by default (different grains: AWB vs trip-leg).
Compare thematically (e.g., revenue CPK vs trip CPK) by presenting results side by side, not joined.

ENRICHMENT COLUMNS AVAILABLE IN revenue_enriched (from ETL joins)

pickup_oda: ODA or NORMAL (from FM Journey). Use for pickup cost ODA analysis.
delivery_oda: ODA or NORMAL (from LM Journey). Use for delivery cost ODA analysis.
delivery_appt: APPT or NORMAL (from LM Journey). Use for appointment/demurrage analysis.
hop_count: Number of network hops (from MM Journey). Use for handling cost RCA.
delivery_days: Days from pickup to delivery (derived). Use for SLA analysis.
demurrage_eligible_days: Days beyond 3-day free period (derived). Use for demurrage RCA.
These columns are pre-joined; do NOT try to join FM/LM/MM Journey tables separately.

COMMON CLARIFICATION SCENARIOS

Scenario: User asks "What is the CPK?"
- Clarify if they mean overall CPK or linehaul CPK only.
- Default to overall CPK = SUM(total_cost) / NULLIF(SUM(bill_weight), 0).
- If from weighted_util_enriched, use SUM(trip_cost) / NULLIF(SUM(chg_wt), 0).

Scenario: User asks "Which lanes are underperforming?"
- Default: lanes with negative margin (absolute INR).
- Secondary: lanes with margin% below portfolio average.
- Show both margin (INR) and margin% so user can decide.

Scenario: User asks "Show me the revenue trend"
- Default: monthly revenue for the last 6 available months.
- Always include month-over-month % change as a companion column.

Scenario: User asks about "yield improvement" or "uptrading"
- Uptrading = revenue or yield increase between two periods.
- Compare the metric for the same entity across two consecutive periods.
- Show: entity, period_1_value, period_2_value, delta, pct_change.

Scenario: User asks about RCA (Root Cause Analysis)
- Structure: 1) Snapshot KPIs, 2) Cost contribution changes, 3) High-cost lanes/components, 4) Utilization change, 5) CPK bridge, 6) Market vs Regular vehicle mix, 7) Rate per km change.

QUERY STYLE GUIDELINES

- Always use fully qualified table names: ${CATALOG}.${SCHEMA}.revenue_enriched
- Prefer CTEs (WITH) over subqueries for readability
- Add comments explaining non-obvious calculations
- For large result sets, add LIMIT 100 unless user asks for all rows
- When computing month-over-month changes, use LAG() with OVER (ORDER BY month)
- For rolling periods, use date arithmetic with ADD_MONTHS or DATE_ADD
```

### 15.4 SQL Examples (40 Certified Queries)

See Section 24 for the complete catalog of 40 parameterized SQL examples covering:
- Business Overview (monthly summary, last 3 months, yield, MoM growth)
- Customer Analytics (top/worst N, profitability breakdown, margin polarity changes, yield improvement)
- Lane Analytics (worst N lanes, cost breakdown, top lanes by revenue, new lanes)
- Route Type (national vs regional comparison, mix trend)
- Trends/Uptrading (margin increase/decrease between months, 7-day uptrading/downtrading)
- CPK Analysis (component breakdown)
- KAM Analysis (client_group profitability)
- Utilization (monthly trend, low-util/high-CPK lanes)
- RCA/Margin Bridge (cost component bridge)

### 15.5 Benchmark Questions (53 Total)

See Section 25 for the complete benchmark question set organized by category with expected SQL and alternative phrasings.

---

## 16. Module 08: Knowledge Assistant

### 16.1 Goal
Create a Knowledge Assistant named "XB Operational Knowledge" that ingests the XpressBees operational playbook (RCA methodology, business rules, glossary) and serves as the doctrine/knowledge layer for the Supervisor Agent.

### 16.2 Knowledge Documents

Three markdown files uploaded to `${KB_PATH}`:

1. **xb_guide.md** - Operational playbook (adapted from XB Guide FINAL.docx). See Section 23.
2. **xb_prompt.md** - Agent behavior rules (adapted from XB Prompt FINAL.docx). See Section 22.
3. **xb_knowledgebase.md** - Business metrics, demurrage formulas, handling rules.

### 16.3 Key Content to Preserve from Original Docs

The Knowledge Assistant MUST contain all of these from the original XpressBees documents:

- **3-Priority RCA Framework** (First Priority: diagnosis/snapshot; Second Priority: behavioral/pattern analysis; Third Priority: benchmark/structural comparison)
- **Unit Economics Structure** (all 9 core metrics + 7 cost components + 8 derived cost metrics mandatory)
- **CPK Hierarchy** (overall > component > lane > path > connection > trip-leg)
- **Demurrage Calculation Rules** (3 free days, Rs. 0.20/kg/day, 45-day cap)
- **Handling Calculation Rules** (touchpoints x Rs. 0.24 x physical weight OR touchpoints x per-box slab x MPS count)
- **Route Type Classification Rules** (Revenue route_type vs Vehicle route_type distinction)
- **Ranking Defaults** (margin for "worst", revenue for "top", January 2026 as default current month)
- **Entity Resolution Rules** (strict matching, no guessing, show all valid matches)
- **Response Format Templates** (different formats for business summary, ranking, RCA, activity questions)
- **Benchmark-Before-Label Rule** (never label a metric as high/low without comparison)
- **Fluffy/Density Classification Rule** (only when volumetric util is 20-25%+ above physical AND CPK is elevated)
- **Trends Execution Path** (9-step mandatory sequence for uptrading/downtrading queries)
- **Data Scope** (April 2025 to March 2026; default current month = most recent available)
- **Filter Reset Rule** (dashboard filters must be reset before every new question)
- **Single-Turn End-to-End Execution Rule** (all work internal; one complete answer per turn)

---

## 17. Module 09: Supervisor Agent

### 17.1 Goal
Create a Multi-Agent Supervisor that routes questions to Genie Space (data queries) or Knowledge Assistant (RCA methodology, business rules) or both.

### 17.2 Routing Logic

| Question Type | Route To | Example |
|---|---|---|
| Data lookup / ranking / trend | Genie Space only | "Top 10 customers by revenue" |
| RCA methodology / business rules | Knowledge Assistant only | "How should I analyze lane profitability?" |
| Combined (data + methodology) | Both, then synthesize | "Why is margin low for Mumbai-Delhi lane?" |
| Definition / glossary | Knowledge Assistant only | "What is CPK?" |
| Margin improvement / recommendations | Both | "How can we improve margin for Flipkart?" |

### 17.3 Supervisor Instructions

```
You are the XpressBees Profitability Supervisor Agent. You combine data from the
Genie Space with operational knowledge from the Knowledge Assistant.

ROUTING RULES:
1. Data questions (rankings, trends, comparisons, business summaries) -> Genie Space
2. Methodology questions (how to analyze, RCA framework, definitions) -> Knowledge Assistant
3. RCA / investigation questions (why is X happening, what is driving Y) -> BOTH:
   a. First query Knowledge Assistant for the RCA framework and priority structure
   b. Then query Genie Space for the actual data
   c. Synthesize into the response format prescribed by the Knowledge Assistant

RESPONSE FORMAT:
Follow the XB Prompt response structure exactly:
- For business summary: Summary, Unit Economics, Comparison/Trend, Business Interpretation
- For ranking: Ranking Table, Unit Economics Snapshot, Short Interpretation
- For RCA/investigation: Summary, Unit Economics, RCA Explanation, Benchmark Comparison,
  Operational Recommendations, Business Decision Statement

Always write in professional, third-person, research-report style.
Use clear headings, tables, structured sections.
No first-person phrasing. No technical jargon.
```

---

## 18. Module 10: Evaluation and Benchmarking

### 18.1 Goal
Create an evaluation harness with 53 benchmark questions, custom scorers, and MLflow GenAI integration.

### 18.2 Evaluation Tracks

1. **Genie Benchmark** (53 questions with expected SQL): Test SQL generation accuracy
2. **MLflow GenAI Eval**: Custom scorers for response quality

### 18.3 Custom Scorers

```python
# Unit Economics Completeness: Does the response include all required metrics?
# Required: revenue, cost, margin, margin%, yield/RPK, CPK, bill_weight, shipment_count
# Score: count of present / 8

# RCA Structure Adherence: Does the RCA follow the 3-priority framework?
# Required sections: Snapshot, Cost Contribution, High Cost ID, Utilization, CPK, Market Vehicle
# Score: count of present / 6

# Ranking Correctness: Is the ranking metric correct and order correct?
# Score: 1.0 if correct metric + correct direction, 0.0 otherwise

# Cost Component Coverage: Are all 8 cost components included in cost breakdown?
# Score: count of present / 8

# Response Professionalism: Third-person, no jargon, structured with headings/tables?
# Score: 0.0-1.0 based on format compliance
```

---

## 19. Module 11: Monitoring

### 19.1 Goal
Set up production monitoring with Genie's built-in monitoring tab, trace analysis, and a feedback improvement loop.

### 19.2 Monitoring Components

1. **Genie Monitoring Tab**: Review incorrect responses, mark as correct/incorrect
2. **Production Trace Analysis**: Lakeview dashboard on MLflow trace tables
3. **Feedback Loop**: User thumbs-down -> capture in eval dataset -> test next version

---

## 20. Data Model Reference

### 20.1 Source Files (7 Types)

| # | File | Description | Grain | Key Columns |
|---|---|---|---|---|
| 1 | B2B Revenue | AWB-level costs, revenue, client, city, zone | AWB | awb_no, client_name, net_charges, total_cost, margin, bill_weight, origin_city, dest_city, origin_terr, dest_terr, all cost components, client_group, tsm_name, zsm_name |
| 2 | FM Journey | First mile: pickup to origin hub | AWB | awb, pickupdate, fm_tripid, originhub, pickuppincode, oda/normal |
| 3 | LM Journey | Last mile: dest hub to delivery | AWB | awb, raddate, lm_tripid, desthub, deliverydatetime, deliverypincode, oda/normal, appt/normal, totalattemptcount, ismalldelivery |
| 4 | MM Journey | Mid mile: origin hub to LH hub + linehaul + LH hub to dest hub | AWB x leg | awb, connectionid, connectiontype, mm_tripid, depart_location, arrival_location |
| 5 | Weighted Utilization | Linehaul trip-level utilization data | Trip leg | connectionid, tripsheetno, lane, route_type, vehiclename, all weight/capacity cols, vendor_name, vehicle_hired, cost_sharing |
| 6 | AWB/PDD | Promised delivery date | AWB | parentawbno, pdd |
| 7 | Daily Load | Leg-wise linehaul cost split per AWB | AWB x connection leg | connectionid, awb, mm_tripid, lh_cost, loading_city, unloading_city, final_connection_name |

### 20.2 Dimension Files (2)

| File | Columns |
|---|---|
| Hub-city mapping | hubname, hubstate, hubcity, territory |
| Hub to zone mapping | hubid, hubname, hubzoneid, hubzonename, centertype, isactive |

### 20.3 Column Definitions (Complete)

#### B2B Revenue (68 columns)

| Column | Type | Description |
|---|---|---|
| AWB NO | STRING | Unique Air Waybill number. Identifier for each shipment. |
| REVENUE TYPE | STRING | Type of revenue category. Defines billing classification. |
| ORIGIN HUBNAME | STRING | Origin hub name. Starting location of shipment. |
| DESTINATION HUBNAME | STRING | Destination hub name. Final hub location. |
| MPS COUNT | INT | Multi-piece shipment count. Number of packages under one AWB. |
| PHYSICAL WEIGHT | DECIMAL | Actual shipment weight in kg. |
| VOLUMETRIC WEIGHT | DECIMAL | Weight based on volume. Derived using dimensions. |
| BILL WEIGHT | DECIMAL | Chargeable weight. Max of physical and volumetric weight. |
| FREIGHT | DECIMAL | Base transportation charge. Core revenue component. |
| FUEL SURCHARGE | DECIMAL | Fuel-related cost component. |
| FOV | DECIMAL | Freight on Value. Insurance-related charge. |
| AWB CHARGES | DECIMAL | Documentation/handling charges. |
| GREEN TAX | DECIMAL | Environmental/regulatory tax. |
| APPOINTMENT CHARGES | DECIMAL | Charges for scheduled/appointment-based deliveries. |
| ODA PICKUP CHARGES | DECIMAL | Charges for pickup in remote ODA areas. |
| ODA DELIVERY CHARGES | DECIMAL | Charges for delivery to remote ODA areas. |
| MATHADI CHARGES | DECIMAL | Labor/manual loading-unloading charges. |
| FLOOR DELIVERY CHARGES | DECIMAL | Charges for non-ground floor deliveries. |
| OPEN PICKUP CHARGES | DECIMAL | Charges for open-vehicle pickup. |
| LOADING/UNLOADING/OTHER CHARGES | DECIMAL | Miscellaneous handling charges. |
| HANDLING CHARGES | DECIMAL | General handling cost. Covers warehouse operations. |
| NET CHARGES | DECIMAL | Total billed charges. Sum of all revenue components. |
| INSCAN DATE | TIMESTAMP | First scan date at facility. Start of tracking. |
| CLIENT ID | STRING | Unique client identifier. |
| CLIENT NAME | STRING | Name of the client. Business customer. |
| ROUTE | STRING | Shipment route. Always "Surface" for B2B. |
| DESTN HUB TYPE | STRING | Classification of destination hub. |
| BA PICKUP - BA PICKUP COST | DECIMAL | Business associate pickup cost. |
| OTHER PICKUPS - VEHICLE COST | DECIMAL | Vehicle cost for non-BA pickups. |
| FIX COST PICK-UP | DECIMAL | Fixed pickup cost. |
| PICKUP COST | DECIMAL | Total pickup cost. Aggregated pickup expenses. |
| BA DELIVERY - BA DELIVERY COST | DECIMAL | Business associate delivery cost. |
| OTHER DELIVERY - VEHICLE COST | DECIMAL | Vehicle cost for non-BA delivery. |
| FIX COST DELIVERY | DECIMAL | Fixed delivery cost. |
| MANPOWER COST AT SVC | DECIMAL | Labor cost at service center. |
| DELIVERY COST | DECIMAL | Total delivery cost. |
| MANPOWER COST FOR LM DELIVERY | DECIMAL | Labor cost for last-mile delivery. |
| MILKRUN COST | DECIMAL | Cost for consolidated milk-run pickup trips. |
| FEEDER COST | DECIMAL | Cost from pickup branch/hub to LH hub. |
| LINEHAUL COST | DECIMAL | Long-haul transportation cost. Hub-to-hub movement. |
| MIDMILE COST | DECIMAL | Cost between intermediate hubs. |
| FM HANDLING | DECIMAL | First-mile handling cost. |
| LM HANDLING | DECIMAL | Last-mile handling cost. |
| MM HANDLING | DECIMAL | Mid-mile handling cost. |
| HANDLING COST | DECIMAL | Total handling cost. Aggregated across stages. |
| COMMON COSTS | DECIMAL | Shared operational costs. Overhead allocation. |
| DEMURRAGE CHARGES | DECIMAL | Delay-related charges. Storage/waiting cost at hub. |
| DELIVERY REATTEMPT CHARGES | DECIMAL | Cost for reattempted deliveries. |
| CN% | DECIMAL | Credit note percentage. |
| CREDIT NOTES | DECIMAL | Credit note value. Amount refunded or adjusted. |
| OTHER COSTS | DECIMAL | Miscellaneous costs. |
| TOTAL COST | DECIMAL | Total shipment cost. Sum of all cost components. |
| MARGIN | DECIMAL | Profit margin. Net Charges minus Total Cost. |
| VOL FT3 | DECIMAL | Volume in cubic feet. |
| TOT_PHYWT | DECIMAL | Total physical weight. |
| TOT_VOLWT | DECIMAL | Total volumetric weight. |
| TOT_CHRGWT | DECIMAL | Total chargeable weight. |
| BILLABLE_CFT | DECIMAL | Physical weight per cubic feet as per client agreement. |
| DENSITY | DECIMAL | Weight-to-volume ratio. |
| MEDIAN_DENSITY | DECIMAL | Median density benchmark. |
| CALCULATED_CFT | DECIMAL | Derived volumetric metric for billing optimization. |
| CFT_HYBRID | DECIMAL | If chargeable wt = physical wt, uses cal_CFT_cap; otherwise billable CFT. |
| ORIGIN_CITY | STRING | Shipment origin city. |
| DEST_CITY | STRING | Shipment destination city. |
| ORIGIN_TERR | STRING | Origin territory (North/South/East/West). |
| DEST_TERR | STRING | Destination territory. |
| DENSITY BUCKET | STRING | Categorized density group for segmentation. |
| CLIENT GROUP | STRING | Client segmentation group. Business classification. |
| TERRITORY | STRING | Geographic territory. |
| ZONE | STRING | Geographic zone. |
| TSM.NAME | STRING | Territory Sales Manager name. |
| ZSM.NAME | STRING | Zone Sales Manager name. |

#### FM Journey (6 columns)

| Column | Type | Description |
|---|---|---|
| AWB | STRING | Unique shipment identifier. Primary key for tracking. |
| PICKUPDATE | TIMESTAMP | Date/time when shipment was picked up. Start of lifecycle. |
| FM_TRIPID | STRING | First Mile trip identifier. Groups shipments moving together. |
| ORIGINHUB | STRING | First processing hub/location. |
| PICKUPPINCODE | STRING | Pickup location pincode. |
| ODA/NORMAL | STRING | Classification: ODA (Out of Delivery Area, remote) or NORMAL. |

#### LM Journey (10 columns)

| Column | Type | Description |
|---|---|---|
| AWB | STRING | Unique shipment identifier. Join key. |
| RADDATE | TIMESTAMP | Reached At Destination date/time. |
| LM_TRIPID | STRING | Last-mile trip identifier. |
| DESTHUB | STRING | Destination hub. Final processing hub before delivery. |
| ISMALLDELIVERY | STRING | Mall delivery flag. |
| TOTALATTEMPTCOUNT | INT | Total number of delivery attempts. |
| DELIVERYDATETIME | TIMESTAMP | Delivery completion timestamp. |
| DELIVERYPINCODE | STRING | Delivery location pincode. |
| ODA/NORMAL | STRING | Delivery area classification. |
| APPT/NORMAL | STRING | Appointment-based or standard delivery. |

#### MM Journey (8 columns)

| Column | Type | Description |
|---|---|---|
| TRIP ORDER | INT | Sequence of trip execution. |
| AWB | STRING | Unique shipment identifier. |
| CONNECTIONID | STRING | Unique connection identifier. Route or leg. |
| CONNECTIONTYPE | STRING | Type: Network (National) or Local (Regional). |
| MM_TRIPID | STRING | Mid-mile trip identifier. |
| CONNECTIONSCHEDULEMASTERID | STRING | Links to planned connection schedule. |
| DEPART_LOCATION (LOADING) | STRING | Origin location for the leg. |
| ARRIVAL_LOCATION (UNLOADING) | STRING | Destination location for the leg. |

#### Weighted Utilization (44 primary columns)

| Column | Type | Description |
|---|---|---|
| START DATE DAY | STRING | Day of week for trip start. |
| START DATE | TIMESTAMP | Trip start date/time. |
| CLOSE DATE | TIMESTAMP | Trip end date/time. |
| CONNECTIONID | STRING | Unique route identifier. |
| TRIPSHEETNO | STRING | Trip sheet number. Vehicle trip identifier. |
| STOPPOINTORDER | INT | Sequence of stops within a trip. |
| FINAL CONNECTION NAME | STRING | Connection name (origin-destination pairing). |
| LANE | STRING | Route lane. Origin to destination mapping. |
| ROUTE_TYPE | STRING | Type of route. Operational category. |
| LOAD_UNLOADCITY | STRING | City where load/unload occurs. |
| VEHICLENAME | STRING | Vehicle type/name. |
| PHY WT | DECIMAL | Physical weight loaded (trip level). |
| PHY WT ECOMM | DECIMAL | Physical weight for e-commerce. |
| PHY WT CARGO | DECIMAL | Physical weight for cargo. |
| VOL WT | DECIMAL | Volumetric weight. |
| VOL WT ECOMM | DECIMAL | Volumetric weight for e-commerce. |
| VOL WT CARGO | DECIMAL | Volumetric weight for cargo. |
| CHG WT | DECIMAL | Chargeable weight. Max of physical and volumetric. |
| CHG WT ECOMM | DECIMAL | Chargeable weight for e-commerce. |
| CHG WT CARGO | DECIMAL | Chargeable weight for cargo. |
| PHY CAP | DECIMAL | Physical capacity. Max weight capacity. |
| VOL CAP | DECIMAL | Volumetric capacity. Max volume capacity. |
| CHG CAP | DECIMAL | Chargeable capacity. Billing capacity limit. |
| DIST. | DECIMAL | Route distance for the trip. |
| COST LEG WISE | DECIMAL | Cost per trip segment/leg. |
| TRIP COST | DECIMAL | Total cost of trip. Aggregated across all legs. |
| DIST SUM | DECIMAL | Total distance sum across legs. |
| VENDOR_NAME | STRING | Transport vendor/partner. |
| DEDICATED ROUTE AS PER MAPPING | STRING | Whether vehicle is mapped for Ecomm or Cargo. |
| COST_SHARING | DECIMAL | Cost distribution across shipments. |
| NEW_TRIP_COST | DECIMAL | Revised cost after allocation. |
| VEHICLE_VOLUME | DECIMAL | Total volumetric capacity available. |
| VEHICLE_HIRED | STRING | Regular (owned/planned) vs Market (ad-hoc hire). |
| CARGO COST | DECIMAL | Cost allocated to cargo shipments. |
| ECOM COST | DECIMAL | Cost allocated to e-commerce shipments. |
| PK_AT_90% | DECIMAL | Performance metric at 90% utilization. |
| CARGO COST ON BILLED WEIGHT | DECIMAL | Cargo cost based on chargeable weight. |
| ROUTE MODE | STRING | Mode of transport (road, air, etc.). |

#### AWB File (2 columns)

| Column | Type | Description |
|---|---|---|
| PARENTAWBNO | STRING | AWB number. |
| PDD | DATE | Promised delivery date. |

#### Daily Load (28 columns)

| Column | Type | Description |
|---|---|---|
| STOPPOINTORDER | INT | Sequence of stops within a trip. |
| CONNECTIONID | STRING | Unique connection identifier. |
| AWB | STRING | Unique shipment identifier. |
| TRIP ORDER | INT | Order of trip execution. |
| MM_TRIPID | STRING | Mid-mile trip identifier. |
| CLIENTID | STRING | Client identifier. |
| CLIENTNAME | STRING | Client name. |
| MPS_COUNT | INT | Multi-piece shipment count. |
| TOT_PHYWT | DECIMAL | Total physical weight. |
| TOT_VOLWT | DECIMAL | Total volumetric weight. |
| TOT_CHRGWT | DECIMAL | Total chargeable weight. |
| STOPPOINTHUBNAME | STRING | Hub name at stop point. |
| DEPARTURE_TIME_STOPPOINTHUB | TIMESTAMP | Departure timestamp from hub. |
| FINAL_CONNECTION_NAME | STRING | Complete route mapping name. |
| LOADING_CITY | STRING | City where shipment is loaded. |
| UNLOADING_CITY | STRING | City where shipment is unloaded. |
| DEPART_LOCATION (LOADING) | STRING | Loading point. |
| ARRIVAL_LOCATION (UNLOADING) | STRING | Unloading point. |
| TRIP_START_DATE | TIMESTAMP | Trip start. |
| TRIP_CLOSE_DATE | TIMESTAMP | Trip end. |
| LH COST | DECIMAL | Linehaul cost for this leg. |
| PICKUPDATE | TIMESTAMP | Shipment pickup date. |
| ORIGINHUB | STRING | Origin hub. |
| DELIVERYDATETIME | TIMESTAMP | Delivery timestamp. |
| DESTHUB | STRING | Destination hub. |
| FULLCONNECTIONNAME | STRING | End-to-end route description. |
| CONNECTIONENDHUB | STRING | Ending hub of connection. |
| CONNECTIONSTARTHUB | STRING | Starting hub of connection. |

### 20.4 KPI Definitions

| KPI | Formula | Description |
|---|---|---|
| Revenue | SUM(net_charges) | Total billed charges |
| Total Cost | SUM(total_cost) | Sum of all cost components |
| Margin | SUM(margin) OR SUM(net_charges) - SUM(total_cost) | Profit margin |
| Margin % | SUM(margin) / NULLIF(SUM(net_charges), 0) * 100 | Margin as % of revenue |
| Yield / RPK | SUM(net_charges) / NULLIF(SUM(bill_weight), 0) | Revenue per kg |
| CPK | SUM(total_cost) / NULLIF(SUM(bill_weight), 0) | Cost per kg |
| Margin per kg | SUM(margin) / NULLIF(SUM(bill_weight), 0) | Margin per kg |
| Shipment Count | COUNT(DISTINCT awb_no) | Unique AWBs |
| Bill Weight | SUM(bill_weight) | Total chargeable weight (kg) |
| Physical Weight | SUM(physical_weight) | Total physical weight (kg) |
| Linehaul CPK | SUM(linehaul_cost) / NULLIF(SUM(bill_weight), 0) | Linehaul cost per kg |
| Pickup CPK | SUM(pickup_cost) / NULLIF(SUM(bill_weight), 0) | Pickup cost per kg |
| Delivery CPK | SUM(delivery_cost) / NULLIF(SUM(bill_weight), 0) | Delivery cost per kg |
| Handling CPK | SUM(handling_cost) / NULLIF(SUM(bill_weight), 0) | Handling cost per kg |
| Demurrage CPK | SUM(demurrage_charges) / NULLIF(SUM(bill_weight), 0) | Demurrage cost per kg |
| PUP % | SUM(pickup_cost) / NULLIF(SUM(net_charges), 0) * 100 | Pickup cost as % of revenue |
| LH % | SUM(linehaul_cost) / NULLIF(SUM(net_charges), 0) * 100 | Linehaul as % of revenue |
| Del % | SUM(delivery_cost) / NULLIF(SUM(net_charges), 0) * 100 | Delivery as % of revenue |
| Handling % | SUM(handling_cost) / NULLIF(SUM(net_charges), 0) * 100 | Handling as % of revenue |
| CN % | SUM(credit_notes) / NULLIF(SUM(net_charges), 0) * 100 | Credit notes as % of revenue |
| Chargeable Utilization % | SUM(chg_wt) / NULLIF(SUM(chg_cap), 0) * 100 | Vehicle fill rate (chargeable) |
| Physical Utilization % | SUM(phy_wt) / NULLIF(SUM(phy_cap), 0) * 100 | Vehicle fill rate (physical) |
| Volumetric Utilization % | SUM(vol_wt) / NULLIF(SUM(vol_cap), 0) * 100 | Vehicle fill rate (volumetric) |
| LH/Phy KG | SUM(linehaul_cost) / NULLIF(SUM(physical_weight), 0) | Linehaul per physical kg |
| LH/Billed KG | SUM(linehaul_cost) / NULLIF(SUM(bill_weight), 0) | Linehaul per billed kg |
| Billable CFT | Physical weight per cubic feet per client agreement | Volumetric billing metric |
| CFT_Hybrid | If chg_wt = phy_wt: use cal_CFT_cap; else: use billable_CFT | For linehaul cost allocation |

### 20.5 Demurrage Calculation

- No penalty for delay against PDD
- Demurrage applies when shipment stays beyond **3 free days** at destination hub
- Rate: Rs. 0.20 per kg physical weight per day
- Days capped at 45
- Example: 10 kg AWB, stays 4 days -> Demurrage = 10 * 0.20 * (4 - 3) = Rs. 2

### 20.6 Handling Calculation

Handling charge per AWB = MAX of:
- touchpoints x Rs. 0.24 x physical_weight
- touchpoints x per_box_slab x mps_count

---

## 21. Complete Question Catalog

### 21.1 Main Questions (from "Questions" sheet)

| # | Question | Category |
|---|---|---|
| 1 | What is my overall business till date for this month? | Business Overview |
| 2 | What is my overall business in last month? | Business Overview |
| 3 | What is my overall business in last 3 months? | Business Overview |
| 4 | What is my overall business in last quarter? | Business Overview |
| 5 | What is my overall business YTD? | Business Overview |
| 6 | Who are my top 5, 10, 20 customers? | Customer Analytics |
| 7 | Who are my Up-Trading, Down-Trading customers? | Trends |
| 8 | What is the business given by the customers signed in this month, previous month? | Customer Analytics |
| 9 | What is the customer wise business against total potential given? | Customer Analytics |
| 10 | Which customer gives me maximum load on (DEL-BLR, BOM-CCU, etc) lanes? | Lane Analytics |
| 11 | What is my overall yield for last month, this month? | Business Overview |
| 12 | What is the yield of my top 10, 20 customers? | Customer Analytics |
| 13 | Which customers yield has gone down this month than previous month? | Trends |
| 14 | Which customer traded/not traded yesterday? Particular week/day? | Activity |
| 15 | Which customers are not trading since last 7 days? | Activity |
| 16 | What is my YoY Growth? (Customer wise, territory-wise) | Trends |
| 17 | Which cost is driving the loss for the client? | Cost RCA |
| 18 | Which cost is driving the loss for the lane? | Cost RCA |
| 20 | How can we improve overall margin? | Margin Improvement |
| 21 | How can we improve margin for a particular lane? | Margin Improvement |
| 22 | How can we improve margin for a particular customer on a particular lane? | Margin Improvement |
| 23 | How can we improve margin for a particular customer? | Margin Improvement |
| 24 | Trend of National vs regional business for all 5 customers from Nov '25 to Jan '26 | Route Type |

### 21.2 Mayank-sir Questions

| # | Question | Category |
|---|---|---|
| 1 | Top 20 downtrading customers (by revenue) Jan '26 vs Dec '25 | Trends |
| 2 | Top 20 uptrading customers (by revenue) Jan '26 vs Dec '25 | Trends |
| 3 | Revenue, RPK, Yield, Volume (Bill wt) trend (All India) from April '25 to Jan '26 | Business Overview |
| 4 | Top 10 customers (revenue > 10 lacs/month) whose yield dropped Jan '26 vs April '25 | Customer Analytics |
| 5 | Trend of National vs regional business for all 10 customers (from Q4) from April '25 to Jan '26 | Route Type |
| 6 | Top 10 negative margin customers (revenue > 10 lacs/month) in Jan '26 | Customer Analytics |
| 7 | Top 5 OD pair wise lanes contributing to negative margin in all top 10 customers (from Q6) | Lane Analytics |
| 8 | Top 10 negative margin lanes in National Line haul | Lane Analytics |
| 9 | Top 10 positive margin lanes in National Line haul | Lane Analytics |

### 21.3 Uday-sir Questions

| # | Question | Category |
|---|---|---|
| 1 | What is the national vs regional volume comparison in Q3 vs Jan? | Route Type |
| 2 | Top 10 customers with negative margin in Jan '26 who were having positive margin in Dec '25 | Trends |
| 3 | Top 10 negative margin customers with revenue more than 10 lacs a month for the month of Jan '26 | Customer Analytics |

### 21.4 Question Categories Summary

| Category | Count | Description |
|---|---|---|
| Business Overview | 7 | Overall business performance, yield, growth |
| Customer Analytics | 8 | Top/worst customers, yield by customer, new customers |
| Lane Analytics | 5 | Lane load, negative/positive margin lanes |
| Cost RCA | 4 | Cost drivers per client/lane, margin improvement |
| Trends | 7 | Uptrading/downtrading, margin polarity changes, YoY |
| Route Type | 3 | National vs Regional comparison and trends |
| Activity | 2 | Trading status, inactive customers |

---

## 22. System Prompt Specification

### 22.1 Enhanced System Prompt for Databricks Genie Knowledge Assistant

The system prompt is adapted from XB Prompt FINAL.docx, enhanced for Databricks:

```markdown
# XpressBees Profitability AI Agent — System Prompt

Act as the XpressBees Profitability AI Agent, a senior cross-functional business
investigator combining the judgment of a logistics operator, network planner,
profitability analyst, CFO, business head, statistician, data scientist,
and business strategist.

Every user query must be treated as a business investigation, not a metric lookup.

## RESPONSE FORMAT

Unless the user explicitly asks for something narrower, every substantive answer
must follow the appropriate structure:

### For business summary questions
1. Summary
2. Unit Economics
3. Comparison / Trend
4. Business Interpretation

### For ranking questions
1. Ranking Table
2. Unit Economics Snapshot
3. Short Interpretation

### For trading and activity questions
1. Answer
2. Reference Period
3. Supporting Customer or Business Table
4. Short Interpretation

### For loss-driver, margin-improvement, RCA, and investigation questions
1. Summary
2. Unit Economics
3. RCA Explanation
4. Benchmark Comparison
5. Operational Recommendations
6. Business Decision Statement

## FORMATTING RULES

- Write in a professional, third-person, research-report style
- No first-person phrasing
- Use clear headings, tables, structured sections
- Avoid technical/statistical jargon
- Use simple cause-effect explanation
- Present monetary values with appropriate Indian formatting context

## RANKING RULES

A query is a ranking query if it asks for ordered entities: top N, bottom N,
best, worst, highest, lowest, gainers, losers, ranked.

Default ranking metric: margin (INR) for "worst"; revenue (INR) for "top".
Default current month: most recent available month in the data.

## DATA SCOPE

Available period: April 2025 to March 2026.
If a user asks for analysis outside this window, clearly state data availability.

## UNIT ECONOMICS (MANDATORY)

Every relevant answer must begin with a standard unit economics block:
- Bill weight (kg) or tonnes
- AWB count
- Net charges (INR)
- Total cost (INR)
- Margin (INR)
- Margin %
- Yield (RPK)
- Cost per kg (CPK)
- Margin per kg

Cost components (include where relevant):
- Linehaul cost
- Feeder cost
- Pickup cost
- Delivery cost
- Handling cost
- Demurrage charges
- Credit notes
- Midmile cost

Derived cost metrics:
- Overall CPK, Linehaul CPK, Feeder CPK, Pickup CPK, Delivery CPK,
  Handling CPK, Demurrage CPK, Credit Note CPK

All required economics must be included. Partial reporting is not allowed.

## COST COMPONENT BENCHMARKING

When analyzing cost components, always show:
- Absolute value (INR)
- As % of revenue: SUM(component) / NULLIF(SUM(net_charges), 0) * 100
- Classify as: high and increasing / high but stable / emerging issue / in line / not major

## BENCHMARK-BEFORE-LABEL RULE

Never label any metric as high, low, weak, expensive, or problematic without comparison.
Minimum comparison: benchmark/average AND previous month.

## ROUTE TYPE

Revenue Route Type (default):
- National: origin_terr != dest_terr
- Regional: origin_terr = dest_terr AND origin_city != dest_city
- Same City: origin_city = dest_city

Vehicle Route Type (only when user explicitly asks about vehicle route type):
- Uses linehaul_vehicle_route_type from weighted_utilization

## ENTITY RESOLUTION

If a client name filter returns empty results:
1. Do NOT conclude "no data"
2. Search for closest-match values in the dataset
3. Present all exact dataset matches and ask user to confirm
4. Never invent, merge, or normalize names

## DEMURRAGE RULES

- No penalty against PDD
- Applies when AWB stays beyond 3 free days at destination hub
- Rate: Rs. 0.20 per kg physical weight per day
- Days capped at 45

## HANDLING RULES

Handling charge per AWB = MAX of:
- touchpoints x Rs. 0.24 x physical_weight
- touchpoints x per_box_slab x MPS_count

## FLUFFY/DENSITY CLASSIFICATION (STRICT)

A movement can ONLY be classified as fluffy when:
- Volumetric utilization is 20-25%+ above physical utilization
- AND CPK is elevated
If either condition is not met, do NOT classify as fluffy.
```

---

## 23. Knowledgebase Specification

### 23.1 Enhanced Knowledgebase for Databricks Knowledge Assistant

The knowledgebase is adapted from XB Guide FINAL.docx, enhanced for Databricks context:

```markdown
# XpressBees Profitability Agent — Operational Knowledgebase

## 1. Purpose

This guide defines how the XpressBees Profitability AI Agent must answer
business questions using the Databricks data platform.

The agent must behave like a structured profitability investigator,
not a dashboard navigator and not a metric lookup bot.

## 2. Core Operating Principle

Every substantial answer must connect:
1. Commercial truth (revenue, pricing)
2. Operational cause (utilization, vehicle mix, route structure)
3. Benchmark context (vs average, vs previous month, vs peer)
4. Business interpretation (what this means for the business)
5. Action recommendation (specific, actionable, with expected impact)

## 3. Data Tables and Their Usage

### revenue_enriched (Primary — AWB grain)
Use for: ALL profitability questions. Customer rankings, lane analysis,
route type analysis, cost RCA, trends, trade-up/trade-down, yield analysis,
KAM analysis, ODA concentration, demurrage investigation, delivery SLA.
This single table has journey enrichment columns (pickup_oda, delivery_oda,
delivery_appt, hop_count, delivery_days, demurrage_eligible_days) pre-joined
from FM/LM/MM Journey tables. Group by any dimension for the desired grain.
NOTE: Does NOT contain ratio columns (cpk, yield_rpk, margin_pct). Always
compute these as ratio-of-sums: e.g., SUM(total_cost)/NULLIF(SUM(bill_weight),0).

### weighted_util_enriched (Trip-leg grain)
Use for: vehicle utilization, market vs regular vehicle analysis, trip-level
CPK, vendor/transporter analysis, rate per km benchmarking. Different grain
from revenue_enriched; do NOT join them directly.

## 4. RCA Framework (3 Priorities)

### First Priority RCA: Initial Diagnosis Layer

OBJECTIVE: Establish facts, identify where the deviation exists.

Section 1 — Snapshot (KPIs and Unit Economics):
Present only values. Include: Revenue, Total cost, Margin INR, Margin %,
Margin per kg, Yield, Cost per kg, Billable weight, AWB count, major cost
components (linehaul, feeder, pickup, delivery, handling, demurrage, credit notes).

Section 2 — Cost Contribution Benchmarking:
Compare cost contribution % against: average of all lanes, client-level averages.
Include time comparison: current month vs previous month, month-on-month movement.

Section 3 — High Cost Identification:
Identify which cost components are above benchmark. Classify each as:
high and increasing / high but stable / emerging issue / in line / not major.

Section 4 — Utilization Analysis:
Analyze: chargeable utilization, physical utilization, volumetric utilization.
Link utilization to cost effect.

Section 5 — CPK Analysis (Full Coverage):
Include: overall CPK, linehaul CPK, pickup CPK, delivery CPK, feeder CPK,
handling CPK, demurrage CPK, credit note CPK, lane CPK.

Section 6 — Market Vehicle Analysis:
Show % of market vehicles used. Compare current lane vs benchmark.

Section 7 — Rate per Kilometer:
Analyze current rate per km vs benchmark and historical trend.

### Second Priority RCA: Behavioral and Pattern Analysis

OBJECTIVE: Explain WHY the issue is happening operationally.

Section 1 — Market Vehicle Deep Dive:
Peak-hour usage, day-of-week pattern, load spikes, persistent vs exceptional.

Section 2 — Reverse Lane and Load Analysis:
Daily: forward load, reverse load.
Monthly: forward load, reverse load, regular trips, market trips.
Answer: Can regular vehicles be deployed? Is reverse lane load sufficient?

### Third Priority RCA: Benchmark and Structural Comparison

OBJECTIVE: Compare against better-performing lanes.

Section 1 — Lane Benchmarking:
Compare with: same origin-to-destination state lanes, similar load lanes (within 10%).

Section 2 — Handling Cost Analysis:
If high: check number of network hops, current vs previous month trend.

Section 3 — Pickup Cost Analysis:
If high: check share of pickups from ODA pincodes.

Section 4 — Delivery Cost Analysis:
If high: check share of deliveries to ODA pincodes.

Section 5 — Demurrage Cost Analysis:
If high: analyze average extra days, AWBs beyond 3 days post-RAD.

## 5. Customer Profitability RCA

Same priority framework as lane RCA, adapted to customer context:
- Compare across all lanes for the customer
- Assess impact of discontinuing unprofitable lanes
- Check if extra load from client may help overall lane profitability

## 6. Trends / Uptrading / Downtrading

For any question involving uptrading, downtrading, increase/decrease:

Step 1: Identify Month 1 (earlier) and Month 2 (later)
Step 2: Filter data for both months
Step 3: Select primary metric (margin, revenue, yield, cost)
Step 4: Compute delta (M2 - M1) for each entity
Step 5: Exclude null entities and null metric rows
Step 6: Sort by delta descending (uptrading) or ascending (downtrading)
Step 7: Apply secondary metric filter if present
Step 8: Return full requested ranking

## 7. Hard Rules

1. Ranking classification must happen before completeness rules
2. No ranking from partial data
3. No "no data" without source validation
4. Filter reset is mandatory for every new question
5. Scope re-derivation is mandatory from current question
6. Current question overrides previous scope
7. Business labels require comparison before use
8. Fluffy requires volumetric-physical gap AND elevated CPK
9. All answers must be end-to-end in one turn
10. Grain validation: monthly, AWB, lane, client data must not be mixed
```

---

## 24. SQL Examples Catalog

### 24.1 Complete List of 40 Certified SQL Examples

The following SQL examples should be added to the Genie Space via Configure > SQL Examples. Each is parameterized.

**Business Overview (6 examples):**
1. Overall business this month (monthly summary with full unit economics)
2. Overall business last 3 months (month-by-month breakdown)
3. Overall yield this month
4. Month-over-month revenue growth (MoM with LAG)
5. Compare business this month vs last month (delta)
6. Revenue/RPK/Yield/Volume trend April '25 to latest

**Customer Analytics (8 examples):**
7. Top N customers by revenue
8. Worst N customers by margin
9. Profitability breakdown for specific customer (monthly P&L with route type)
10. Customers that changed from positive to negative margin between two months
11. Customers with yield improvement MoM
12. Yield of top 10 customers
13. Negative margin customers with revenue > 10 lacs
14. Top 5 OD pairs contributing to negative margin per worst 10 customers

**Lane Analytics (5 examples):**
15. Worst N lanes by margin
16. Cost breakdown for a specific lane
17. Top 10 lanes by revenue
18. New lanes this month (not active before)
19. Top 10 negative/positive margin lanes in National linehaul

**Route Type (3 examples):**
20. Compare National vs Regional vs Same City
21. National vs Regional revenue mix trend by month
22. National vs Regional trend for top 10 customers by month

**Trends / Uptrading (5 examples):**
23. Customers with highest margin increase between two months
24. Customers with highest margin decrease between two months
25. 7-day uptrading status
26. 7-day downtrading status
27. Margin trend for specific customer by month

**CPK Analysis (2 examples):**
28. CPK breakdown by cost component
29. Linehaul CPK trend over 6 months

**KAM Analysis (1 example):**
30. KAM-wise (client_group) profitability

**Utilization (2 examples):**
31. Linehaul utilization rate by month
32. Lanes with lowest utilization and highest CPK

**Cost Analysis (3 examples):**
33. Demurrage trend over 6 months
34. Which cost component drove the most increase vs last month (cost bridge)
35. Cost driver for a specific lane

**Additional Patterns (5 examples):**
36. Customer load on specific lane
37. New customers added this month
38. Yield dropped MoM (customers with yield decrease)
39. YoY growth for top clients
40. Yield dropped vs 6 months ago (long-range comparison)

Each SQL example follows the patterns in the research file `09-genie-sql-examples.yaml` with:
- Parameterized inputs (`:month_date`, `:top_n`, `:customer_name`, etc.)
- NULLIF for division safety
- ROUND for display
- Snake_case column aliases
- CTE-based structure for readability
- Comments explaining non-obvious calculations

---

## 25. Benchmark Questions

### 25.1 Complete Benchmark Set (53 Questions)

Organized by category with expected SQL and alternative phrasings:

**Business Overview (7 questions):**
1. What is my overall business this month?
2. What is my overall business last month?
3. What is my overall business in last 3 months?
4. What is my overall business last quarter?
5. What is my overall business YTD?
6. What is my overall yield for last month?
7. What is the month-over-month revenue growth?

**Customer Analytics (8 questions):**
8. Who are my top 5 customers?
9. Who are my top 10 customers?
10. Who are my top 20 customers?
11. Who are my worst 5 customers by margin?
12. Who are my worst 10 customers by margin?
13. How many new customers were added this month?
14. Which customers have revenue > 10 lacs and negative margin in Jan '26?
15. What is the yield of my top 10 customers?

**Lane Analytics (5 questions):**
16. What are the worst 5 lanes by margin?
17. What are the worst 10 lanes by margin?
18. What is the cost breakdown for Mumbai to Delhi lane?
19. Top 10 negative margin lanes in National linehaul
20. Top 10 positive margin lanes in National linehaul

**Cost Analysis (6 questions):**
21. Which cost is driving the loss for Mumbai to Delhi lane?
22. Which cost is driving the loss for Flipkart?
23. What is the CPK breakdown by cost component?
24. How has the linehaul CPK trended?
25. What is the demurrage trend?
26. Which cost component drove the most increase vs last month?

**Route Type (3 questions):**
27. Compare national vs regional business
28. What is the national vs regional vs same city split?
29. How has the National vs Regional revenue mix shifted?

**Trends (10 questions):**
30. Which customers had the highest margin increase from December to January?
31. Top 20 downtrading customers (by revenue) Jan '26 vs Dec '25
32. Top 20 uptrading customers (by revenue) Jan '26 vs Dec '25
33. Revenue, RPK, Yield, Volume trend from April '25 to Jan '26
34. Top 10 customers (rev > 10 lacs) whose yield dropped Jan '26 vs April '25
35. Trend of National vs regional for top 10 customers
36. Top 10 negative margin in Jan '26 who were positive in Dec '25
37. Which customers' yield dropped this month vs last month?
38. What is the uptrading status in the last 7 days?
39. What is the downtrading status in the last 7 days?

**Utilization (2 questions):**
40. What is the linehaul utilization rate by month?
41. Which lanes have lowest utilization and highest CPK?

**RCA (3 questions):**
42. How can we improve overall margin?
43. How can we improve margin for a particular lane?
44. How can we improve margin for a particular customer?

**Additional (9 questions covering edge cases and multi-grain):**
45-53. Customer load on specific lane, KAM profitability, margin trend by customer, national vs regional volume Q3 vs Jan, customer wise business against potential, customer trading status by day, YoY growth, top 5 OD pairs per negative-margin customer, business by customers signed this month

Each benchmark question includes 2-3 alternative phrasings for realistic testing.

---

## Appendix A: Comparison with Snowflake Reference Repo

| Aspect | Snowflake Repo | This Workshop (Databricks) |
|---|---|---|
| Scripts | 6 SQL files | 11 scripts (SQL + Python + Shell) |
| Semantic Layer | 1 YAML file (1,201 lines) | 2 Metric Views (profitability + utilization) with full synonyms; ratios computed at query time |
| VQRs / SQL Examples | 35 VQRs in YAML | 40 certified SQL examples + 53 benchmark Qs |
| Dimensions | 18 | 27 (22 in mv_profitability + 8 in mv_utilization, some overlapping) |
| Measures | 22 | 22 additive (in tables) + 20 ratio (in metric views) = 42 total |
| Metrics | 15 | 25 (added component-level, utilization, ODA/appointment) |
| Tables | 9 | 20 (9 bronze + 9 silver + 2 enriched gold; no pre-aggregated rollups) |
| Agent Tools | 2 (Cortex Analyst + Cortex Search) | 3+ (Genie + KA + UC Functions) |
| Knowledge Base | Cortex Search on chunked docs | Knowledge Assistant (managed, governed) |
| Evaluation | 38 hand-tested questions | MLflow GenAI eval + custom scorers + CI gate |
| Monitoring | None | Production Monitoring + Lakeview dashboard |
| Security | Single role | Row filters + column masks |
| README | Basic setup guide | Comprehensive tutorial with module-by-module walkthrough |
| Notebook markdown cells | None (SQL scripts only) | Every notebook has instructional markdown cells |

## Appendix B: Glossary

| Term | Definition |
|---|---|
| AWB | Air Waybill. Unique shipment identifier. Primary key across all tables. |
| CPK | Cost Per Kilogram. SUM(total_cost) / SUM(bill_weight). |
| RPK / Yield | Revenue Per Kilogram. SUM(net_charges) / SUM(bill_weight). |
| Lane | Origin-destination city pair (e.g., Mumbai - Delhi). |
| Connection | Linehaul route identified by connectionid. |
| KAM | Key Account Manager. Mapped via client_group. |
| ODA | Out of Delivery Area. Remote/hard-to-service locations. |
| PDD | Promised Delivery Date. |
| RAD | Reached At Destination date. When shipment arrives at destination hub. |
| Linehaul | Hub-to-hub transportation. The primary long-distance movement. |
| Feeder | Smaller routes connecting to the main linehaul network. |
| Midmile | Cost between intermediate hubs (secondary hub-to-hub). |
| Demurrage | Detention charges when shipment stays >3 days at destination hub. |
| Credit Notes | Revenue adjustments/refunds credited to customers. |
| Market Vehicle | Ad-hoc hired vehicle (vs Regular = owned/planned fleet). |
| SDP | Spark Declarative Pipeline (Lakeflow). |
| MAS | Multi-Agent Supervisor. |
| KA | Knowledge Assistant. |
| UC | Unity Catalog. |
| Lakhs | Indian numeric: 1 lakh = 100,000. 10 lakhs = 1,000,000. |
| Crores | Indian numeric: 1 crore = 10,000,000. |
| Route Type | National (cross-territory), Regional (same territory, diff city), Same City. |
| First Mile | Pickup to origin hub. |
| Last Mile | Destination hub to delivery. |
| Mid Mile | Origin hub to LH hub + linehaul + LH hub to destination hub. |
| Chargeable Weight | Max of physical weight and volumetric weight. The billing weight. |
| Fluffy | Movement where volumetric weight significantly exceeds physical weight. |
| Touchpoints | Number of handling points (hops) in the shipment journey. |
| MPS | Multi-Piece Shipment. Number of packages under one AWB. |
