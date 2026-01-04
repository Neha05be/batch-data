# 🚀 Batch Data Pipeline - Complete Setup Guide

## ✅ What's Been Created

Your complete batch data pipeline is now set up with:

### Infrastructure (Docker Containers)
- ✅ **Kafka** + Zookeeper (message broker)
- ✅ **Hadoop HDFS** (distributed storage)
- ✅ **Spark** cluster (data processing)
- ✅ **Hive** (data warehouse)
- ✅ **PostgreSQL** (metadata storage)

### Data Processing Jobs
- ✅ **process_aggregate.py** - Spark job for batch processing
- ✅ **producer.py** - Sample data generator
- ✅ **run-pipeline.ps1** - Automated workflow script

### Kafka Topics
- ✅ **taxi-trips** (3 partitions, replication factor 1)

## 🎯 Quick Start - Run the Complete Pipeline

### Option 1: Automated (Easiest)

```powershell
.\run-pipeline.ps1
```

This single command will:
1. Create Kafka topic ✓ (already done)
2. Optionally install Python dependencies
3. Generate sample taxi trip data
4. Process data with Spark
5. Save results to Hive

### Option 2: Step by Step

#### Step 1: Install Python Dependencies

```powershell
pip install kafka-python
```

#### Step 2: Generate Sample Data

```powershell
# Generate 100 sample taxi trips
python .\spark-jobs\producer.py 100

# Or generate more
python .\spark-jobs\producer.py 500
```

#### Step 3: Run Spark Processing Job

```powershell
docker exec -it spark-master spark-submit `
  --master spark://spark-master:7077 `
  --deploy-mode client `
  --conf "spark.executor.memory=1g" `
  --conf "spark.driver.memory=1g" `
  --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0 `
  /opt/spark-jobs/process_aggregate.py
```

#### Step 4: Query Results in Hive

```powershell
# Connect to Hive
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000

# Then run SQL queries:
# SHOW TABLES;
# SELECT * FROM default.quarterly_taxi_aggregates;
```

## 📊 What the Pipeline Does

### Data Flow

```
1. producer.py              → Generates synthetic taxi trip data
2. Kafka (taxi-trips topic) → Stores messages temporarily
3. Spark Job                → Reads, processes, aggregates data
4. Hive Table               → Stores quarterly aggregates as Parquet
5. HDFS                     → Persistent storage for data files
```

### Sample Data Structure

**Input (Kafka message):**
```json
{
  "VendorID": 1,
  "tpep_pickup_datetime": "2024-01-15T08:30:00",
  "passenger_count": 2,
  "trip_distance": 5.2,
  "fare_amount": 18.50,
  "total_amount": 25.20
}
```

**Output (Hive table):**
| Window Start | Window End | Total Fare | Avg Distance | Avg Passengers |
|--------------|------------|------------|--------------|----------------|
| 2024-01-01   | 2024-03-31 | $125,450   | 4.2 miles    | 1.8            |
| 2024-04-01   | 2024-06-30 | $132,890   | 4.5 miles    | 1.9            |

## 🌐 Access Points

| Service | URL/Command | Purpose |
|---------|-------------|---------|
| **Spark UI** | http://localhost:8080 | Monitor Spark jobs |
| **HDFS UI** | http://localhost:9870 | View HDFS storage |
| **Hive Beeline** | `docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000` | Query data |
| **Kafka Topics** | `docker exec kafka kafka-topics --list --bootstrap-server localhost:9092` | List topics |

## 📝 Common Commands

### Kafka Operations

```powershell
# List all topics
docker exec kafka kafka-topics --list --bootstrap-server localhost:9092

# View messages in topic
docker exec kafka kafka-console-consumer --topic taxi-trips --bootstrap-server localhost:9092 --from-beginning --max-messages 10

# Delete topic (if needed)
docker exec kafka kafka-topics --delete --topic taxi-trips --bootstrap-server localhost:9092
```

### HDFS Operations

```powershell
# List HDFS directories
docker exec hadoop-namenode hdfs dfs -ls /

# View Hive warehouse
docker exec hadoop-namenode hdfs dfs -ls /user/hive/warehouse

