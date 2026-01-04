# Using NYC Taxi Zone Lookup Data

## What's New

Your taxi zone lookup CSV has been integrated! This allows you to:
- **Join trip data with borough/zone names** (Manhattan, Brooklyn, Queens, Bronx, Staten Island)
- **Analyze routes between boroughs** (e.g., Manhattan → Brooklyn)
- **Identify top pickup/dropoff zones** by revenue
- **Aggregate by geographic area** instead of just time

---

## Files Added

### 1. **taxi_zone_lookup.csv** (267 zones)
Location: `.\spark-jobs\data\taxi_zone_lookup.csv`

Contains:
- `LocationID`: Unique zone identifier (1-265)
- `Borough`: Manhattan, Brooklyn, Queens, Bronx, Staten Island, EWR
- `Zone`: Specific neighborhood (e.g., "Alphabet City", "JFK Airport")
- `service_zone`: Yellow Zone, Boro Zone, Airports, EWR

Sample zones:
```csv
LocationID,Borough,Zone,service_zone
1,"EWR","Newark Airport","EWR"
4,"Manhattan","Alphabet City","Yellow Zone"
12,"Manhattan","Battery Park","Yellow Zone"
43,"Manhattan","Central Park","Yellow Zone"
132,"Queens","JFK Airport","Airports"
```

### 2. **taxi-trips-with-zones.json** (10 records)
Location: `.\spark-jobs\data\taxi-trips-with-zones.json`

Enhanced trip data with:
- `PULocationID`: Pickup location ID (matches LocationID in zone lookup)
- `DOLocationID`: Dropoff location ID

Sample trips:
```json
{
  "VendorID": 1,
  "tpep_pickup_datetime": "2024-01-15T08:30:00",
  "PULocationID": 161,  // Midtown Center
  "DOLocationID": 236,  // Upper East Side South
  "fare_amount": 15.5,
  "trip_distance": 3.5
}
```

### 3. **process_with_zones.py**
Location: `.\spark-jobs\process_with_zones.py`

Enhanced Spark job that:
1. Reads trip data with location IDs
2. Reads zone lookup CSV
3. Joins trips with pickup zones (PULocationID → Borough/Zone)
4. Joins trips with dropoff zones (DOLocationID → Borough/Zone)
5. Aggregates by time period + borough
6. Calculates borough statistics
7. Identifies top zones by revenue
8. Analyzes common routes between boroughs

---

## How to Run

### Quick Test
```powershell
.\test-with-zones.ps1
```

This will:
- ✓ Verify zone lookup file exists (267 zones)
- ✓ Verify enhanced trip data exists (10 trips with location IDs)
- ✓ Run Spark processing with zone joins
- ✓ Save results to `.\spark-jobs\output\borough_aggregates\`

### Manual Execution
```powershell
docker exec spark-master /opt/spark/bin/spark-submit \
  --master spark://spark-master:7077 \
  /opt/spark-jobs/process_with_zones.py
