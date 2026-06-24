# Git Version Control Setup — XpressBees Databricks Pipeline
**Date**: 2026-06-24  
**Author**: anmol.agnihotri@xpressbees.com  
**Repository**: https://github.com/Xpressbees-web/databricks  
**Workspace**: https://dbc-7ce5cace-b70b.cloud.databricks.com

---

## Objective

Set up Git version control for the XpressBees profitability pipeline (`New Pipeline 2026-05-13 13:08`) so that all transformation SQL files, pipeline configuration, and documentation are safely versioned on GitHub before applying the May 2026 data update.

---

## Assets Covered

### Pipeline
- **Name**: New Pipeline 2026-05-13 13:08
- **Pipeline ID**: 961527bf-8b75-465a-ad85-4a745fbc360f
- **Catalog / Schema**: xb_workspace_ai_poc / anmol
- **Mode**: Triggered, Serverless, Photon
- **Original source path**: `/Workspace/Users/anmol.agnihotri@xpressbees.com/New Pipeline 2026-05-13 13:08/transformations/**`

### Datasets versioned (12 SQL files)

| Layer | Table | Type |
|---|---|---|
| Bronze | bronze_revenue | Streaming Table |
| Bronze | bronze_awb | Streaming Table |
| Bronze | bronze_daily_load | Streaming Table |
| Bronze | bronze_mm_journey | Streaming Table |
| Bronze | bronze_lm_journey | Streaming Table |
| Bronze | bronze_fm_journey | Streaming Table |
| Bronze | bronze_weighted_utilization | Streaming Table |
| Bronze | bronze_hub_city_mapping | Materialized View |
| Bronze | bronze_hub_zone_mapping | Materialized View |
| Gold | gold_awb_journey | Materialized View |
| Gold | gold_customer_profitability | Materialized View |
| Gold | gold_lane_profitability | Materialized View |

---

## Step-by-Step: Everything Done

### STEP 1 — Identified What Needs Version Control

Before setting up Git, the following assets were identified as needing version control:

1. **Pipeline SQL files** (12 files) — bronze + gold transformation logic
2. **Pipeline spec** (`pipeline.yml`) — catalog, schema, photon/serverless settings
3. **Research & documentation**
   - `prd.md` — product requirements
   - `knowledgebase.md` — Genie knowledge base
   - `system-prompt.md` — Genie system prompt
   - `questions.md` — benchmark questions
   - `datasets.md` — dataset documentation
4. **RCA analysis** (`RCA_analysis.md`)

---

### STEP 2 — Connected GitHub Account to Databricks

**Where**: User Settings > Linked Accounts  
**Path**: `https://dbc-7ce5cace-b70b.cloud.databricks.com/settings/user/linked-accounts`

**Issue encountered**: Initial OAuth link attempt returned error:
> `Invalid authorization state. Please try again or contact Databricks support.`

**Resolution**: The error was a browser OAuth cookie/state mismatch. The connection eventually succeeded after retrying.

**Result**: GitHub account linked as:
```
GitHub 2026-06-24 08:13:55 (anmol.agnihotri@xpressbees.com) — GitHub default
```

---

### STEP 3 — Cloned the GitHub Repository into Databricks Workspace

**Command run**:
```bash
databricks repos create https://github.com/Xpressbees-web/databricks gitHub \
  --path /Workspace/Users/anmol.agnihotri@xpressbees.com/databricks
```

**Result**:
```json
{
  "branch": "main",
  "head_commit_id": "d1085a3c01ee241b58699475e2da3d837071fbfa",
  "id": 357229980471375,
  "path": "/Workspace/Users/anmol.agnihotri@xpressbees.com/databricks",
  "provider": "gitHub",
  "url": "https://github.com/Xpressbees-web/databricks"
}
```

The cloned Git folder contained:
- `.git/` — Git metadata (confirms CLI-enabled Git folder)
- `README.md` — initial repo file

> **What cloning means**: Creates a live copy of the GitHub repo inside the Databricks workspace. Files edited in this folder are Git-tracked. Changes can be committed and pushed back to GitHub at any time.

---

### STEP 4 — Organized Files into the Git Folder

All pipeline assets were copied into the Git folder with the following structure:

```
databricks/
├── pipelines/
│   ├── pipeline.yml                          ← pipeline spec
│   └── transformations/
│       ├── bronze/
│       │   ├── bronze_revenue.sql
│       │   ├── bronze_awb.sql
│       │   ├── bronze_daily_load.sql
│       │   ├── bronze_mm_journey.sql
│       │   ├── bronze_lm_journey.sql
│       │   ├── bronze_fm_journey.sql
│       │   ├── bronze_weighted_utilization.sql
│       │   ├── bronze_hub_city_mapping.sql
│       │   └── bronze_hub_zone_mapping.sql
│       └── gold/
│           ├── gold_awb_journey.sql
│           ├── gold_customer_profitability.sql
│           └── gold_lane_profitability.sql
├── research/
│   ├── prd.md
│   ├── knowledgebase.md
│   ├── system-prompt.md
│   ├── questions.md
│   └── datasets.md
├── docs/
│   ├── RCA_analysis.md
│   └── git_version_control_setup.md         ← this file
└── README.md
```

**Total**: 19 files copied (12 SQL + 5 research docs + 1 RCA + 1 pipeline.yml)

---

### STEP 5 — Created pipeline.yml Spec File

A `pipeline.yml` was created at `pipelines/pipeline.yml` to document the pipeline configuration that only exists in the Databricks control plane (not in any file by default).

