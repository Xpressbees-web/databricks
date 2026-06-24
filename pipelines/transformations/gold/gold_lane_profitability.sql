-- Gold layer: Lane Profitability aggregation
-- Aggregated at Origin City x Dest City x Month level
-- Use case: Lane rankings, route profitability, cost contribution, CPK benchmarking

CREATE OR REFRESH MATERIALIZED VIEW gold_lane_profitability
COMMENT 'Lane-level (origin_city x dest_city) monthly profitability with cost breakdown and route classification. Use ratio-of-sums for yield and CPK.'
CLUSTER BY (load_date, origin_city, dest_city)
AS
SELECT
  origin_city,
  dest_city,
  lane,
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

  -- Cost breakdown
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

  -- Margin
  SUM(margin) AS total_margin,

  -- Pre-computed ratios
  SUM(net_charges) / NULLIF(SUM(bill_weight), 0) AS yield_rpk,
  SUM(total_cost) / NULLIF(SUM(bill_weight), 0) AS cpk,
  SUM(margin) / NULLIF(SUM(net_charges), 0) * 100 AS margin_pct

FROM gold_awb_journey
WHERE origin_city IS NOT NULL AND dest_city IS NOT NULL
GROUP BY ALL
