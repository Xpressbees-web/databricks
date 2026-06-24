-- Bronze layer: Hub to City/Territory dimension mapping
-- Source: /Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/dims/hub_city_mapping.csv
-- Grain: One row per hub

CREATE OR REFRESH MATERIALIZED VIEW bronze_hub_city_mapping
COMMENT 'Dimension table mapping hub codes to cities, states, and territories (14 territories across India).'
AS
SELECT
  *
FROM read_files(
  '/Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/dims/hub_city_mapping.csv',
  format => 'csv',
  header => true
)
