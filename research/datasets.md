# XpressBees Dataset Documentation

**Version:** 1.0 | **Date:** 2026-05-11 | **Source:** Google Drive shared by XpressBees

---

## 1. Dataset Overview

XpressBees has provided 11 months of operational data (April 2025 through March 2026), organized in monthly folders on Google Drive. Each month contains 7 standardized files covering the full shipment lifecycle: revenue, first-mile journey, mid-mile journey, last-mile journey, linehaul utilization, AWB/PDD information, and daily load cost splits. Two additional reference files provide hub-to-city and hub-to-zone mappings.

**Total data volume:** ~3 GB across all months
**Total estimated rows:** ~50M+ across all file types and months
**Primary key across all tables:** AWB (Air Waybill number)

---

## 2. Folder Structure

```
Google Drive Root/
├── April 2025/
│   ├── Revenue April updated.xlsx          (~75-102 MB)
│   ├── Daily Load April_updated.csv        (~23-285 MB)
│   ├── Weighted Utilization April.xlsx      (~19-74 MB)
│   ├── AWB Created April.xlsx              (~1.8-33 MB)
│   ├── FM Journey April.xlsx               (~7.7-13.7 MB)
│   ├── MM_Journey_April.xlsx               (~17.7-25.3 MB)
│   └── LM Journey April.xlsx              (~15-21 MB)
├── May 2025/
│   └── [same 7 files]
├── June 2025/
│   └── [same 7 files]
├── July 2025/
│   └── [same 7 files]
├── August 2025/
│   └── [same 7 files]
├── September 2025/
│   └── [same 7 files]
├── October 2025/
│   └── [same 7 files — NOTE: Daily Load missing for this month]
├── November 2025/
│   └── [same 7 files]
├── December 2025/
│   └── [same 7 files]
├── January 2026/
│   └── [same 7 files]
├── February 2026/
│   └── [same 7 files]
├── March 2026/
│   └── [same 7 files]
├── Combined master/
│   └── CPK/
│       ├── lane_client_trip_leg_joined_part1.csv  (~1 GB)
│       ├── lane_client_trip_leg_joined_part2.csv  (~1 GB)
│       └── lane_trip_leg_joined.csv               (~1 GB)
├── Hub-city mapping.csv                   (reference dim)
└── Hub to zone mapping.CSV                (reference dim)
```

---

## 3. File Definitions

| # | File Name Pattern | Description | Grain | Format | Typical Size |
|---|---|---|---|---|---|
| 1 | Revenue {Month} updated.xlsx | AWB-level costs, revenue, client, city, and zone information. **Primary fact table** for all profitability analysis. | One row per AWB | XLSX | 75-102 MB |
| 2 | Daily Load {Month}_updated.csv | Leg-wise linehaul cost split for each AWB. Includes loading and unloading city for each trip leg. | One row per AWB x connection leg x stop point | CSV | 23-285 MB |
| 3 | Weighted Utilization {Month}.xlsx | Linehaul trip-level utilization data with weight and capacity information. Indicates if the trip is e-commerce or cargo dedicated. | One row per trip leg | XLSX | 19-74 MB |
| 4 | AWB Created {Month}.xlsx / PDD {Month}.xlsx | Promised Delivery Date (PDD) information for AWBs. | One row per AWB | XLSX | 1.8-33 MB |
| 5 | FM Journey {Month}.xlsx | First mile information: from pickup to origin hub. | One row per AWB | XLSX | 7.7-13.7 MB |
| 6 | MM_Journey_{Month}.xlsx | Mid-mile information: origin hub to LH/mid-mile hub trip + linehaul trip + mid-mile/LH hub to destination hub trip. | One row per AWB x leg | XLSX | 17.7-25.3 MB |
| 7 | LM Journey {Month}.xlsx | Last mile information: from destination hub to delivery. | One row per AWB | XLSX | 15-21 MB |

**Reference files:**

| File | Description | Rows | Format |
|---|---|---|---|
| Hub-city mapping.csv | Maps hub codes to Indian cities and territories (14 territories) | 7,794 | CSV |
| Hub to zone mapping.CSV | Maps hubs to operational zones with center type and active status | 8,367 | CSV |

---

## 4. Shipment Lifecycle and Data Flow

The 7 file types map to the XpressBees shipment lifecycle:

```
PICKUP                    FIRST MILE           MID MILE (LINEHAUL)        LAST MILE              DELIVERY
(Customer location)  ->   (to Origin Hub)  ->  (Hub to Hub)          ->   (Dest Hub to Door)  -> (Consignee)
     |                         |                    |                          |                      |
 [B2B Revenue]            [FM Journey]        [MM Journey]              [LM Journey]           [LM Journey]
 (all costs/revenue)      (pickup date,       (connections,             (RAD date,             (delivery date,
                           origin hub,         connection type,          dest hub,               attempt count,
                           pickup pincode,     trip routing)             delivery pincode,       mall flag)
                           ODA flag)                                     ODA/Appt flags)
                                                    |
                                            [Weighted Utilization]
                                            (vehicle capacity,
                                             utilization %, cost,
                                             vendor, route type)
                                                    |
                                              [Daily Load]
                                              (leg-wise linehaul
                                               cost split per AWB)

 [AWB/PDD File] provides Promised Delivery Date for each AWB
```

**Join relationships:**
- All tables join on `AWB` (Air Waybill number) as the primary key
- B2B Revenue is the master fact table; all others enrich it with journey-stage details
- Weighted Utilization and Daily Load share `CONNECTIONID` for linehaul trip analysis
- Hub dimension tables join on hub name to provide city/territory/zone context

