-- Bronze layer: Raw revenue data ingestion from monthly CSV files
-- Source: /Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/*/revenue_*.csv
-- Grain: One row per AWB (Air Waybill)

CREATE OR REFRESH STREAMING TABLE bronze_revenue
COMMENT 'Raw AWB-level revenue, cost, and margin data. Primary fact table for profitability analysis.'
TBLPROPERTIES ('delta.columnMapping.mode' = 'name')
AS
SELECT
  *,
  CAST(regexp_extract(_metadata.file_path, '.*/([a-z]+)_([0-9]{4})/.*', 2) AS INT) AS year,
  CASE lower(regexp_extract(_metadata.file_path, '.*/([a-z]+)_([0-9]{4})/.*', 1))
    WHEN 'january' THEN 1 WHEN 'february' THEN 2 WHEN 'march' THEN 3
    WHEN 'april' THEN 4 WHEN 'may' THEN 5 WHEN 'june' THEN 6
    WHEN 'july' THEN 7 WHEN 'august' THEN 8 WHEN 'september' THEN 9
    WHEN 'october' THEN 10 WHEN 'november' THEN 11 WHEN 'december' THEN 12
  END AS month,
  make_date(
    CAST(regexp_extract(_metadata.file_path, '.*/([a-z]+)_([0-9]{4})/.*', 2) AS INT),
    CASE lower(regexp_extract(_metadata.file_path, '.*/([a-z]+)_([0-9]{4})/.*', 1))
      WHEN 'january' THEN 1 WHEN 'february' THEN 2 WHEN 'march' THEN 3
      WHEN 'april' THEN 4 WHEN 'may' THEN 5 WHEN 'june' THEN 6
      WHEN 'july' THEN 7 WHEN 'august' THEN 8 WHEN 'september' THEN 9
      WHEN 'october' THEN 10 WHEN 'november' THEN 11 WHEN 'december' THEN 12
    END,
    1
  ) AS load_date,
  _metadata.file_path AS _source_file
FROM STREAM read_files(
  '/Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/',
  format => 'csv',
  header => true,
  pathGlobFilter => 'revenue_*.csv',
  recursiveFileLookup => true,
  ignoreCorruptFiles => true
)
