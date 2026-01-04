from pyspark.sql import SparkSession

# Create Spark Session with Hive support
spark = SparkSession.builder \
    .appName("QueryTaxiAggregates") \
    .enableHiveSupport() \
    .getOrCreate()

print("=" * 80)
print("Querying Taxi Trip Aggregates")
print("=" * 80)

# Read the Parquet data directly
print("\n[1] Reading aggregated data from Parquet...")
df = spark.read.parquet("/opt/spark-jobs/output/period_aggregates")

print(f"Total records: {df.count()}")
print("\n[2] Schema:")
df.printSchema()

print("\n[3] All aggregated periods:")
df.orderBy("window.start").show(truncate=False)

print("\n[4] Summary Statistics:")
df.select("total_fare", "avg_distance", "avg_fare").describe().show()

print("\n[5] Highest revenue period:")
df.orderBy(df.total_fare.desc()).select("window", "total_fare", "total_passengers").show(1, truncate=False)

print("\n[6] Period with longest average trip:")
df.orderBy(df.avg_distance.desc()).select("window", "avg_distance", "avg_fare").show(1, truncate=False)

# Create temporary view for SQL queries
df.createOrReplaceTempView("taxi_aggregates")

print("\n[7] SQL Query - Top 3 periods by revenue:")
spark.sql("""
    SELECT 
        window.start as period_start,
        window.end as period_end,
        total_fare,
        total_passengers,
        ROUND(total_fare / total_passengers, 2) as fare_per_passenger
    FROM taxi_aggregates
    ORDER BY total_fare DESC
    LIMIT 3
""").show(truncate=False)

print("\n[8] SQL Query - Average metrics across all periods:")
spark.sql("""
    SELECT 
        COUNT(*) as total_periods,
        ROUND(AVG(total_fare), 2) as avg_period_revenue,
        ROUND(AVG(avg_distance), 2) as avg_trip_distance,
        ROUND(AVG(avg_fare), 2) as avg_trip_fare,
        SUM(total_passengers) as total_passengers_overall
    FROM taxi_aggregates
""").show(truncate=False)

print("\n" + "=" * 80)
print("Query completed successfully!")
print("=" * 80)

spark.stop()
