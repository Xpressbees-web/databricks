# XpressBees Question Catalog

**Version:** 1.0 | **Date:** 2026-05-11 | **Sources:** XpressBees question spreadsheet (3 tabs), Snowflake reference repo (35 VQRs), workshop research synthesis

---

## 1. Overview

This document catalogs every question XpressBees users will ask the Databricks Genie agent during and after the workshop. Questions come from three stakeholder groups plus additional questions derived from the Snowflake reference implementation and XpressBees' RCA methodology.

**Total questions:** 53 (35 from customer sheets + 18 supplemental from Snowflake reference and research synthesis)

**Question categories:**
- Business Overview (7)
- Customer Analytics (10)
- Lane Analytics (6)
- Cost and Profitability RCA (6)
- Route Type Analysis (4)
- Trends / Uptrading / Downtrading (10)
- Utilization (3)
- Margin Improvement (4)
- Activity / Trading Status (3)

---

## 2. Questions from Main Sheet ("Questions" Tab)

These are the primary questions from XpressBees' main analytics team.

> **Note:** The SQL column in the original sheet is under review and may not be correct. The questions and their intent are authoritative; the SQL patterns should be re-derived for the Databricks platform.

### Business Overview

| # | Question | Notes / Constraints |
|---|---|---|
| Q1 | What is my overall business till date for this month? | Default to most recent complete month. Include: shipments, bill weight, revenue, total cost, margin, margin%, yield/RPK, CPK. |
| Q2 | What is my overall business in last month? | One month back from the most recent. Full unit economics. |
| Q3 | What is my overall business in last 3 months? | Three most recent complete months. Show month-by-month breakdown. |
| Q4 | What is my overall business in last quarter? | Most recent 3-month period. Can aggregate or show by month. |
| Q5 | What is my overall business YTD? | April 2025 through latest available month. Note: some months may have partial data. |
| Q11 | What is my overall yield for last month, this month? | Yield = SUM(net_charges) / NULLIF(SUM(bill_weight), 0). Show with supporting revenue and weight. |

### Customer Analytics

| # | Question | Notes / Constraints |
|---|---|---|
| Q6 | Who are my top 5, 10, 20 customers? | Default metric: revenue (net_charges). Include full unit economics (revenue, cost, margin, margin%, yield, CPK, shipments). |
| Q8 | What is the business given by the customers signed in this month, previous month? | Identify "new" customers: those appearing in current month but not in any prior month. Show their revenue and margin. |
| Q9 | What is the customer wise business against total potential given? | Requires Target & Potential data. Actual vs target vs potential analysis at customer level. Monthly grain; use SUM for actuals, MAX for targets. |
| Q10 | Which customer gives me maximum load on (DEL-BLR, BOM-CCU, DEL-CCU, BLR-BOM etc) lanes? | Filter by specific origin_city-dest_city pair. Rank customers by SUM(bill_weight) descending. |
| Q12 | What is the yield of my top 10, 20 customers? | First identify top N by revenue, then show their yield with supporting economics. |

### Trends and Trading

| # | Question | Notes / Constraints |
|---|---|---|
| Q7 | Who are my Up-Trading, Down-Trading customers? | Compare two consecutive months. Uptrading = revenue increased; Downtrading = revenue decreased. Show delta and % change. |
| Q13 | Which customers yield has gone down this month than previous month? | Compare yield (RPK) between current and previous month per customer. Filter to customers with minimum revenue threshold (e.g., > 10 lacs). |
| Q14 | Which customer traded/not traded yesterday? Particular week/day? | Identify customers with/without shipments on a specific date or date range. |
| Q15 | Which customers are not trading since last 7 days? | Find customers active in prior periods but with zero shipments in the last 7 days of available data. |
| Q16 | What is my YoY Growth? (Customer wise, territory-wise) | Compare FY25 vs FY26 revenue. True YoY only possible within the available data window (April 2025 to March 2026). |