```yaml
name: "New Pipeline 2026-05-13 13:08"
pipeline_id: "961527bf-8b75-465a-ad85-4a745fbc360f"
catalog: xb_workspace_ai_poc
schema: anmol
libraries:
  - glob:
      include: /Workspace/Users/anmol.agnihotri@xpressbees.com/databricks/pipelines/transformations/**
configuration:
  photon: true
  serverless: true
  continuous: false
  development: false
  channel: CURRENT
```

---

### STEP 6 — Created Snapshot Branch (Safe Restore Point)

**Branch name**: `snapshot/pre-may-2026`  
**Purpose**: Permanent safe restore point of the pipeline state before any May 2026 data changes.

**Commands run**:
```bash
cd /Workspace/Users/anmol.agnihotri@xpressbees.com/databricks
git config user.email "anmol.agnihotri@xpressbees.com"
git config user.name "Anmol Agnihotri"
git checkout -b snapshot/pre-may-2026
git add pipelines/ research/ docs/
git commit -m "snapshot: pre-May 2026 pipeline state

- 9 bronze streaming table SQL files
- 3 gold materialized view SQL files
- pipeline.yml spec
- research docs: prd, knowledgebase, system-prompt, questions, datasets
- docs: RCA analysis

Safe restore point before May 2026 data update."
```

**Commit hash**: `12fc7b6`

---

### STEP 7 — Resolved GitHub Push Permission Issue (403 Error)

**Problem**: First push attempt failed:
```
remote: Permission to Xpressbees-web/databricks.git denied to Xpressbees-web.
fatal: unable to access '...' The requested URL returned error: 403
```

**Root cause**: The initial OAuth token (linked at Step 2) had **read-only scope** — sufficient to clone but not to push.

**Resolution**:
1. Generated a new **Personal Access Token (PAT)** from personal GitHub account at `https://github.com/settings/tokens`
   - Scopes granted: `repo` (full control) + `admin`
   - Authorized PAT for `Xpressbees-web` org SSO
2. In Databricks Linked Accounts → **GitHub personal access tokens** sub-tab → added the new PAT
3. Set the new PAT entry as **default**
4. Credential helper was reset to pick up the new token:
```bash
python3 $HOME/bin/git_credential_helper/git-credential-select.py \
  https://github.com/Xpressbees-web/databricks
```

**New credential entry**: `GitHub 2026-06-24 08:24:45`

---

### STEP 8 — Pushed Snapshot Branch to GitHub

**Command**:
```bash
git push origin snapshot/pre-may-2026
```

**Result**:
```
* [new branch]      snapshot/pre-may-2026 -> snapshot/pre-may-2026
```

**Live on GitHub**: https://github.com/Xpressbees-web/databricks/tree/snapshot/pre-may-2026

---

### STEP 9 — Created Feature Branch for May 2026 Update

```bash
git checkout main
git checkout -b feature/may-2026-update
```

**All work for the May 2026 data update should happen on this branch.**

---

## Current Branch State

| Branch | Location | Purpose |
|---|---|---|
| `main` | GitHub + local | Base branch, clean state |
| `snapshot/pre-may-2026` | GitHub + local | **Safe restore point** — never modify this |
| `feature/may-2026-update` | local only | Active branch for May 2026 changes |

---

## May 2026 Data Update — Next Steps

The bronze SQL files use `STREAM read_files()` with auto-detection — **no SQL changes are needed**. The pipeline automatically picks up new CSV files placed in the correct Volume folder.

### 1 — Upload May 2026 CSV files to UC Volume

Target path:
```
/Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/may_2026/
```

> The folder name MUST be `may_2026` (lowercase) — the pipeline regex extracts month and year from this folder name.

Files to upload:

| File pattern | Feeds bronze table |
|---|---|
| `revenue_*.csv` | bronze_revenue |
| `awb_*.csv` | bronze_awb |
| `daily_load_*.csv` | bronze_daily_load |
| `mm_journey_*.csv` | bronze_mm_journey |
| `lm_journey_*.csv` | bronze_lm_journey |
| `fm_journey_*.csv` | bronze_fm_journey |
| `weighted_utilization_*.csv` | bronze_weighted_utilization |

### 2 — Run the pipeline

After uploading files, run `New Pipeline 2026-05-13 13:08`. It will:
- Stream new CSV files into all 7 bronze streaming tables
- Refresh the 3 gold materialized views with May data

### 3 — Commit and push the feature branch

If any SQL files were modified during the update:
```bash
cd /Workspace/Users/anmol.agnihotri@xpressbees.com/databricks
git add pipelines/
git commit -m "feat: update pipeline for May 2026 data"
git push origin feature/may-2026-update
```

### 4 — Merge to main after validation

Once the pipeline run is validated:
- Open a Pull Request on GitHub from `feature/may-2026-update` → `main`
- Merge after review

---

## How to Roll Back (If Something Goes Wrong)

To restore the exact pipeline state from before the May update:

```bash
cd /Workspace/Users/anmol.agnihotri@xpressbees.com/databricks
git checkout snapshot/pre-may-2026
```

This instantly reverts all 12 SQL files and the pipeline.yml to their pre-May state.

---

## Key File Locations

| Asset | Path |
|---|---|
| Git folder (workspace) | `/Workspace/Users/anmol.agnihotri@xpressbees.com/databricks/` |
| GitHub repo | `https://github.com/Xpressbees-web/databricks` |
| Pipeline SQL files | `databricks/pipelines/transformations/` |
| Pipeline spec | `databricks/pipelines/pipeline.yml` |
| Research docs | `databricks/research/` |
| Raw data volume | `/Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/` |
| Linked Accounts | `https://dbc-7ce5cace-b70b.cloud.databricks.com/settings/user/linked-accounts` |
