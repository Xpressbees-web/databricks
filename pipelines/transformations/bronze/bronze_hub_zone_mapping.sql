-- Bronze layer: Hub to Zone dimension mapping
-- Source: /Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/dims/hub_to_zone_mapping.csv
-- Grain: One row per hub

CREATE OR REFRESH MATERIALIZED VIEW bronze_hub_zone_mapping
COMMENT 'Dimension table mapping hubs to operational zones with center type and active status.'
AS
SELECT
  *
FROM read_files(
  '/Volumes/xb_workspace_ai_poc/workshop/data/raw/raw/dims/hub_to_zone_mapping.csv',
  format => 'csv',
  header => true
)