**Composite join keys:**
| Join | Left Table | Right Table | Join Key(s) |
|---|---|---|---|
| Revenue to FM | B2B Revenue | FM Journey | awb_no = awb (TRIM both) |
| Revenue to LM | B2B Revenue | LM Journey | awb_no = awb (TRIM both) |
| Revenue to MM | B2B Revenue | MM Journey | awb_no = awb (TRIM both) |
| Revenue to AWB/PDD | B2B Revenue | AWB File | awb_no = parentawbno (TRIM both) |
| MM to Daily Load | MM Journey | Daily Load | mm_tripid + connectionid (composite) |
| MM to Weighted Util | MM Journey | Weighted Utilization | connectionid |
| Revenue to Hub-City | B2B Revenue (origin_hubname) | Hub-City Mapping (HubName) | origin_hubname = HubName |
| Revenue to Hub-Zone | Via Hub-City mapping | Hub-Zone Mapping | hubname |

---

## 5. Detailed Column Definitions

### 5.1 B2B Revenue (68 columns)

The primary fact table. Contains AWB-level costs, revenue, client mapping, geography, and all cost components. This is the single source of truth for profitability analysis.

**Source:** `Revenue {Month} updated.xlsx`

#### Revenue Components

| Column | Data Type | Description |
|---|---|---|
| AWB NO | STRING | Unique Air Waybill number. Primary identifier for each shipment. |
| REVENUE TYPE | STRING | Revenue category type. Defines billing classification. |
| FREIGHT | NUMERIC (stored as VARCHAR) | Base transportation charge. Core revenue component. |
| FUEL SURCHARGE | NUMERIC (VARCHAR) | Fuel-related cost component. Adjusted based on fuel rates. |
| FOV | NUMERIC (VARCHAR) | Freight on Value. Insurance-related charge based on declared value. |
| AWB CHARGES | NUMERIC (VARCHAR) | Documentation and AWB handling charges. |
| GREEN TAX | NUMERIC (VARCHAR) | Environmental/regulatory tax. |
| APPOINTMENT CHARGES | NUMERIC (VARCHAR) | Charges for scheduled/appointment-based deliveries. |
| ODA PICKUP CHARGES | NUMERIC (VARCHAR) | Additional charges for pickup in remote Out of Delivery Area locations. |
| ODA DELIVERY CHARGES | NUMERIC (VARCHAR) | Additional charges for delivery to remote ODA locations. Last-mile surcharge. |
| MATHADI CHARGES | NUMERIC (VARCHAR) | Labor/manual loading-unloading charges. Specific to certain Indian states. |
| FLOOR DELIVERY CHARGES | NUMERIC (VARCHAR) | Charges for non-ground-floor deliveries (e.g., upper floors without lift). |
| OPEN PICKUP CHARGES | NUMERIC (VARCHAR) | Charges for open-vehicle pickup. Special pickup condition cost. |
| LOADING/ UNLOADING/ OTHER CHARGES | NUMERIC (VARCHAR) | Miscellaneous handling charges. Operational expenses. |
| HANDLING CHARGES | NUMERIC (VARCHAR) | General handling cost. Covers warehouse operations. |
| NET CHARGES | NUMERIC (VARCHAR) | **Total billed charges. Sum of all revenue components above.** This is the primary revenue measure. |

#### Cost Components

| Column | Data Type | Description |
|---|---|---|
| BA PICKUP - BA PICKUP COST | NUMERIC (VARCHAR) | Business associate pickup cost. Cost for outsourced/3PL pickup. |
| OTHER PICKUPS - VEHICLE COST | NUMERIC (VARCHAR) | Vehicle cost for non-BA pickups. Own-fleet pickup expense. |
| FIX COST PICK-UP | NUMERIC (VARCHAR) | Fixed pickup cost. Base pickup expense regardless of weight. |
| PICKUP COST | NUMERIC (VARCHAR) | **Total pickup cost.** Aggregated first-mile expenses. Sum of BA, vehicle, and fixed pickup costs. |
| BA DELIVERY - BA DELIVERY COST | NUMERIC (VARCHAR) | Business associate delivery cost. Outsourced last-mile expense. |
| OTHER DELIVERY - VEHICLE COST | NUMERIC (VARCHAR) | Vehicle cost for non-BA delivery. Own-fleet delivery expense. |
| FIX COST DELIVERY | NUMERIC (VARCHAR) | Fixed delivery cost. Base delivery expense. |
| MANPOWER COST AT SVC | NUMERIC (VARCHAR) | Labor cost at service center. Hub-level manpower expense. |
| DELIVERY COST | NUMERIC (VARCHAR) | **Total delivery cost.** Aggregated last-mile expenses. |
| MANPOWER COST FOR LM DELIVERY | NUMERIC (VARCHAR) | Labor cost for last-mile delivery. Field manpower expense. |
| MILKRUN COST | NUMERIC (VARCHAR) | Cost for consolidated milk-run pickup trips. Multiple pickups in one route. |
| FEEDER COST | NUMERIC (VARCHAR) | Cost from pickup branch/hub to linehaul hub. First-mile feeder movement. |
| LINEHAUL COST | NUMERIC (VARCHAR) | **Long-haul transportation cost.** Hub-to-hub primary movement. Typically the largest cost component (~40-50% of total cost). |
| MIDMILE COST | NUMERIC (VARCHAR) | Cost between intermediate hubs. Secondary hub-to-hub movement excluding primary linehaul. |
| FM HANDLING | NUMERIC (VARCHAR) | First-mile handling cost. Pickup-side processing at origin hub. |
| LM HANDLING | NUMERIC (VARCHAR) | Last-mile handling cost. Delivery-side processing at destination hub. |
| MM HANDLING | NUMERIC (VARCHAR) | Mid-mile handling cost. Transit handling at intermediate hubs. |
| HANDLING COST | NUMERIC (VARCHAR) | **Total handling cost.** Aggregated across FM + MM + LM stages. |
| COMMON COSTS | NUMERIC (VARCHAR) | Shared operational costs. Overhead allocation distributed across shipments. |
| DEMURRAGE CHARGES | NUMERIC (VARCHAR) | **Detention/delay charges.** Applies when AWB stays beyond 3 free days at destination hub post RAD (Reached At Destination). Rate: Rs. 0.20/kg/day, capped at 45 days. |
| DELIVERY REATTEMPT CHARGES | NUMERIC (VARCHAR) | Cost for reattempted deliveries when first attempt fails. |
| CN% | NUMERIC (VARCHAR) | Credit note percentage. Refund or adjustment ratio. |
| CREDIT NOTES | NUMERIC (VARCHAR) | Credit note value (INR). Amount refunded or adjusted. Reduces effective revenue. |
| OTHER COSTS | NUMERIC (VARCHAR) | Miscellaneous costs not classified above. |
| TOTAL COST | NUMERIC (VARCHAR) | **Total shipment cost.** Sum of all cost components above. |
| MARGIN | NUMERIC (VARCHAR) | **Profit margin.** Pre-computed as NET CHARGES minus TOTAL COST. |

