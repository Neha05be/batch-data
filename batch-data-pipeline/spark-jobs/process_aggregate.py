from pyspark.sql import SparkSession
from pyspark.sql.functions import col, from_json, window, sum, avg
from pyspark.sql.types import StructType, StructField, TimestampType, DoubleType, IntegerType, StringType

# Create Spark Session with Hive support
spark = SparkSession.builder \
    .appName("BatchTaxiProcessing") \
    .config("spark.hadoop.hive.metastore.uris", "thrift://hive-metastore:9083") \
    .enableHiveSupport() \
    .getOrCreate()

print("=" * 80)
print("Starting Batch Taxi Processing Job")
print("=" * 80)

# Read from Kafka
print("\n[1/5] Reading data from Kafka topic 'taxi-trips'...")
df = spark.read.format("kafka") \
    .option("kafka.bootstrap.servers", "kafka:9092") \
    .option("subscribe", "taxi-trips") \
    .option("kafka.security.protocol", "SSL") \
    .option("kafka.ssl.truststore.location", "/etc/kafka/secrets/kafka.truststore.jks") \
    .option("kafka.ssl.truststore.password", "password") \
    .load()

print(f"Records read from Kafka: {df.count()}")

# Parse JSON (adapt schema to taxi data)
print("\n[2/5] Parsing JSON data...")
df = df.selectExpr("CAST(value AS STRING) as json")

# Define schema for NYC Taxi Trip data
schema = StructType([
    StructField("VendorID", IntegerType(), True),
    StructField("tpep_pickup_datetime", TimestampType(), True),
    StructField("tpep_dropoff_datetime", TimestampType(), True),
    StructField("passenger_count", IntegerType(), True),
    StructField("trip_distance", DoubleType(), True),
    StructField("fare_amount", DoubleType(), True),
    StructField("extra", DoubleType(), True),
    StructField("mta_tax", DoubleType(), True),
    StructField("tip_amount", DoubleType(), True),
    StructField("tolls_amount", DoubleType(), True),
    StructField("total_amount", DoubleType(), True),
    StructField("payment_type", IntegerType(), True),
    StructField("trip_type", IntegerType(), True),
    StructField("congestion_surcharge", DoubleType(), True)
])

df_parsed = df.select(from_json(col("json"), schema).alias("data")).select("data.*")

# Preprocess and clean data
print("\n[3/5] Cleaning and preprocessing data...")
df_clean = df_parsed.na.drop(subset=["tpep_pickup_datetime", "fare_amount"]) \
    .withColumn("fare_amount", col("fare_amount").cast("double")) \
    .withColumn("trip_distance", col("trip_distance").cast("double")) \
    .filter(col("fare_amount") > 0) \
    .filter(col("trip_distance") > 0)

print(f"Records after cleaning: {df_clean.count()}")

# Show sample data
print("\nSample cleaned data:")
df_clean.select("tpep_pickup_datetime", "fare_amount", "trip_distance", "passenger_count").show(5)

# Aggregate quarterly
print("\n[4/5] Aggregating data by quarter...")
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "3 months")) \
    .agg(
        sum("fare_amount").alias("total_fare"),
        avg("trip_distance").alias("avg_distance"),
        avg("fare_amount").alias("avg_fare"),
        sum("passenger_count").alias("total_passengers"),
        avg("passenger_count").alias("avg_passengers")
    )

print(f"Quarterly aggregates created: {df_agg.count()} quarters")

# Show aggregated results
print("\nQuarterly Aggregates:")
df_agg.orderBy("window").show(truncate=False)

# Write to Hive Parquet table
print("\n[5/5] Writing aggregates to Hive table 'default.quarterly_taxi_aggregates'...")
df_agg.write.mode("overwrite").format("parquet").saveAsTable("default.quarterly_taxi_aggregates")

print("\n" + "=" * 80)
print("✓ Job completed successfully!")
print("=" * 80)
print(f"\nResults saved to Hive table: default.quarterly_taxi_aggregates")
print(f"Total quarters processed: {df_agg.count()}")
print("\nYou can query the results using:")
print("  docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000")
print("  Then run: SELECT * FROM default.quarterly_taxi_aggregates;")
print()

spark.stop()
