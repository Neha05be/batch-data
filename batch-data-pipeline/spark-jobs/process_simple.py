from pyspark.sql import SparkSession
from pyspark.sql.functions import col, window, sum, avg, to_timestamp
from pyspark.sql.types import StructType, StructField, TimestampType, DoubleType, IntegerType, StringType

# Create Spark Session
spark = SparkSession.builder \
    .appName("SimpleTaxiProcessing") \
    .getOrCreate()

print("=" * 80)
print("Starting Simple Taxi Processing Job (Reading from JSON files)")
print("=" * 80)

# Define schema for NYC Taxi Trip data
schema = StructType([
    StructField("VendorID", IntegerType(), True),
    StructField("tpep_pickup_datetime", StringType(), True),
    StructField("tpep_dropoff_datetime", StringType(), True),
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

# Read from JSON file (we'll mount data directory)
print("\n[1/4] Reading taxi trip data from /opt/spark-jobs/data/...")
df = spark.read.schema(schema).json("/opt/spark-jobs/data/taxi-trips.json")

print(f"Records read: {df.count()}")

# Convert string timestamp to proper timestamp
print("\n[2/4] Converting timestamps and cleaning data...")
df_clean = df.withColumn("tpep_pickup_datetime", to_timestamp(col("tpep_pickup_datetime"))) \
    .withColumn("tpep_dropoff_datetime", to_timestamp(col("tpep_dropoff_datetime"))) \
    .na.drop(subset=["tpep_pickup_datetime", "fare_amount"]) \
    .filter(col("fare_amount") > 0) \
    .filter(col("trip_distance") > 0)

print(f"Records after cleaning: {df_clean.count()}")

# Show sample data
print("\nSample cleaned data:")
df_clean.select("tpep_pickup_datetime", "fare_amount", "trip_distance", "passenger_count").show(5)

# Aggregate by 30-day periods (Spark has restrictions on window intervals)
print("\n[3/4] Aggregating data by 30-day periods...")
df_agg = df_clean.groupBy(window("tpep_pickup_datetime", "30 days")) \
    .agg(
        sum("fare_amount").alias("total_fare"),
        avg("trip_distance").alias("avg_distance"),
        avg("fare_amount").alias("avg_fare"),
        sum("passenger_count").alias("total_passengers"),
        avg("passenger_count").alias("avg_passengers")
    )

print(f"30-day aggregates created: {df_agg.count()} periods")

# Show aggregated results
print("\n30-Day Aggregates:")
df_agg.orderBy("window").show(truncate=False)

# Write results to Parquet (local for now)
print("\n[4/4] Writing aggregates to Parquet...")
df_agg.write.mode("overwrite").parquet("/opt/spark-jobs/output/period_aggregates")

print("\n" + "=" * 80)
print("Job completed successfully!")
print("=" * 80)
print(f"\nResults saved to: /opt/spark-jobs/output/period_aggregates")
print(f"Total periods processed: {df_agg.count()}")
print()

spark.stop()