### Cost and Profitability

| # | Question | Notes / Constraints |
|---|---|---|
| Q17 | Which cost is driving the loss for the client? | For a specified client: break total cost into 8 components (linehaul, pickup, delivery, handling, midmile, feeder, demurrage, credit notes). Show each as % of revenue. Identify elevated components vs benchmark. |
| Q18 | Which cost is driving the loss for the lane? | Same as Q17 but for a specific origin_city-dest_city lane. |

### Margin Improvement

| # | Question | Notes / Constraints |
|---|---|---|
| Q20 | How can we improve overall margin? | Requires both data analysis and knowledge base consultation. Identify: top cost leaks, yield improvement opportunities, high-CPK lanes, market vehicle overuse. |
| Q21 | How can we improve margin for a particular lane? | Lane-specific RCA: cost contribution, utilization, CPK breakdown, market vehicle %, rate per km, peer benchmarking. |
| Q22 | How can we improve margin for a particular customer on a particular lane? | Intersection analysis: customer x lane profitability with specific improvement levers. |
| Q23 | How can we improve margin for a particular customer? | Customer-level RCA across all their lanes. Identify unprofitable lanes, suggest discontinuation impact vs volume improvement. |

### Route Type

| # | Question | Notes / Constraints |
|---|---|---|
| Q24 | Trend of National vs regional business for all 5 customers from Nov '25 to Jan '26 | For top 5 customers, show National vs Regional revenue/volume by month for the specified 3-month window. |

---

## 3. Questions from Mayank-sir ("Mayank sir questions" Tab)

Domain expert questions focusing on advanced analytics, trends, and negative margin investigation.

> **Recommended approach per the sheet:** For single-grain questions (client OR lane), show top 5. For double-grain questions (client AND lane), show top 3. Or reduce the number of months.

| # | Question | Notes / Constraints |
|---|---|---|
| M1 | Top 20 downtrading customers (by revenue) Jan '26 vs Dec '25 | Compare revenue delta between Dec 2025 and Jan 2026. Sort by revenue decrease (ascending delta). Show Month1 revenue, Month2 revenue, delta. |
| M2 | Top 20 uptrading customers (by revenue) Jan '26 vs Dec '25 | Same as M1 but sort by revenue increase (descending delta). |
| M3 | Revenue, RPK, Yield, Volume (Bill wt) trend (All India) from April '25 to Jan '26 | Monthly time series across all 10 months. Show: revenue, yield/RPK, CPK, bill_weight, margin%, shipments. |
| M4 | Top 10 customers (revenue greater than 10 lacs a month) whose yield dropped Jan '26 vs April '25 | Two filters: revenue > 10,00,000 AND yield decreased. Compare yield between April 2025 and January 2026. Long-range comparison. |
| M5 | Trend of National vs regional business for all 10 customers (from M4) from April '25 to Jan '26 | For the 10 customers identified in M4: show National vs Regional revenue breakdown by month. |
| M6 | Top 10 negative margin customers (revenue greater than 10 lacs a month) in Jan '26 | Filter: SUM(net_charges) > 1,000,000 AND SUM(margin) < 0. Sort by margin ascending (most negative first). Include full unit economics. |
| M7 | Top 5 OD pair wise lanes contributing to negative margin in all top 10 customers (from M6) | Window function query: for each of the 10 negative-margin customers from M6, find the 5 worst lanes by margin. Requires PARTITION BY client_name ORDER BY margin ASC with ROW_NUMBER. |
| M8 | Top 10 negative margin lanes in National Linehaul | Filter: route_type = 'National' (origin_terr != dest_terr) AND SUM(margin) < 0. Show lane, revenue, linehaul cost, volume, margin, margin%. |
| M9 | Top 10 positive margin lanes in National Linehaul | Same filter as M8 but SUM(margin) > 0. Sort descending. |

---

## 4. Questions from Uday-sir ("UDAY SIR QUESTIONS" Tab)

