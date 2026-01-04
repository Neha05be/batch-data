# Batch Data Pipeline - Spark Job Documentation

## Overview

This directory contains Spark jobs for processing NYC taxi trip data in the batch data pipeline.

## Files

### 1. `process_aggregate.py`
Main Spark job that reads taxi trip data from Kafka, processes it, and aggregates by quarter.

**Features:**
- Reads data from Kafka topic `taxi-trips`
- Parses JSON taxi trip records
- Cleans and validates data
- Aggregates metrics by quarter (3-month windows)
- Saves results to Hive table as Parquet format

**Metrics Calculated:**
- Total fare per quarter
- Average trip distance
- Average fare amount
- Total passengers
- Average passengers per trip

### 2. `producer.py`
Python script to generate synthetic NYC taxi trip data and send to Kafka.

**Usage:**
```bash
# Generate 100 trips (default)
python producer.py

# Generate 500 trips
python producer.py 500
```

**Requirements:**
```bash
pip install kafka-python
```

## Running the Pipeline

### Option 1: Automated (Recommended)

Run the complete pipeline with one command:

```powershell
.\run-pipeline.ps1
```

This will:
1. Create Kafka topic
2. Install Python dependencies (optional)
3. Generate sample data
4. Process data with Spark
5. Show results

### Option 2: Manual Steps

#### Step 1: Create Kafka Topic
```bash
docker exec -it kafka kafka-topics --create \
  --topic taxi-trips \
  --bootstrap-server localhost:9092 \
  --partitions 3 \
  --replication-factor 1
```

#### Step 2: Generate Sample Data
```bash
# Install dependencies
pip install kafka-python

# Generate data
python spark-jobs/producer.py 100
```

#### Step 3: Submit Spark Job
```bash
docker exec -it spark-master spark-submit \
  --master spark://spark-master:7077 \
  --deploy-mode client \
  --conf "spark.executor.memory=1g" \
  --conf "spark.driver.memory=1g" \
  --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0 \
  /opt/spark-jobs/process_aggregate.py
```

#### Step 4: Query Results
```bash
# Connect to Hive
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000

# In Beeline
SELECT * FROM default.quarterly_taxi_aggregates;
```

## Data Schema

### Input (Kafka Messages)

```json
{
  "VendorID": 1,
  "tpep_pickup_datetime": "2024-01-15T08:30:00",
  "tpep_dropoff_datetime": "2024-01-15T09:00:00",
  "passenger_count": 2,
  "trip_distance": 5.2,
  "fare_amount": 18.50,
  "extra": 0.50,
  "mta_tax": 0.50,
  "tip_amount": 3.70,
  "tolls_amount": 2.00,
  "total_amount": 25.20,
  "payment_type": 1,
  "trip_type": 1,
  "congestion_surcharge": 2.50
}
```

### Output (Hive Table)

Table: `default.quarterly_taxi_aggregates`

| Column | Type | Description |
|--------|------|-------------|
| window | struct | Time window (start, end) |
| total_fare | double | Sum of all fares in quarter |
| avg_distance | double | Average trip distance in miles |
| avg_fare | double | Average fare amount |
| total_passengers | long | Total passengers in quarter |
| avg_passengers | double | Average passengers per trip |

## Customization

### Modify Aggregation Window

Change the window duration in `process_aggregate.py`:

```python
# Current: Quarterly (3 months)
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "3 months"))

# Monthly
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "1 month"))

# Weekly
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "1 week"))
```

### Add More Metrics

Add additional aggregations:

```python
from pyspark.sql.functions import max, min, count

df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "3 months")) \
    .agg(
        sum("fare_amount").alias("total_fare"),
        avg("trip_distance").alias("avg_distance"),
        max("fare_amount").alias("max_fare"),
        min("fare_amount").alias("min_fare"),
        count("*").alias("trip_count")
    )
```

### Use Different Data Source

Instead of Kafka, read from HDFS:

```python
# Read from HDFS
df = spark.read.json("hdfs://hadoop-namenode:9000/user/data/taxi-trips/*.json")
```

## Troubleshooting

### Issue: Kafka Package Not Found

**Error:** `java.lang.ClassNotFoundException: org.apache.spark.sql.kafka010.KafkaSourceProvider`

**Solution:** Add Kafka package when submitting:
```bash
--packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0
```

### Issue: Hive Table Not Found

**Error:** `Table or view not found: quarterly_taxi_aggregates`

**Solution:** Run the Spark job first to create the table, or create it manually:
```sql
CREATE TABLE IF NOT EXISTS default.quarterly_taxi_aggregates (
  window STRUCT<start: TIMESTAMP, end: TIMESTAMP>,
  total_fare DOUBLE,
  avg_distance DOUBLE,
  avg_fare DOUBLE,
  total_passengers BIGINT,
  avg_passengers DOUBLE
)
STORED AS PARQUET;
```

### Issue: Out of Memory

**Error:** `java.lang.OutOfMemoryError: Java heap space`

**Solution:** Increase executor memory:
```bash
--conf "spark.executor.memory=2g" \
--conf "spark.driver.memory=2g"
```

## Performance Tips

1. **Partition Data:** Partition Kafka topic by key for better parallelism
2. **Adjust Parallelism:** Set `spark.default.parallelism` based on cluster size
3. **Cache Intermediate Results:** Use `.cache()` for reused DataFrames
4. **Optimize Shuffle:** Configure `spark.sql.shuffle.partitions`

## Monitoring

- **Spark UI:** http://localhost:8080
- **HDFS UI:** http://localhost:9870
- **Kafka Topics:** 
  ```bash
  docker exec -it kafka kafka-topics --list --bootstrap-server localhost:9092
  ```

## Example Workflow

```bash
# 1. Generate 1000 taxi trips
python spark-jobs/producer.py 1000

# 2. Process with Spark
docker exec -it spark-master spark-submit \
  --master spark://spark-master:7077 \
  --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0 \
  /opt/spark-jobs/process_aggregate.py

# 3. Query results
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000 \
  -e "SELECT * FROM default.quarterly_taxi_aggregates ORDER BY window;"
```

## Additional Resources

- [Apache Spark SQL Guide](https://spark.apache.org/docs/latest/sql-programming-guide.html)
- [Kafka Integration](https://spark.apache.org/docs/latest/structured-streaming-kafka-integration.html)
- [Hive Integration](https://spark.apache.org/docs/latest/sql-data-sources-hive-tables.html)
