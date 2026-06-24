-- Gold layer: AWB-level enriched fact table
-- Joins revenue with FM/LM/MM/AWB journey stages, casts numerics, derives route_type
-- Grain: One row per AWB
-- Use case: Deep-dive AWB analysis, journey decomposition, PDD analysis, demurrage investigation

CREATE OR REFRESH MATERIALIZED VIEW gold_awb_journey
COMMENT 'AWB-level enriched fact table joining revenue with all journey stages. Proper numeric types and derived route classification.'
CLUSTER BY (load_date, origin_city, dest_city)
AS
SELECT
  -- Identifiers
  TRIM(r.`AWB No`) AS awb_no,
  r.`Revenue Type` AS revenue_type,
  r.`Client ID` AS client_id,
  r.`Client Name` AS client_name,
  r.`Client Group` AS client_group,

  -- Time dimensions (placed early for clustering stats)
  r.year,
  r.month,
  r.load_date,

  -- Geography
  r.`Origin HubName` AS origin_hubname,
  r.`Destination HubName` AS destination_hubname,
  r.`Origin_City` AS origin_city,
  r.`Origin_Terr` AS origin_terr,
  r.`Dest_City` AS dest_city,
  r.`Dest_Terr` AS dest_terr,
  r.`Route` AS route,
  r.`Destn Hub Type` AS dest_hub_type,
  r.`Density Bucket` AS density_bucket,
  r.`Territory` AS territory,
  r.`Zone` AS zone,

  -- Derived route type (National/Regional/Same City)
  CASE
    WHEN r.`Origin_Terr` != r.`Dest_Terr` THEN 'National'
    WHEN r.`Origin_Terr` = r.`Dest_Terr` THEN 'Regional'
    ELSE 'Unknown'
  END AS route_type,

  -- Lane identifier
  CONCAT(r.`Origin_City`, ' - ', r.`Dest_City`) AS lane,

  -- Weight and Volume (cast to numeric)
  TRY_CAST(r.`MPS Count` AS INT) AS mps_count,
  TRY_CAST(r.`Physical Weight` AS DECIMAL(18,2)) AS physical_weight,
  TRY_CAST(r.`Volumetric Weight` AS DECIMAL(18,2)) AS volumetric_weight,
  TRY_CAST(r.`Bill Weight` AS DECIMAL(18,2)) AS bill_weight,

  -- Revenue components (cast to numeric)
  TRY_CAST(r.`Freight` AS DECIMAL(18,2)) AS freight,
  TRY_CAST(r.`Fuel Surcharge` AS DECIMAL(18,2)) AS fuel_surcharge,
  TRY_CAST(r.`FOV` AS DECIMAL(18,2)) AS fov,
  TRY_CAST(r.`AWB Charges` AS DECIMAL(18,2)) AS awb_charges,
  TRY_CAST(r.`Green Tax` AS DECIMAL(18,2)) AS green_tax,
  TRY_CAST(r.`Appointment Charges` AS DECIMAL(18,2)) AS appointment_charges,
  TRY_CAST(r.`ODA PickUp Charges` AS DECIMAL(18,2)) AS oda_pickup_charges,
  TRY_CAST(r.`ODA Delivery Charges` AS DECIMAL(18,2)) AS oda_delivery_charges,
  TRY_CAST(r.`Net Charges` AS DECIMAL(18,2)) AS net_charges,

  -- Cost components (cast to numeric)
  TRY_CAST(r.`Pickup Cost` AS DECIMAL(18,2)) AS pickup_cost,
  TRY_CAST(r.`Delivery Cost` AS DECIMAL(18,2)) AS delivery_cost,
  TRY_CAST(r.`Feeder Cost - From Pickup branch / Hub till LH Hub` AS DECIMAL(18,2)) AS feeder_cost,
  TRY_CAST(r.`Linehaul Cost` AS DECIMAL(18,2)) AS linehaul_cost,
  TRY_CAST(r.`Midmile Cost` AS DECIMAL(18,2)) AS midmile_cost,
  TRY_CAST(r.`Handling Cost` AS DECIMAL(18,2)) AS handling_cost,
  TRY_CAST(r.`FM handling` AS DECIMAL(18,2)) AS fm_handling,
  TRY_CAST(r.`LM Handling` AS DECIMAL(18,2)) AS lm_handling,
  TRY_CAST(r.`MM Handling` AS DECIMAL(18,2)) AS mm_handling,
  TRY_CAST(r.`Common Costs` AS DECIMAL(18,2)) AS common_costs,
  TRY_CAST(r.`Demurrage Charges` AS DECIMAL(18,2)) AS demurrage_charges,
  TRY_CAST(r.`Delivery reattempt Charges` AS DECIMAL(18,2)) AS delivery_reattempt_charges,
  TRY_CAST(r.`Credit Notes` AS DECIMAL(18,2)) AS credit_notes,
  TRY_CAST(r.`Other Costs` AS DECIMAL(18,2)) AS other_costs,
  TRY_CAST(r.`Total Cost` AS DECIMAL(18,2)) AS total_cost,
  TRY_CAST(r.`Margin` AS DECIMAL(18,2)) AS margin,

  -- Pickup cost sub-components
  TRY_CAST(r.`BA pickup - BA pickup Cost` AS DECIMAL(18,2)) AS ba_pickup_cost,
  TRY_CAST(r.`Other pickups - Vehicle Cost` AS DECIMAL(18,2)) AS other_pickups_vehicle_cost,
  TRY_CAST(r.`Fix Cost Pick-up` AS DECIMAL(18,2)) AS fix_cost_pickup,

  -- Midmile cost sub-components
  TRY_CAST(r.`Milkrun Cost` AS DECIMAL(18,2)) AS milkrun_cost,

  -- Delivery cost sub-components
  TRY_CAST(r.`BA delivery - BA delivery Cost` AS DECIMAL(18,2)) AS ba_delivery_cost,
  TRY_CAST(r.`Other delivery - Vehicle Cost` AS DECIMAL(18,2)) AS other_delivery_vehicle_cost,
  TRY_CAST(r.`Fix Cost Delivery` AS DECIMAL(18,2)) AS fix_cost_delivery,
  TRY_CAST(r.`Manpower Cost at SVC` AS DECIMAL(18,2)) AS manpower_cost_at_svc,

  -- Dates
  r.`PICKUPDATE` AS pickup_date,
  r.`InScan Date` AS inscan_date,
  r.`Del Date` AS del_date,

  -- Sales hierarchy
  r.`TSM.Name` AS tsm_name,
  r.`ZSM.Name` AS zsm_name,

  -- First Mile journey
  fm.`PICKUPDATE` AS fm_pickup_date,
  fm.`FM_TRIPID` AS fm_trip_id,
  fm.`ORIGINHUB` AS fm_origin_hub,
  fm.`PICKUPPINCODE` AS fm_pickup_pincode,
  fm.`ODA/NORMAL` AS fm_oda_flag,

  -- Last Mile journey
  lm.`RADDATE` AS lm_rad_date,
  lm.`LM_TRIPID` AS lm_trip_id,
  lm.`DESTHUB` AS lm_dest_hub,
  lm.`ISMALLDELIVERY` AS lm_is_mall_delivery,
  TRY_CAST(lm.`TOTALATTEMPTCOUNT` AS INT) AS lm_total_attempt_count,
  lm.`DELIVERYDATETIME` AS lm_delivery_datetime,
  lm.`DELIVERYPINCODE` AS lm_delivery_pincode,
  lm.`ODA/NORMAL` AS lm_oda_flag,
  lm.`APPT/NORMAL` AS lm_appt_flag,

  -- AWB / PDD
  awb.`pdd` AS promised_delivery_date

FROM bronze_revenue r
LEFT JOIN bronze_fm_journey fm
  ON TRIM(r.`AWB No`) = TRIM(fm.`AWB`)
  AND r.year = fm.year AND r.month = fm.month
LEFT JOIN bronze_lm_journey lm
  ON TRIM(r.`AWB No`) = TRIM(lm.`AWB`)
  AND r.year = lm.year AND r.month = lm.month
LEFT JOIN (
  SELECT
    TRIM(parentawbno) AS parentawbno,
    pdd,
    year,
    month,
    ROW_NUMBER() OVER (PARTITION BY TRIM(parentawbno), year, month ORDER BY pdd ASC) AS rn
  FROM bronze_awb
) awb
  ON TRIM(r.`AWB No`) = awb.parentawbno
  AND r.year = awb.year AND r.month = awb.month
  AND awb.rn = 1