Senior stakeholder questions focusing on margin polarity changes and route type volume analysis.

| # | Question | Notes / Constraints |
|---|---|---|
| U1 | What is the national vs regional volume comparison in Q3 vs Jan? | Compare Q3 FY26 (Oct + Nov + Dec 2025) volume vs January 2026. Show shipments, bill_weight, revenue by route type for each period. |
| U2 | Top 10 customers with negative margin in Jan '26 who were having positive margin in Dec '25 | Margin polarity flip: m1.margin > 0 (Dec) AND m2.margin < 0 (Jan). Critical for identifying sudden profitability drops. Include both months' economics for each customer. |
| U3 | Top 10 negative margin customers with revenue more than 10 lacs a month for the month of Jan '26 | Same as M6 (revenue threshold + negative margin filter). |

---

## 5. Supplemental Questions (from Snowflake Reference + Research)

These additional questions were derived from the Snowflake Intelligence POC (35 VQRs) and the workshop research synthesis to ensure comprehensive Genie coverage.

### Business Overview (Supplemental)

| # | Question | Source |
|---|---|---|
| S1 | What is the month-over-month revenue growth? | Snowflake VQR: monthly trend with LAG() window function |
| S2 | Compare my business this month vs last month | Snowflake VQR: side-by-side with delta |

### Customer Analytics (Supplemental)

| # | Question | Source |
|---|---|---|
| S3 | How many new customers have been added this month? | Snowflake VQR: customers in current month not in any prior month |
| S4 | What is the profitability breakdown for a specific customer? | Snowflake VQR: monthly P&L with route type breakdown |
| S5 | Which customers changed from positive to negative margin? | Snowflake VQR: margin polarity flip detection |
| S6 | Which customers have improved their yield compared to last month? | Snowflake VQR: yield uptrading analysis |

### Lane Analytics (Supplemental)

| # | Question | Source |
|---|---|---|
| S7 | What are the top 10 lanes by revenue? | Snowflake VQR: best-performing lanes |
| S8 | Which new lanes appeared this month that were not active before? | Snowflake VQR: lane expansion analysis |

### Cost Analysis (Supplemental)

| # | Question | Source |
|---|---|---|
| S9 | What is the CPK breakdown by cost component? | Research: component-level CPK analysis |
| S10 | How has the linehaul CPK trended over the last 6 months? | Research: vendor cost benchmarking |
| S11 | What is the demurrage trend over the last 6 months? | Research: hub performance analysis |
| S12 | Which cost component drove the most increase vs last month? | Research: cost bridge / waterfall |

### Utilization (Supplemental)

| # | Question | Source |
|---|---|---|
| S13 | What is the linehaul utilization rate by month? | Research: vehicle fill rate trend |
| S14 | Which lanes have the lowest utilization and highest CPK? | Research: efficiency gap analysis |

### KAM and Trends (Supplemental)

| # | Question | Source |
|---|---|---|
| S15 | What is the KAM-wise profitability? | Research: client_group level analysis |
| S16 | What is the margin trend for a specific customer by month? | Snowflake VQR: customer time series |
| S17 | What is the uptrading status in the last 7 days? | Research: short-range revenue comparison |
| S18 | What is the downtrading status in the last 7 days? | Research: short-range revenue decline |

### Additional Benchmark Questions (from evaluation set)

These questions round out the 53-question benchmark set. They cover variants and edge cases not in the original customer sheets.

