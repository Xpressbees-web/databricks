-- Gold layer: Customer Profitability aggregation
-- Aggregated at Client x Month x Route Type level
-- Use case: Customer rankings, margin analysis, yield/CPK trends, KAM reporting

CREATE OR REFRESH MATERIALIZED VIEW gold_customer_profitability
COMMENT 'Customer-level monthly profitability with revenue, cost breakdown, margin, and route type. Use ratio-of-sums for yield (net_charges/bill_weight) and CPK (total_cost/bill_weight).'
CLUSTER BY (load_date, client_name)
AS
SELECT
  client_name,
  client_group,
  client_id,
  origin_terr,
  dest_terr,
  route_type,
  year,
  month,
  load_date,

  -- Volume metrics
  COUNT(*) AS shipments,
  SUM(bill_weight) AS total_bill_weight,
  SUM(physical_weight) AS total_physical_weight,

  -- Revenue
  SUM(net_charges) AS total_revenue,
  SUM(freight) AS total_freight,

  -- Cost breakdown (8 key components)
  SUM(pickup_cost) AS total_pickup_cost,
  SUM(delivery_cost) AS total_delivery_cost,
  SUM(feeder_cost) AS total_feeder_cost,
  SUM(linehaul_cost) AS total_linehaul_cost,
  SUM(midmile_cost) AS total_midmile_cost,
  SUM(handling_cost) AS total_handling_cost,
  SUM(demurrage_charges) AS total_demurrage_charges,
  SUM(credit_notes) AS total_credit_notes,
  SUM(common_costs) AS total_common_costs,
  SUM(other_costs) AS total_other_costs,
  SUM(total_cost) AS total_cost,

  -- Margin (additive, can be summed)
  SUM(margin) AS total_margin,

  -- Pre-computed ratios for convenience (use ratio-of-sums for correct aggregation)
  SUM(net_charges) / NULLIF(SUM(bill_weight), 0) AS yield_rpk,
  SUM(total_cost) / NULLIF(SUM(bill_weight), 0) AS cpk,
  SUM(margin) / NULLIF(SUM(net_charges), 0) * 100 AS margin_pct

FROM gold_awb_journey
WHERE client_name IS NOT NULL
GROUP BY ALL
