"""
Enhanced NYC Taxi Data Processing with Zone Lookup
Joins taxi trip data with NYC borough/zone information
"""

from pyspark.sql import SparkSession
from pyspark.sql.functions import (
    col, window, sum as _sum, avg as _avg, count, round as _round
)
from pyspark.sql.types import (
    StructType, StructField, StringType, IntegerType, 
    DoubleType, TimestampType
)

# Initialize Spark with Hive support
spark = SparkSession.builder \
    .appName("NYC Taxi with Zone Lookup") \
    .enableHiveSupport() \
    .getOrCreate()

print("\n" + "="*60)
print("NYC Taxi Data Processing with Zone Information")
print("="*60)

# Define schema for taxi trip data (with location IDs)
taxi_schema = StructType([
    StructField("VendorID", IntegerType(), True),
    StructField("tpep_pickup_datetime", TimestampType(), True),
    StructField("tpep_dropoff_datetime", TimestampType(), True),
    StructField("passenger_count", IntegerType(), True),
    StructField("trip_distance", DoubleType(), True),
    StructField("PULocationID", IntegerType(), True),  # Pickup location
    StructField("DOLocationID", IntegerType(), True),  # Dropoff location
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

# Read taxi trip data
print("\n1. Reading taxi trip data...")
trips_df = spark.read.json(
    "/opt/spark-jobs/data/taxi-trips-with-zones.json",
    schema=taxi_schema
)
print(f"   Loaded {trips_df.count()} trip records")

# Read zone lookup data
print("\n2. Reading NYC taxi zone lookup...")
zones_df = spark.read.csv(
    "/opt/spark-jobs/data/taxi_zone_lookup.csv",
    header=True,
    inferSchema=True
)
print(f"   Loaded {zones_df.count()} zone records")
zones_df.show(5)

# Join trips with pickup zones
print("\n3. Joining trip data with zone information...")
trips_with_zones = trips_df \
    .join(
        zones_df.select(
            col("LocationID").alias("PULocationID"),
            col("Borough").alias("PUBorough"),
            col("Zone").alias("PUZone"),
            col("service_zone").alias("PUServiceZone")
        ),
        on="PULocationID",
        how="left"
    ) \
    .join(
        zones_df.select(
            col("LocationID").alias("DOLocationID"),
            col("Borough").alias("DOBorough"),
            col("Zone").alias("DOZone"),
            col("service_zone").alias("DOServiceZone")
        ),
        on="DOLocationID",
        how="left"
    )

print("\n4. Sample trips with zone information:")
trips_with_zones.select(
    "tpep_pickup_datetime",
    "PUBorough",
    "PUZone",
    "DOBorough", 
    "DOZone",
    "fare_amount",
    "trip_distance"
).show(5, truncate=False)

# Aggregate by time period AND borough
print("\n5. Aggregating by time period and pickup borough...")
aggregated = trips_with_zones \
    .filter(
        (col("fare_amount") > 0) &
        (col("trip_distance") > 0) &
        col("tpep_pickup_datetime").isNotNull() &
        col("PUBorough").isNotNull()
    ) \
    .groupBy(
        window("tpep_pickup_datetime", "30 days"),
        "PUBorough"
    ) \
    .agg(
        _sum("fare_amount").alias("total_fare"),
        _avg("trip_distance").alias("avg_distance"),
        _avg("fare_amount").alias("avg_fare"),
        _sum("passenger_count").alias("total_passengers"),
        _avg("passenger_count").alias("avg_passengers"),
        count("*").alias("trip_count")
    ) \
    .orderBy("window", "PUBorough")

print(f"\n   Created {aggregated.count()} aggregated records")
aggregated.show(10, truncate=False)

# Save aggregated data with borough information
print("\n6. Saving aggregated data by borough...")
output_path = "/opt/spark-jobs/output/borough_aggregates"
aggregated.write.mode("overwrite").parquet(output_path)
print(f"   ✓ Saved to {output_path}")

# Borough-level statistics
print("\n7. Borough-level Statistics:")
borough_stats = trips_with_zones \
    .filter(col("PUBorough").isNotNull()) \
    .groupBy("PUBorough") \
    .agg(
        count("*").alias("total_trips"),
        _round(_sum("fare_amount"), 2).alias("total_revenue"),
        _round(_avg("fare_amount"), 2).alias("avg_fare"),
        _round(_avg("trip_distance"), 2).alias("avg_distance"),
        _sum("passenger_count").alias("total_passengers")
    ) \
    .orderBy(col("total_revenue").desc())

borough_stats.show(truncate=False)

# Top pickup zones
print("\n8. Top 10 Pickup Zones by Revenue:")
zone_revenue = trips_with_zones \
    .filter(col("PUZone").isNotNull()) \
    .groupBy("PUBorough", "PUZone") \
    .agg(
        count("*").alias("trip_count"),
        _round(_sum("fare_amount"), 2).alias("total_revenue"),
        _round(_avg("fare_amount"), 2).alias("avg_fare")
    ) \
    .orderBy(col("total_revenue").desc()) \
    .limit(10)

zone_revenue.show(truncate=False)

# Most common routes (borough to borough)
print("\n9. Most Common Borough-to-Borough Routes:")
routes = trips_with_zones \
    .filter(
        col("PUBorough").isNotNull() & 
        col("DOBorough").isNotNull()
    ) \
    .groupBy("PUBorough", "DOBorough") \
    .agg(
        count("*").alias("trip_count"),
        _round(_avg("fare_amount"), 2).alias("avg_fare"),
        _round(_avg("trip_distance"), 2).alias("avg_distance")
    ) \
    .orderBy(col("trip_count").desc()) \
    .limit(10)

routes.show(truncate=False)

print("\n" + "="*60)
print("Processing Complete!")
print("="*60)
print("\nOutputs:")
print("  1. Time + Borough aggregates: /opt/spark-jobs/output/borough_aggregates/")
print("  2. Borough statistics shown above")
print("  3. Top zones by revenue")
print("  4. Common routes between boroughs")
print("\n")

spark.stop()