| # | Question | Category |
|---|---|---|
| S19 | Who are my worst 5 customers by margin? | Customer Analytics |
| S20 | Who are my worst 10 customers by margin? | Customer Analytics |
| S21 | What are the worst 5 lanes by margin? | Lane Analytics |
| S22 | What are the worst 10 lanes by margin? | Lane Analytics |
| S23 | What is the cost breakdown for Mumbai to Delhi lane? | Cost Analysis |
| S24 | What is the handling cost trend over the last 6 months? | Cost Analysis |
| S25 | Which lanes have the highest pickup cost as percentage of revenue? | Cost Analysis |
| S26 | Which lanes have the highest delivery cost as percentage of revenue? | Cost Analysis |
| S27 | What is the demurrage analysis by destination hub? | Cost Analysis |
| S28 | What is the revenue and margin trend over the last 6 months? | Business Overview |
| S29 | What is the market vehicle percentage by lane? | Utilization |
| S30 | What is the reverse lane load analysis for the worst margin lane? | Lane Analytics |

---

## 6. Question Categories and Response Format Mapping

Each question category maps to a specific response format as defined in the XpressBees system prompt:

| Category | Response Format | Required Sections |
|---|---|---|
| **Business Overview** (Q1-Q5, Q11, S1-S2) | Business Summary | Summary, Unit Economics, Comparison/Trend, Business Interpretation |
| **Customer Analytics** (Q6, Q8-Q10, Q12, S3-S6) | Ranking or Summary | Ranking Table, Unit Economics Snapshot, Short Interpretation |
| **Lane Analytics** (Q10, M7-M9, S7-S8) | Ranking | Ranking Table, Unit Economics Snapshot, Short Interpretation |
| **Cost/Profitability RCA** (Q17-Q18, S9-S12) | Investigation | Summary, Unit Economics, RCA Explanation, Benchmark Comparison, Operational Recommendations, Business Decision Statement |
| **Route Type** (Q24, M5, U1) | Summary with Breakdown | Summary, Unit Economics by Route Type, Comparison/Trend, Business Interpretation |
| **Trends / Uptrading** (Q7, Q13, Q16, M1-M4, U2, S17-S18) | Trends | Ranking Table with delta, Month1/Month2 values, % change, Short Interpretation |
| **Utilization** (S13-S14) | Summary | Summary, Utilization Metrics, Trend, Short Interpretation |
| **Margin Improvement** (Q20-Q23) | Full RCA | Summary, Unit Economics, RCA Explanation, Benchmark Comparison, Operational Recommendations, Business Decision Statement |
| **Activity / Trading** (Q14-Q15) | Activity | Answer, Reference Period, Supporting Table, Short Interpretation |

---

## 7. Use Case Frameworks

These frameworks define the analytical approach for the two primary investigation types. The Genie's Knowledge Assistant should follow these frameworks when users ask RCA or margin improvement questions.

### 7.1 Lane Profitability RCA Framework

**When to use:** Q18, Q21, Q22, M7-M9, or any "why is this lane unprofitable?" question.

**Step-by-step investigation:**

1. **Assess all KPI values** for the lane: revenue, total cost, margin, margin%, yield, CPK, bill weight, AWB count, and all cost components.

2. **Compare cost contribution %** with the average across all lanes. Also compare with the previous month's values and forward months if data is available.

3. **Identify which costs are high** compared to the average value. Note each elevated cost component.

4. **For each elevated cost, check the levers:**
   - **Linehaul cost levers:**
     1. Chargeable weight utilization (is the vehicle underloaded?)
     2. CPK at lane level vs benchmark
     3. % of market vehicle count (ad-hoc vehicles are more expensive)
     4. Are market vehicles used during peak hours? Check correlation with load pattern and day-of-week
     5. Rate per km (vendor cost benchmarking)
     6. Reverse lane load: regular vehicles can only be placed if there is sufficient load in the reverse direction
        - Daily view: forward load vs reverse load
        - Monthly view: forward/reverse load, number of regular vs market trips

5. **Benchmark against peer lanes:** Compare with other lanes from the same origin state to destination state. Identify lanes with similar load (within 10%) or higher load that have better cost metrics.

6. **Handling cost investigation:** If handling cost is high, check the number of network hops. If hops increased vs previous months, determine whether load increased or whether a route with more hops is being used more.

7. **Pickup cost investigation:** If pickup cost is elevated vs overall average %, check the share of pickups from ODA (remote) pincodes. Compare ODA pickup volume trends across months.