#### Weight and Volume

| Column | Data Type | Description |
|---|---|---|
| MPS COUNT | INT | Multi-piece shipment count. Number of packages under one AWB. |
| PHYSICAL WEIGHT | NUMERIC (VARCHAR) | Actual shipment weight in kg. Measured at pickup. |
| VOLUMETRIC WEIGHT | NUMERIC (VARCHAR) | Weight based on volume. Derived using shipment dimensions. |
| BILL WEIGHT | NUMERIC (VARCHAR) | **Chargeable weight.** Max of physical and volumetric weight. This is the billing weight used as denominator for Yield (RPK) and CPK calculations. |
| VOL FT3 | NUMERIC (VARCHAR) | Volume in cubic feet. Derived from package dimensions. |
| TOT_PHYWT | NUMERIC (VARCHAR) | Total physical weight. Aggregated across multi-piece shipments. |
| TOT_VOLWT | NUMERIC (VARCHAR) | Total volumetric weight. Aggregated across multi-piece shipments. |
| TOT_CHRGWT | NUMERIC (VARCHAR) | Total chargeable weight. Aggregated billing weight. |
| BILLABLE_CFT | NUMERIC (VARCHAR) | Physical weight per cubic feet as per agreement with the client. Used for volumetric billing. |
| DENSITY | NUMERIC (VARCHAR) | Weight-to-volume ratio. Indicates shipment density. Higher = denser. |
| MEDIAN_DENSITY | NUMERIC (VARCHAR) | Median density benchmark across similar shipments. Used for outlier detection. |
| CALCULATED_CFT | NUMERIC (VARCHAR) | Derived volumetric metric. Median of actual CFT values to avoid erroneous outliers. |
| CFT_HYBRID | NUMERIC (VARCHAR) | Hybrid metric: if chargeable_weight = physical_weight, uses cal_CFT_cap; otherwise uses billable CFT. Used in linehaul cost allocation formula. |

#### Geography and Classification

| Column | Data Type | Description |
|---|---|---|
| ORIGIN HUBNAME | STRING | Origin hub name. Starting facility for the shipment. |
| DESTINATION HUBNAME | STRING | Destination hub name. Final facility before delivery. |
| ORIGIN_CITY | STRING | Shipment origin city. Derived from hub mapping. |
| DEST_CITY | STRING | Shipment destination city. |
| ORIGIN_TERR | STRING | Origin territory. One of 14 regional territories (e.g., DELHI, MUMBAI, BANGALORE). **Used for National vs Regional route classification: if origin_terr != dest_terr, the shipment is National.** |
| DEST_TERR | STRING | Destination territory. |
| ROUTE | STRING | Shipment route descriptor. Always "Surface" for B2B. Do NOT use this for National/Regional classification. |
| DESTN HUB TYPE | STRING | Classification of destination hub type. |
| DENSITY BUCKET | STRING | Categorized density group. Used for shipment segmentation. |
| TERRITORY | STRING | Geographic territory segmentation. Operational region. |
| ZONE | STRING | Geographic zone segmentation. Operational zone. |

#### Client and Sales

| Column | Data Type | Description |
|---|---|---|
| CLIENT ID | STRING | Unique client identifier. Numeric ID used for customer mapping. |
| CLIENT NAME | STRING | Name of the business customer. Used for customer-level analysis. |
| CLIENT GROUP | STRING | Client segmentation group. Roll-up of multiple client_name entries under one parent (e.g., all Flipkart entities). **This represents the KAM (Key Account Manager) level.** |
| TSM.NAME | STRING | Territory Sales Manager name. Responsible stakeholder at territory level. |
| ZSM.NAME | STRING | Zone Sales Manager name. Responsible stakeholder at zone level. |

#### Dates and Flags

| Column | Data Type | Description |
|---|---|---|
| INSCAN DATE | STRING | First scan date at facility. Start of shipment tracking. Stored as string (M/d/yy format); requires TO_DATE() conversion. |
| PICKUPDATE | STRING/DATE | Shipment pickup date. Start of shipment lifecycle. Critical time dimension for all analysis. |
| DEL DATE / DEL DATE2 | DATE | Delivery dates. Final delivery timestamps. |
| FLAG | STRING | Indicator flag. Used for internal classification or filtering. |
| MM COST% | NUMERIC | Mid-mile cost percentage. Share of mid-mile in total cost. |