# Check HDFS usage
docker exec hadoop-namenode hdfs dfs -df -h
```

### Spark Operations

```powershell
# List running Spark applications
docker exec spark-master curl http://localhost:8080/json/

# View Spark logs
docker logs spark-master
docker logs spark-worker
```

### Hive Operations

```powershell
# Connect to Hive
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000

# Run query from command line
docker exec hive-server beeline -u jdbc:hive2://localhost:10000 -e "SHOW TABLES;"

# Describe table
docker exec hive-server beeline -u jdbc:hive2://localhost:10000 -e "DESCRIBE default.quarterly_taxi_aggregates;"
```

## 🔧 Customization

### Change Aggregation Period

Edit `spark-jobs/process_aggregate.py`:

```python
# Quarterly (current)
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "3 months"))

# Monthly
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "1 month"))

# Daily
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "1 day"))
```

### Add More Metrics

```python
from pyspark.sql.functions import max, min, count

df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "3 months")) \
    .agg(
        sum("fare_amount").alias("total_fare"),
        avg("trip_distance").alias("avg_distance"),
        max("fare_amount").alias("max_fare"),
        min("trip_distance").alias("min_distance"),
        count("*").alias("total_trips")
    )
```

### Scale Spark Workers

```powershell
# Scale to 3 workers
docker-compose up -d --scale spark-worker=3

# View workers in Spark UI
Start-Process http://localhost:8080
```

## 🐛 Troubleshooting

### Issue: Python Dependencies Missing

**Error:** `ModuleNotFoundError: No module named 'kafka'`

**Solution:**
```powershell
pip install kafka-python
```

### Issue: Kafka Connection Refused

**Error:** `Connection to node -1 could not be established`

**Solution:**
```powershell
# Check if Kafka is running
docker ps | Select-String "kafka"

# Restart Kafka if needed
docker-compose restart kafka zookeeper
```

### Issue: Spark Job Fails

**Error:** `java.lang.ClassNotFoundException: org.apache.spark.sql.kafka010.KafkaSourceProvider`

**Solution:** Ensure you include the Kafka package:
```powershell
--packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0
```

### Issue: Out of Memory

**Error:** `java.lang.OutOfMemoryError`

**Solution:** Increase memory allocation:
```powershell
--conf "spark.executor.memory=2g" \
--conf "spark.driver.memory=2g"
```

## 📚 Project Structure

```
batch-data-pipeline/
├── docker-compose.yml          # Container orchestration
├── setup.ps1                   # Initial setup script
├── run-pipeline.ps1            # Complete pipeline workflow ⭐
├── STATUS.md                   # System status and info
├── COMMANDS.md                 # Quick reference commands
├── README.md                   # This file
├── kafka-secrets/              # SSL certificates
│   ├── kafka.keystore.jks
│   ├── kafka.truststore.jks
│   └── client.keystore.jks
├── hadoop-conf/                # Hadoop configuration
│   └── core-site.xml
└── spark-jobs/                 # Spark processing jobs ⭐
    ├── process_aggregate.py    # Main Spark job
    ├── producer.py             # Data generator
    └── README.md               # Job documentation
```

## 🎓 Learning Resources

- **Spark SQL**: https://spark.apache.org/docs/latest/sql-programming-guide.html
- **Kafka**: https://kafka.apache.org/documentation/
- **Hive**: https://hive.apache.org/
- **HDFS**: https://hadoop.apache.org/docs/current/hadoop-project-dist/hadoop-hdfs/HdfsDesign.html

## ✨ Next Steps

1. **Run the pipeline:**
   ```powershell
   .\run-pipeline.ps1
   ```

2. **View results:**
   - Open Spark UI: http://localhost:8080
   - Open HDFS UI: http://localhost:9870

3. **Query processed data:**
   ```powershell
   docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000
   ```

4. **Experiment:**
   - Modify aggregation logic in `process_aggregate.py`
   - Generate more data with `producer.py`
   - Add new metrics and visualizations

---

**Need Help?** Check:
- `STATUS.md` - System status and access URLs
- `COMMANDS.md` - Quick reference commands
- `spark-jobs/README.md` - Detailed job documentation
- `TROUBLESHOOTING.md` - Common issues and solutions