8. **Delivery cost investigation:** If delivery cost is elevated, check ODA delivery share. Compare delivery ODA trends across months.

9. **Demurrage investigation:** If demurrage is high, check the average extra days AWBs are staying at the destination hub beyond 3 days post RAD.

### 7.2 Customer Profitability RCA Framework

**When to use:** Q17, Q23, M6, or any "why is this customer unprofitable?" question.

**Step-by-step investigation:**

1. **Assess all KPI values** for the customer (same metrics as lane RCA).

2. **Compare cost contribution %** with average value, previous month, and across all lanes the customer uses.

3. **Identify elevated costs** compared to average.

4. **Check linehaul cost levers** (same as lane RCA: utilization, CPK, market vehicle %, rate per km, reverse load).

5. **Compare lane profitability** across all lanes for this customer. Identify which lanes are profitable and which are not.

6. **Assess discontinuation impact:** If one lane is unprofitable while others are profitable:
   - Impact on overall load of the lane if this customer's volume is removed
   - Impact on CPK if load from this client stops (less volume = higher per-unit cost for remaining shippers)
   - Alternatively: would extra load from this client improve overall lane profitability?

7. **Pickup cost investigation:** If high, check ODA pickup share. Compare pickup CPK for ODA vs non-ODA locations against other clients.

8. **Delivery cost investigation:** If high, check ODA delivery share and trends.

9. **Demurrage investigation:** Check average extra days at destination hub post RAD. Identify which destination hubs have the highest demurrage cost for this customer.

---

## 8. Multi-Month and Cross-Grain Query Patterns

Several questions require sophisticated SQL patterns:

### Month-over-Month Comparison Pattern (Q7, M1, M2, U2)
```
CTE month1: aggregate per entity for Period 1
CTE month2: aggregate per entity for Period 2
JOIN on entity, compute delta = M2 - M1
Sort by delta ASC (downtrading) or DESC (uptrading)
LIMIT N
```

### Revenue Threshold + Negative Margin Pattern (M6, U3)
```
GROUP BY client_name
HAVING SUM(net_charges) > 1000000 AND SUM(margin) < 0
ORDER BY margin ASC
LIMIT 10
```

### Window Function Pattern (M7)
```
CTE neg_customers: identify worst 10 by margin
CTE ranked: for each neg_customer, rank their lanes by margin
  ROW_NUMBER() OVER (PARTITION BY client_name ORDER BY margin ASC) AS rn
SELECT WHERE rn <= 5
```

### Margin Polarity Flip Pattern (U2)
```
CTE month1: margin per client for Dec 2025
CTE month2: margin per client for Jan 2026
JOIN WHERE m1.margin > 0 AND m2.margin < 0
ORDER BY m2.margin ASC
```

### New Entity Detection Pattern (Q8, S3, S8)
```
CTE current: entities in current period
CTE prior: entities in all prior periods
LEFT JOIN, filter WHERE prior IS NULL
```

### Reverse Lane Analysis Pattern (for Lane RCA)
```sql
-- Forward vs reverse load for a specific lane
WITH forward AS (
  SELECT DATE_TRUNC('month', event_date) AS month,
    SUM(bill_weight) AS forward_load, COUNT(DISTINCT awb_no) AS forward_awbs
  FROM revenue_enriched
  WHERE origin_city = :origin AND dest_city = :destination
  GROUP BY 1
),
reverse AS (
  SELECT DATE_TRUNC('month', event_date) AS month,
    SUM(bill_weight) AS reverse_load, COUNT(DISTINCT awb_no) AS reverse_awbs
  FROM revenue_enriched
  WHERE origin_city = :destination AND dest_city = :origin
  GROUP BY 1
)
SELECT f.month, f.forward_load, r.reverse_load,
  ROUND(r.reverse_load / NULLIF(f.forward_load, 0) * 100, 1) AS reverse_pct
FROM forward f LEFT JOIN reverse r ON f.month = r.month
ORDER BY f.month
```