> **CRITICAL DATA QUIRK:** All numeric columns in B2B Revenue are stored as VARCHAR/STRING. Every aggregation query MUST wrap numeric columns in TRY_CAST or TRY_TO_NUMBER. The silver layer in the data pipeline fixes this by casting to DECIMAL(18,2).

---

### 5.2 FM Journey — First Mile (6 columns)

Tracks the pickup-to-origin-hub leg of the shipment journey.

**Source:** `FM Journey {Month}.xlsx`

| Column | Data Type | Description |
|---|---|---|
| AWB | STRING | Air Waybill number. Unique shipment identifier. Primary key for joining to B2B Revenue. |
| PICKUPDATE | TIMESTAMP | Date/time when shipment was picked up from the sender. Marks the start of the shipment lifecycle. |
| FM_TRIPID | STRING | First Mile trip identifier. Groups multiple shipments picked up together on the same vehicle run. |
| ORIGINHUB | STRING | First processing hub/location. The hub where the shipment enters the XpressBees network after pickup. |
| PICKUPPINCODE | STRING | Pickup location pincode. 6-digit Indian postal code of the pickup address. |
| ODA / NORMAL | STRING | Pickup area classification. **ODA** = Out of Delivery Area (remote, hard-to-service locations with higher pickup costs). **NORMAL** = standard serviceable areas within regular coverage. |

---

### 5.3 LM Journey — Last Mile (10 columns)

Tracks the destination-hub-to-delivery leg of the shipment journey.

**Source:** `LM Journey {Month}.xlsx`

| Column | Data Type | Description |
|---|---|---|
| AWB | STRING | Unique shipment identifier. Join key to all other tables. |
| RADDATE | TIMESTAMP | **Reached At Destination date/time.** Timestamp when shipment arrives at the destination hub. Critical for demurrage calculation (3 free days start from RAD). |
| LM_TRIPID | STRING | Last-mile trip identifier. Groups shipments assigned to the same delivery run/vehicle. |
| DESTHUB | STRING | Destination hub. Final processing hub before delivery to consignee. |
| ISMALLDELIVERY | STRING | Mall delivery flag. Indicates whether delivery is to a mall location (special access requirements). |
| TOTALATTEMPTCOUNT | INT | Total number of delivery attempts. Higher counts indicate delivery difficulty. Impacts delivery reattempt charges. |
| DELIVERYDATETIME | TIMESTAMP | Delivery completion timestamp. Time when shipment was successfully delivered to consignee. |
| DELIVERYPINCODE | STRING | Delivery location pincode. 6-digit Indian postal code of delivery address. |
| ODA/NORMAL | STRING | Delivery area classification. **ODA** = Out of Delivery Area (remote; higher delivery costs). **NORMAL** = standard serviceable area. |
| APPT/NORMAL | STRING | Delivery type flag. **APPT** = appointment-based delivery (scheduled time window; higher cost, longer hub dwell time). **NORMAL** = standard delivery. Appointment shipments tend to incur higher demurrage. |

---

### 5.4 MM Journey — Mid Mile (8 columns)

Tracks the multi-hop journey through the XpressBees hub network: origin hub to linehaul hub, linehaul, and linehaul hub to destination hub.

**Source:** `MM_Journey_{Month}.xlsx`

| Column | Data Type | Description |
|---|---|---|
| STOPPOINTORDER | INT | Sequence of stops within a trip. Defines movement order across hub nodes. |
| TRIP ORDER | INT | Sequence of trip execution. Defines the order of movement for an AWB through the network. |
| AWB | STRING | Air Waybill number. Unique shipment identifier. |
| CONNECTIONID | STRING | Unique connection identifier. Represents a specific route or leg in the hub network. Join key to Weighted Utilization and Daily Load. |
| CONNECTIONTYPE | STRING | Type of connection. **Network Connection** = National (cross-territory hub-to-hub). **Local Connection** = Regional (within-territory). This provides an alternative National/Regional classification from the network perspective (vs the revenue-based origin_terr/dest_terr method). |
| MM_TRIPID | STRING | Mid-mile trip identifier. Unique ID for a hub-to-hub vehicle movement. |
| CONNECTIONSCHEDULEMASTERID | STRING | Schedule master identifier. Links to planned/scheduled connection timetable. |
| DEPART_LOCATION (LOADING) | STRING | Origin location (hub code) for this leg. Where the shipment is loaded onto the vehicle. |
| ARRIVAL_LOCATION (UNLOADING) | STRING | Destination location (hub code) for this leg. Where the shipment is unloaded from the vehicle. |
| CLIENTID | STRING | Client numeric identifier. Present in some months. |
| CLIENTNAME | STRING | Client company name. Present in some months. |
| MPS_COUNT | INT | Multi-piece shipment count. Present in some months. |

---

### 5.5 Weighted Utilization (44 primary columns)

Linehaul trip-level data with detailed weight, capacity, utilization, and cost information. Indicates whether trips are e-commerce or cargo dedicated. This is the primary table for vehicle utilization analysis, market vs. regular vehicle comparison, and CPK benchmarking at the trip/leg level.

**Source:** `Weighted Utilization {Month}.xlsx`

> **DATA QUIRK:** This file has a 2-row header in some months. The first row may contain junk data. Also contains #DIV/0! errors on zero-weight terminal legs. Bronze layer must skip junk rows and handle division errors.