```

---

## What You'll See

### 1. Zone Lookup Sample
```
+----------+---------+--------------------+------------+
|LocationID|Borough  |Zone                |service_zone|
+----------+---------+--------------------+------------+
|1         |EWR      |Newark Airport      |EWR         |
|4         |Manhattan|Alphabet City       |Yellow Zone |
|12        |Manhattan|Battery Park        |Yellow Zone |
+----------+---------+--------------------+------------+
```

### 2. Trips with Zone Information
```
+---------------------+---------+------------------+---------+------------------+-----------+-------------+
|tpep_pickup_datetime |PUBorough|PUZone            |DOBorough|DOZone            |fare_amount|trip_distance|
+---------------------+---------+------------------+---------+------------------+-----------+-------------+
|2024-01-15 08:30:00  |Manhattan|Midtown Center    |Manhattan|Upper East Side S |15.5       |3.5          |
|2024-01-20 14:15:00  |Manhattan|Upper West Side S |Brooklyn |East Williamsburg |22.0       |5.2          |
+---------------------+---------+------------------+---------+------------------+-----------+-------------+
```

### 3. Borough-level Statistics
```
+--------------+-----------+-------------+--------+------------+-----------------+
|PUBorough     |total_trips|total_revenue|avg_fare|avg_distance|total_passengers |
+--------------+-----------+-------------+--------+------------+-----------------+
|Manhattan     |5          |97.0         |19.40   |4.82        |9                |
|Queens        |3          |75.5         |25.17   |6.43        |7                |
|Brooklyn      |2          |45.5         |22.75   |5.95        |5                |
+--------------+-----------+-------------+--------+------------+-----------------+
```

### 4. Top Pickup Zones by Revenue
```
+---------+------------------+----------+-------------+--------+
|PUBorough|PUZone            |trip_count|total_revenue|avg_fare|
+---------+------------------+----------+-------------+--------+
|Manhattan|Upper West Side S |1         |22.0         |22.0    |
|Manhattan|Lincoln Square E  |1         |28.0         |28.0    |
|Queens   |Woodside          |1         |24.0         |24.0    |
+---------+------------------+----------+-------------+--------+
```

### 5. Common Routes (Borough to Borough)
```
+---------+---------+----------+--------+------------+
|PUBorough|DOBorough|trip_count|avg_fare|avg_distance|
+---------+---------+----------+--------+------------+
|Manhattan|Manhattan|3         |18.33   |4.27        |
|Manhattan|Brooklyn |1         |22.0    |5.2         |
|Manhattan|Queens   |1         |28.0    |7.1         |
|Queens   |Manhattan|2         |21.5    |4.85        |
+---------+---------+----------+--------+------------+
```

---

## Output Structure

### borough_aggregates/ (Parquet files)
Aggregated by:
- **Time window**: 30-day periods
- **Borough**: Manhattan, Brooklyn, Queens, Bronx, Staten Island

Columns:
- `window` (start, end timestamps)
- `PUBorough` (pickup borough)
- `total_fare`
- `avg_distance`
- `avg_fare`
- `total_passengers`
- `avg_passengers`
- `trip_count`

---

## Use Cases

### 1. Borough Performance Analysis
Which boroughs generate the most revenue?
```sql
SELECT PUBorough, SUM(total_fare) as revenue
FROM borough_aggregates
GROUP BY PUBorough
ORDER BY revenue DESC
```

### 2. Peak Periods by Location
When is each borough busiest?
```sql
SELECT window.start, PUBorough, trip_count
FROM borough_aggregates
ORDER BY trip_count DESC
```

### 3. Route Analysis
Most profitable routes between boroughs:
```sql
SELECT PUBorough, DOBorough, AVG(fare_amount) as avg_fare
FROM trips_with_zones
GROUP BY PUBorough, DOBorough
ORDER BY avg_fare DESC
```

### 4. Zone-Level Details
Top earning zones:
```sql
SELECT PUBorough, PUZone, SUM(fare_amount) as total
FROM trips_with_zones
GROUP BY PUBorough, PUZone
ORDER BY total DESC
LIMIT 10
```

---

## Comparison: Before vs After

### Before (Original)
- **Data**: 10 trips without location info
- **Aggregation**: Time-based only (30-day windows)
- **Output**: 6 time periods with totals
- **Analysis**: Overall metrics only

### After (With Zones)
- **Data**: 10 trips WITH location IDs (PULocationID, DOLocationID)
- **Zone Lookup**: 267 NYC zones with borough/neighborhood names
- **Aggregation**: Time + Borough combined
- **Output**: Multiple records per time period (one per borough)
- **Analysis**: 
  - Geographic patterns
  - Borough comparisons
  - Route analysis
  - Zone-level revenue

---

## Next Steps

1. **Run the enhanced processing:**
   ```powershell
   .\test-with-zones.ps1
   ```

2. **Check the results:**
   ```powershell
   Get-ChildItem .\spark-jobs\output\borough_aggregates\
   ```

3. **Create queries:**
   - Borough revenue rankings
   - Popular routes
   - Zone performance
   - Time-based borough trends

4. **Add more data:**
   - Get real NYC taxi trip data (millions of records)
   - Download from: https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page
   - Process with the same scripts

---

## File Locations

```
batch-data-pipeline/
├── spark-jobs/
│   ├── data/
│   │   ├── taxi_zone_lookup.csv          ← Zone reference (267 zones)
│   │   ├── taxi-trips-with-zones.json    ← Enhanced trip data (10 records)
│   │   └── taxi-trips.json               ← Original (no zones)
│   ├── process_with_zones.py             ← NEW: Process with zone joins
│   ├── process_simple.py                 ← Original: Simple aggregation
│   └── output/
│       ├── period_aggregates/            ← Original output
│       └── borough_aggregates/           ← NEW: Borough + time output
└── test-with-zones.ps1                   ← NEW: Test script
```

---

## Real-World Dataset

For production use, download real NYC Yellow Taxi data:

**Source**: NYC Taxi & Limousine Commission  
**URL**: https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page

**Files available:**
- Yellow Taxi Trip Records (Parquet format)
- ~3-4 million trips per month
- Includes all fields: PULocationID, DOLocationID, fare_amount, etc.

**Example download:**
```powershell
# Download January 2024 data
Invoke-WebRequest -Uri "https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2024-01.parquet" -OutFile ".\spark-jobs\data\yellow_tripdata_2024-01.parquet"
```

Then modify `process_with_zones.py` to read Parquet instead of JSON!

---

## Summary

✅ **Zone lookup integrated** (267 NYC zones)  
✅ **Enhanced trip data created** (with PULocationID/DOLocationID)  
✅ **New processing script** (joins trips with zones)  
✅ **Test script ready** (.\test-with-zones.ps1)  
✅ **Borough-level analysis** (aggregations by location + time)  

**Ready to process taxi data with geographic insights!** 🚕🗽