### Cost Bridge / Waterfall Pattern (MoM cost component delta)
```sql
WITH monthly AS (
  SELECT DATE_TRUNC('month', event_date) AS month,
    SUM(linehaul_cost) AS linehaul, SUM(pickup_cost) AS pickup,
    SUM(delivery_cost) AS delivery, SUM(handling_cost) AS handling,
    SUM(demurrage_charges) AS demurrage
  FROM revenue_enriched
  WHERE DATE_TRUNC('month', event_date) IN (:month1, :month2)
  GROUP BY 1
)
SELECT component, ROUND(delta / 1e6, 2) AS delta_mn_inr
FROM (
  SELECT 'Linehaul' AS component, c.linehaul - p.linehaul AS delta
  FROM monthly c, monthly p WHERE c.month = :month2 AND p.month = :month1
  UNION ALL
  -- repeat for pickup, delivery, handling, demurrage
) ORDER BY ABS(delta) DESC
```

### Market Vehicle Share Pattern
```sql
SELECT lane, vehicle_hired,
  COUNT(DISTINCT tripsheetno) AS trips,
  ROUND(SUM(chg_wt) / NULLIF(SUM(chg_cap), 0) * 100, 1) AS util_pct,
  ROUND(SUM(trip_cost) / NULLIF(SUM(chg_wt), 0), 2) AS cpk
FROM weighted_util_enriched
WHERE DATE_TRUNC('month', event_date) = :month_date
GROUP BY lane, vehicle_hired
ORDER BY lane, vehicle_hired
```

### Route Type from MM Journey Pattern
The `mm_journey` table's `CONNECTIONTYPE` column provides an alternative National/Regional classification:
- `CONNECTIONTYPE = 'Network Connection'` indicates **National** (cross-territory hub-to-hub)
- `CONNECTIONTYPE = 'Local Connection'` indicates **Regional** (within-territory)

This is the network-perspective route type and may differ from the revenue-based classification (origin_terr vs dest_terr). Use the revenue-based classification by default unless the user explicitly asks about connection types.

---

## 9. Indian Numeric Conventions

When users ask questions with Indian numeric references:

| Term | Value | Example Usage |
|---|---|---|
| 1 lac / 1 lakh | 100,000 | "revenue more than 10 lacs" = > 1,000,000 |
| 1 crore | 10,000,000 | "revenue more than 1 crore" = > 10,000,000 |
| 10 lacs | 1,000,000 | Most common threshold in Mayank-sir questions |

The Genie agent must correctly translate "10 lacs" to 1,000,000 in SQL filters.

---

## 10. Known Data Availability Constraints

When answering questions, be aware of these data scope limits:

| Constraint | Impact |
|---|---|
| Data available: April 2025 to March 2026 only | YoY comparison limited; no prior-year baseline for most metrics |
| October 2025: no Daily Load file | Linehaul cost analysis has a gap for October |
| Some months have partial revenue data | May and September 2025 noted as having data quality issues in the original sheet |
| Default "current month" = most recent complete month | Do NOT use partial month-to-date data as default |
| PDD column only from February 2026 onward | PDD-based analysis limited to recent months |
| Q3 specificity: "last 3 months" may skip non-consecutive months | Source data has gaps; the original system returned non-consecutive months (e.g., Nov, Sept, Jan instead of Jan, Dec, Nov) |
| Q4: February 2026 data may be unavailable | Original remark: "Data not available for Feb 2026" |
| Q5: YTD has significant gaps | Original remark: "Data missing for most months; only May, Sept 2025, March 2026 revenue available" |
| Q9: "total potential" definition unclear | Original remark: "What is total potential referring to? Which columns of which tables?" |
| December 2025 and May 2025: partial Daily Load files | Dec has ~65K rows (vs normal 500-800K); May has ~322K rows |