#### Trip Identification

| Column | Data Type | Description |
|---|---|---|
| START DATE DAY | STRING | Day of week for trip start (e.g., Monday, Tuesday). |
| START DATE | TIMESTAMP | Trip start date/time. Beginning of the linehaul movement. |
| CLOSE DATE | TIMESTAMP | Trip end date/time. Completion of the linehaul movement. |
| CONNECTIONID | STRING | Unique route identifier. Join key to MM Journey and Daily Load. |
| TRIPSHEETNO | STRING | Trip sheet number. Unique identifier for a vehicle trip document. |
| STOPPOINTORDER | INT | Sequence of stops within a trip. Defines movement order across hub nodes. |
| FINAL CONNECTION NAME | STRING | Connection display name. Represents origin-destination hub pairing (e.g., "DEL-BLR Express"). |
| LANE | STRING | Route lane. Origin to destination city mapping (e.g., "DELHI - BANGALORE"). |
| ROUTE_TYPE | STRING | **Vehicle route type.** Operational category of the route. Note: this is the vehicle/trip-level route classification, which differs from the revenue-level route_type derived from origin_terr/dest_terr. |
| LOAD_UNLOADCITY | STRING | City where load/unload occurs at this stop point. |
| VEHICLENAME | STRING | Vehicle type/name (e.g., "32 FT MXL", "22 FT SXL"). Indicates vehicle size category. |

#### Weight Metrics (Actual Load)

| Column | Data Type | Description |
|---|---|---|
| PHY WT | NUMERIC | Physical weight loaded on this leg (kg). Total across all shipments. |
| PHY WT ECOMM | NUMERIC | Physical weight attributed to e-commerce shipments (kg). |
| PHY WT CARGO | NUMERIC | Physical weight attributed to cargo/B2B shipments (kg). |
| VOL WT | NUMERIC | Volumetric weight loaded (kg). Calculated from shipment dimensions. |
| VOL WT ECOMM | NUMERIC | Volumetric weight for e-commerce shipments. |
| VOL WT CARGO | NUMERIC | Volumetric weight for cargo shipments. |
| CHG WT | NUMERIC | Chargeable weight loaded (kg). Max of physical and volumetric. |
| CHG WT ECOMM | NUMERIC | Chargeable weight for e-commerce. |
| CHG WT CARGO | NUMERIC | Chargeable weight for cargo. |

#### Capacity Metrics (Vehicle Limits)

| Column | Data Type | Description |
|---|---|---|
| PHY CAP | NUMERIC | Physical capacity. Maximum weight the vehicle can carry (kg). |
| VOL CAP | NUMERIC | Volumetric capacity. Maximum volume the vehicle can hold. |
| CHG CAP | NUMERIC | Chargeable capacity. Maximum billing weight capacity. |

> **Utilization = Load / Capacity.** For example, Chargeable Utilization % = SUM(CHG WT) / SUM(CHG CAP) * 100. Always compute utilization as a ratio of SUMs, never as AVG of per-row ratios.

#### Cost and Distance

| Column | Data Type | Description |
|---|---|---|
| DIST. | NUMERIC | Route distance for this trip leg (km). |
| COST LEG WISE | NUMERIC | Cost allocated to this specific trip leg (INR). |
| TRIP COST | NUMERIC | Total cost of the entire trip (INR). Aggregated across all legs. |
| DIST SUM | NUMERIC | Total distance across all legs of this trip (km). |

#### Trip-Level Aggregated Columns

These columns are recomputed at the trip level. Some may be duplicates of the leg-level columns above; they represent trip-wide totals.

| Column | Data Type | Description |
|---|---|---|
| PHY WT (trip-level) | NUMERIC | Physical weight aggregated at trip level. |
| VOL WT (trip-level) | NUMERIC | Volumetric weight aggregated at trip level. |
| CHG WT (trip-level) | NUMERIC | Chargeable weight aggregated at trip level. |
| PHY WT ECOMM (trip-level) | NUMERIC | E-commerce physical weight at trip level. |
| PHY WT CARGO (trip-level) | NUMERIC | Cargo physical weight at trip level. |
| VOL WT ECOMM (trip-level) | NUMERIC | E-commerce volumetric weight at trip level. |
| VOL WT CARGO (trip-level) | NUMERIC | Cargo volumetric weight at trip level. |
| PHY CAP (trip-level) | NUMERIC | Physical capacity at trip level. |
| VOL CAP (trip-level) | NUMERIC | Volumetric capacity at trip level. |
| CHG CAP (trip-level) | NUMERIC | Chargeable capacity at trip level. |
| START | TIMESTAMP | Trip start timestamp (operational). |
| CLOSE | TIMESTAMP | Trip end timestamp (operational). |

> **Note:** These trip-level columns are created for internal calculations. Some are duplicates of the leg-level columns and should be treated as recalculated values. When in doubt, use the primary leg-level columns.

#### Vendor and Vehicle Classification

| Column | Data Type | Description |
|---|---|---|
| VENDOR_NAME | STRING | Transport vendor/partner name providing the vehicle. |
| DEDICATED ROUTE AS PER MAPPING | STRING | Whether the vehicle is dedicated for **E-commerce** or **Cargo** movement. |
| VEHICLE_HIRED | STRING | Vehicle ownership classification. **Regular** = owned/planned fleet (lower cost, scheduled). **Market** = ad-hoc hired vehicle (higher cost, used during demand spikes). Market vehicles typically have higher CPK. |

#### Cost Allocation

| Column | Data Type | Description |
|---|---|---|
| COST_SHARING | NUMERIC | Cost sharing logic factor. Distribution of trip cost across shipments. |
| NEW_TRIP_COST | NUMERIC | Adjusted trip cost after cost sharing/allocation. |
| VEHICLE_VOLUME | NUMERIC | Total volumetric capacity of the vehicle. |
| CARGO COST | NUMERIC | Cost portion allocated to cargo shipments (INR). |
| ECOM COST | NUMERIC | Cost portion allocated to e-commerce shipments (INR). |
| PK_AT_90% | NUMERIC | Performance metric at 90% utilization. Efficiency benchmark threshold. |
| CARGO COST ON BILLED WEIGHT | NUMERIC | Cargo cost based on chargeable (billed) weight rather than physical weight. |

#### Derived Time and Composition

| Column | Data Type | Description |
|---|---|---|
| START DATE MONTH | STRING | Month of trip start. Derived time feature for grouping. |
| START DATE YEAR | STRING | Year of trip start. Derived time feature. |
| ECOM COMP | NUMERIC | E-commerce composition. Share (%) of e-commerce load on this trip. |
| CARGO COMP | NUMERIC | Cargo composition. Share (%) of cargo load on this trip. |
| ECOM_VOL_CAP | NUMERIC | E-commerce allocated volume capacity. |
| CARGO_VOL_CAP | NUMERIC | Cargo allocated volume capacity. |
| TTL_VOL_CAP | NUMERIC | Total volume capacity. Combined across trip. |
| MIN_VOL_CAP | NUMERIC | Minimum volume capacity. Lower bound across trip legs. |
| MAX_VOL_CAP | NUMERIC | Maximum volume capacity. Upper bound across trip legs. |
| ROUTE MODE | STRING | Mode of transport. Type of movement (Road, Air, etc.). |

---

### 5.6 AWB / PDD File (2 columns)

Provides the Promised Delivery Date for each shipment. Minimal file used to enrich the AWB journey view.

**Source:** `AWB Created {Month}.xlsx` or `PDD {Month}.xlsx`

| Column | Data Type | Description |
|---|---|---|
| PARENTAWBNO | STRING | The AWB number itself. Join key to B2B Revenue's AWB NO. |
| PDD | DATE | Promised delivery date for the shipment. The date by which XpressBees commits to deliver. Note: PDD column only appears from February 2026 onward in some months. |

---

### 5.7 Daily Load (28 columns)

Leg-wise linehaul cost split for each AWB. Provides the granular cost allocation showing how much linehaul cost each shipment incurs at each leg of its journey.

**Source:** `Daily Load {Month}_updated.csv`

> **DATA QUIRK:** October 2025 has no Daily Load file. This creates a gap in linehaul cost analysis for that month.

> **DATA QUIRK:** `DEPARTURE_TIME_STOPPOINTHUB` uses Excel serial date format (e.g., 45766.629) in some rows. Convert via `datetime(1899,12,30) + timedelta(days=value)`.

| Column | Data Type | Description |
|---|---|---|
| STOPPOINTORDER | INT | Sequence of stops within a trip. Defines movement order across hubs. |
| CONNECTIONID | INT | Unique connection/route identifier. Join key to MM Journey and Weighted Utilization. |
| AWB | STRING | Air Waybill number. Join key to B2B Revenue. **Note: AWB values have trailing spaces; TRIM required for joins.** |
| TRIP ORDER | INT | Order of trip execution. Defines movement sequence for an AWB. |
| MM_TRIPID | INT | Mid-mile trip identifier. Links to MM Journey. |
| CLIENTID | INT | Client numeric identifier. |
| CLIENTNAME | STRING | Client company name. Enables client-level linehaul cost analysis. |
| MPS_COUNT | INT | Multi-piece shipment count. Number of packages under one AWB. |
| TOT_PHYWT | FLOAT | Total physical weight (kg). AWB-level aggregated weight. |
| TOT_VOLWT | FLOAT | Total volumetric weight (kg). |
| TOT_CHRGWT | FLOAT | Total chargeable weight (kg). Max of physical and volumetric. |
| STOPPOINTHUBNAME | STRING (nullable) | Hub name at this stop point. ~5.2% null values. |
| DEPARTURE_TIME_STOPPOINTHUB | FLOAT (nullable) | Departure time from hub. Excel serial date format. ~11.8% null. |
| FINAL_CONNECTION_NAME | STRING | Complete route mapping name (e.g., "DEL-BLR Express via JAI"). |
| LOADING_CITY | STRING | City where shipment is loaded onto the vehicle at this leg. Origin city for this leg. |
| UNLOADING_CITY | STRING (nullable) | City where shipment is unloaded. ~8.6% null at terminal legs. |
| DEPART_LOCATION (LOADING) | STRING | Hub code of loading point. |
| ARRIVAL_LOCATION (UNLOADING) | STRING | Hub code of unloading point. |
| TRIP_START_DATE | DATETIME | Trip start timestamp. |
| TRIP_CLOSE_DATE | DATETIME | Trip end timestamp. |
| LH COST | FLOAT (nullable) | **Linehaul cost for this leg (INR).** The key cost metric in this table. ~0.6% null. This is the leg-wise linehaul cost that gets summed to derive total linehaul cost per AWB. |
| PICKUPDATE | DATETIME | Shipment pickup date. |
| ORIGINHUB | STRING | Origin hub where shipment entered the network. |
| DELIVERYDATETIME | DATETIME (nullable) | Final delivery timestamp. ~1.0% null for undelivered shipments. |
| DESTHUB | STRING | Destination hub. Final processing point before delivery. |
| FULLCONNECTIONNAME | STRING (nullable) | End-to-end route description. ~51.8% null (only populated for multi-leg connections). |
| CONNECTIONENDHUB | STRING (nullable) | Ending hub of the connection. ~51.8% null. |
| CONNECTIONSTARTHUB | STRING (nullable) | Starting hub of the connection. ~51.8% null. |

---

### 5.8 Hub-City Mapping (Dimension)

Reference table mapping 7,794 hub codes to their geographic location.

| Column | Data Type | Description |
|---|---|---|
| HubName | STRING | Hub identifier code (e.g., "MDY/TPZ/LM1"). |
| HubState | STRING | Indian state name where the hub is located. |
| HubCity | STRING | City name where the hub is located. |
| Territory | STRING | Regional territory grouping. **14 distinct values:** AHMEDABAD, BANGALORE, CHANDIGARH, CHENNAI, COCHIN, DELHI, HYDERABAD, INDORE, KOLKATA, MUMBAI, NORTH EAST, PUNE, RAJASTHAN, UP & UK. Used for joining to B2B Revenue's ORIGIN_TERR/DEST_TERR for route type classification. |

**Data quality:** No null values in any column.

---

### 5.9 Hub-to-Zone Mapping (Dimension)

Reference table mapping 8,367 hubs to operational zones.

| Column | Data Type | Description |
|---|---|---|
| hubid | INT | Unique hub numeric identifier. |
| hubname | STRING | Hub code (e.g., "PNQ/CHK"). |
| hubzoneid | INT | Zone numeric identifier. |
| hubzonename | STRING | Zone name (e.g., West, East, North, South). |
| centertype | STRING (nullable) | Type of center. Values: SVC (6,777 hubs), Hub (410), Transportation-H (130), Transportation-M (32), Ecomm-TSP (31), WH (21), Hub DMG (1). **965 nulls (11.5%).** |
| isactive | BOOLEAN | Whether the hub is currently active. 7,927 active, 440 inactive. |

---

## 6. Pre-Joined CPK Master Files

Three pre-joined files in the `Combined master/CPK/` folder provide pre-computed lane-level cost-per-kg and utilization analytics covering April 2025 through January 2026 (10 months). These are convenience files that join Daily Load, Weighted Utilization, and B2B Revenue data.

### 6.1 lane_client_trip_leg_joined (Parts 1 and 2)

~5.5M rows total (split into two ~2.8M row files). Client-level breakdown of CPK and utilization by lane, trip, and leg.

| Column | Type | Description |
|---|---|---|
| month_year | STRING | Month label (e.g., "July 2025"). |
| lane_id | STRING | Origin-destination city pair (e.g., "AGRA - AGRA"). |
| client_name | STRING | Client company name. |
| mm_trip_id | INT | Middle-mile trip identifier. |
| connection_id | INT | Connection/route segment identifier. |
| awb_count | INT | Number of AWBs on this leg. |
| dl_wt_kg | FLOAT | Daily load weight (kg). |
| dl_lh_cost_inr | FLOAT | Daily load linehaul cost (INR). |
| leg_city_pair | STRING | City pair for this leg segment. Values ending in "-NA" indicate terminal legs with zero distance/cost. |
| cargo_cost_leg_inr | FLOAT | Cargo cost for this leg (INR). |
| chg_wt_leg_kg | FLOAT | Chargeable weight on this leg (kg). |
| leg_cpk_sop | FLOAT (nullable) | Cost per kg (SOP method) for this leg. ~21-23% null where cost allocation is not applicable. |
| vehicle_name | STRING | Vehicle type/description. |
| vehicle_hire_type | STRING | Hire type: "market" (ad-hoc) or "regular" (planned fleet). |
| leg_distance_km | FLOAT | Leg distance in kilometers. |
| leg_util_pct | FLOAT | Leg utilization percentage. |
| weighted_util_pct | FLOAT (nullable) | Weighted utilization %. ~0.5% null. |
| weighted_phy_util_pct | FLOAT (nullable) | Weighted physical utilization %. |
| weighted_vol_util_pct | FLOAT (nullable) | Weighted volumetric utilization %. |
| leg_phy_util_pct | FLOAT | Leg physical utilization %. |
| leg_vol_util_pct | FLOAT | Leg volumetric utilization %. |
| trip_cost_inr | FLOAT | Total trip cost (INR). |
| trip_distance_km | FLOAT | Total trip distance (km). |
| rate_inr_per_km_trip | FLOAT | Rate per km for the trip (INR/km). Key vendor cost benchmark. |
| time_key | STRING | Date key in DD/MM/YYYY format (day-first). |
| trip_density_used_avg | FLOAT (nullable) | Average trip density. ~6-8% null for market/spot hires. |
| legs_in_trip | INT | Number of legs in this trip. |

### 6.2 lane_trip_leg_joined

~3.4M rows. Same schema as above but **omits client_name**. Contains more rows because it includes trips with no client attribution. Useful for lane-level (not client-level) CPK analysis.

---

## 7. Data Quality Notes

| Issue | Affected File(s) | Impact | Recommended Fix |
|---|---|---|---|
| All numerics stored as VARCHAR | B2B Revenue | Aggregation queries fail without casting | Apply TRY_CAST to DECIMAL(18,2) in silver layer |
| AWB values have trailing spaces | Daily Load, MM Journey | Joins fail silently (no match) | Apply TRIM() in bronze layer |
| October 2025 missing Daily Load | Daily Load | Gap in linehaul cost analysis for October | Document as known gap; exclude from linehaul trend |
| Weighted Utilization 2-row header | Weighted Utilization | First row is junk data | Skip row where CHG_WT is null in silver layer |
| #DIV/0! errors | Weighted Utilization | Zero-weight terminal legs cause parse errors | Replace with NULL in bronze/silver |
| Excel serial dates | Daily Load (DEPARTURE_TIME) | Timestamps display as floating point numbers | Convert: datetime(1899,12,30) + timedelta(days=value) |
| PDD column missing pre-Feb 2026 | AWB/PDD file | No promised delivery date for older months | Handle as nullable; document in analysis |
| Inconsistent month folder names | All | "April 2025" vs "april_2025" | Normalize to lowercase snake_case during upload |
| INSCAN DATE as M/d/yy string | B2B Revenue | Date parsing ambiguity | Apply TO_DATE with explicit format |
| ~51.8% null in connection fields | Daily Load | Only multi-leg connections have full connection info | Filter to non-null for connection analysis |
| December 2025 partial Daily Load | Daily Load | Only ~65K rows vs normal 500-800K | Document as known partial month |
| May 2025 partial Daily Load | Daily Load | Only ~322K rows | Document as known partial month |
| Date range overlaps in Daily Load | Daily Load | Files contain records beyond their nominal month | Filter by pickup date, not filename |
| CPK master files missing Feb+Mar 2026 | CPK Master | No pre-joined CPK data for latest 2 months | Compute from raw tables for those months |
| time_key format inconsistency | CPK Master | DD/MM/YYYY (day-first) vs YYYY-MM-DD elsewhere | Parse carefully; specify format in TO_DATE |

---

## 8. Key Business Metrics Derived from These Datasets

| Metric | Formula | Source Table | Description |
|---|---|---|---|
| Revenue | SUM(NET CHARGES) | B2B Revenue | Total billed charges |
| Total Cost | SUM(TOTAL COST) | B2B Revenue | Sum of all cost components |
| Margin | SUM(MARGIN) | B2B Revenue | Revenue minus cost |
| Margin % | SUM(MARGIN) / NULLIF(SUM(NET CHARGES), 0) * 100 | B2B Revenue | Margin as % of revenue |
| Yield / RPK | SUM(NET CHARGES) / NULLIF(SUM(BILL WEIGHT), 0) | B2B Revenue | Revenue per chargeable kg |
| CPK | SUM(TOTAL COST) / NULLIF(SUM(BILL WEIGHT), 0) | B2B Revenue | Cost per chargeable kg |
| Margin per kg | SUM(MARGIN) / NULLIF(SUM(BILL WEIGHT), 0) | B2B Revenue | Margin per chargeable kg |
| Linehaul CPK | SUM(LINEHAUL COST) / NULLIF(SUM(BILL WEIGHT), 0) | B2B Revenue | Linehaul cost per kg |
| Chargeable Util % | SUM(CHG WT) / NULLIF(SUM(CHG CAP), 0) * 100 | Weighted Utilization | Vehicle fill rate |
| Leg CPK | SUM(CARGO COST) / NULLIF(SUM(CHG WT), 0) | Weighted Utilization / CPK Master | Cost per kg at leg level |
| Rate per km | SUM(TRIP COST) / NULLIF(SUM(DIST SUM), 0) | Weighted Utilization | Vendor cost benchmark |
| Up-Trading | Revenue increase >10% MoM for a customer | B2B Revenue | Customer whose SUM(net_charges) grew >10% month-over-month |
| Down-Trading | Revenue decline >10% MoM for a customer | B2B Revenue | Customer whose SUM(net_charges) fell >10% month-over-month |

**Aggregation rules:**
- All monetary and weight metrics use **SUM()** for aggregation. Never use AVG() on these.
- Derived ratios (CPK, Yield, Margin%) are always computed as **ratio of two SUMs**, not as average of per-row ratios.
- Utilization percentages from Weighted Utilization should use **AVG()** only when already pre-computed. When computing from raw weight/capacity, use the SUM/SUM ratio.

---

## 9. Route Type Classification

Two distinct route type classification methods exist in the data:

### Revenue Route Type (Default)

Derived from B2B Revenue geography columns. This is the **default** when users ask about "route type":

| Route Type | Rule | Description |
|---|---|---|
| Same City | origin_city = dest_city | Intra-city shipments |
| Regional | origin_terr = dest_terr AND origin_city != dest_city | Same territory, different city |
| National | origin_terr != dest_terr | Cross-territory (long-haul) |

### Vehicle Route Type

From Weighted Utilization's ROUTE_TYPE column. Use **only** when the user explicitly asks about vehicle route type, linehaul vehicle classification, or trip-leg route analysis.

> **Never confuse these two.** If the user says "route type" without specifying vehicle context, always use the Revenue Route Type classification.

---

## 10. Demurrage and Handling Calculation Rules

### Demurrage

- No penalty is applied for delay against PDD (Promised Delivery Date)
- Demurrage applies when a shipment stays **beyond 3 free days** at the destination hub after RAD (Reached At Destination)
- Rate: **Rs. 0.20 per kg physical weight per day**
- Maximum days: capped at **45 days**
- Example: 10 kg AWB, stays 4 days at dest hub -> Demurrage = 10 x 0.20 x (4 - 3) = Rs. 2.00
- Appointment shipments tend to stay longer at hubs (higher demurrage risk)
- ODA shipments often incur higher delivery costs AND higher demurrage

### Handling

Handling charge per AWB is the **maximum** of:
- `touchpoints x Rs. 0.24 x physical_weight`
- `touchpoints x per_box_slab x MPS_count`

Where "touchpoints" = the number of hub handling events (hops) in the shipment journey. More hops = higher handling cost.
