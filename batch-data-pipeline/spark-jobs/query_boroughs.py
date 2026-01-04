"""
Query Borough Aggregates - View Results by Borough and Time Period
"""

from pyspark.sql import SparkSession
from pyspark.sql.functions import col, round as _round

# Initialize Spark
spark = SparkSession.builder \
    .appName("Query Borough Aggregates") \
    .enableHiveSupport() \
    .getOrCreate()

print("\n" + "="*70)
print("NYC TAXI BOROUGH AGGREGATES ANALYSIS")
print("="*70)

# Read the borough aggregates
print("\n📊 Reading borough aggregate data...")
df = spark.read.parquet("/opt/spark-jobs/output/borough_aggregates")

print(f"✓ Loaded {df.count()} aggregated records")

# Show schema
print("\n📋 Data Schema:")
df.printSchema()

# Create temporary view for SQL queries
df.createOrReplaceTempView("borough_agg")

# Query 1: All records with formatted output
print("\n" + "="*70)
print("1️⃣  ALL BOROUGH AGGREGATES (Sorted by Period & Borough)")
print("="*70)
df.select(
    col("window.start").alias("period_start"),
    col("window.end").alias("period_end"),
    "PUBorough",
    _round("total_fare", 2).alias("total_fare"),
    _round("avg_distance", 2).alias("avg_distance"),
    _round("avg_fare", 2).alias("avg_fare"),
    "total_passengers",
    _round("avg_passengers", 2).alias("avg_passengers"),
    "trip_count"
).orderBy("period_start", "PUBorough").show(50, truncate=False)

# Query 2: Total by Borough (all time periods combined)
print("\n" + "="*70)
print("2️⃣  TOTAL REVENUE BY BOROUGH (All Time Periods)")
print("="*70)
spark.sql("""
    SELECT 
        PUBorough,
        SUM(trip_count) as total_trips,
        ROUND(SUM(total_fare), 2) as total_revenue,
        ROUND(AVG(avg_fare), 2) as avg_fare_per_period,
        ROUND(AVG(avg_distance), 2) as avg_distance_per_period,
        SUM(total_passengers) as total_passengers
    FROM borough_agg
    GROUP BY PUBorough
    ORDER BY total_revenue DESC
""").show(truncate=False)

# Query 3: Best performing period per borough
print("\n" + "="*70)
print("3️⃣  HIGHEST REVENUE PERIOD FOR EACH BOROUGH")
print("="*70)
spark.sql("""
    WITH ranked AS (
        SELECT 
            PUBorough,
            window.start as period_start,
            window.end as period_end,
            total_fare,
            trip_count,
            ROUND(total_fare / trip_count, 2) as fare_per_trip,
            ROW_NUMBER() OVER (PARTITION BY PUBorough ORDER BY total_fare DESC) as rank
        FROM borough_agg
    )
    SELECT 
        PUBorough,
        period_start,
        period_end,
        total_fare,
        trip_count,
        fare_per_trip
    FROM ranked
    WHERE rank = 1
    ORDER BY total_fare DESC
""").show(truncate=False)

# Query 4: Period comparison across boroughs
print("\n" + "="*70)
print("4️⃣  BOROUGH COMPARISON BY TIME PERIOD")
print("="*70)
spark.sql("""
    SELECT 
        window.start as period,
        COUNT(DISTINCT PUBorough) as boroughs_active,
        SUM(trip_count) as total_trips,
        ROUND(SUM(total_fare), 2) as period_revenue,
        ROUND(AVG(avg_fare), 2) as avg_fare,
        STRING_AGG(CONCAT(PUBorough, ' ($', ROUND(total_fare, 2), ')'), ', ') as borough_breakdown
    FROM borough_agg
    GROUP BY window.start, window.end
    ORDER BY period
""").show(truncate=False)

# Query 5: Trip volume analysis
print("\n" + "="*70)
print("5️⃣  TRIP VOLUME BY BOROUGH")
print("="*70)
spark.sql("""
    SELECT 
        PUBorough,
        SUM(trip_count) as total_trips,
        ROUND(AVG(trip_count), 2) as avg_trips_per_period,
        MIN(trip_count) as min_trips_period,
        MAX(trip_count) as max_trips_period,
        ROUND(SUM(total_passengers) * 1.0 / SUM(trip_count), 2) as avg_passengers_per_trip
    FROM borough_agg
    GROUP BY PUBorough
    ORDER BY total_trips DESC
""").show(truncate=False)

# Query 6: Distance analysis by borough
print("\n" + "="*70)
print("6️⃣  DISTANCE METRICS BY BOROUGH")
print("="*70)
spark.sql("""
    SELECT 
        PUBorough,
        ROUND(MIN(avg_distance), 2) as shortest_avg_trip,
        ROUND(MAX(avg_distance), 2) as longest_avg_trip,
        ROUND(AVG(avg_distance), 2) as overall_avg_distance,
        ROUND(AVG(avg_fare / avg_distance), 2) as avg_fare_per_mile
    FROM borough_agg
    WHERE avg_distance > 0
    GROUP BY PUBorough
    ORDER BY overall_avg_distance DESC
""").show(truncate=False)

# Query 7: Revenue efficiency
print("\n" + "="*70)
print("7️⃣  REVENUE EFFICIENCY METRICS")
print("="*70)
spark.sql("""
    SELECT 
        PUBorough,
        SUM(trip_count) as trips,
        ROUND(SUM(total_fare), 2) as revenue,
        ROUND(SUM(total_fare) / SUM(trip_count), 2) as revenue_per_trip,
        ROUND(SUM(total_fare) / SUM(total_passengers), 2) as revenue_per_passenger,
        ROUND(SUM(avg_distance * trip_count) / SUM(trip_count), 2) as weighted_avg_distance
    FROM borough_agg
    GROUP BY PUBorough
    ORDER BY revenue_per_trip DESC
""").show(truncate=False)

# Query 8: Overall summary
print("\n" + "="*70)
print("8️⃣  OVERALL SUMMARY STATISTICS")
print("="*70)
spark.sql("""
    SELECT 
        COUNT(DISTINCT PUBorough) as unique_boroughs,
        COUNT(*) as total_period_borough_combinations,
        SUM(trip_count) as total_trips_all,
        ROUND(SUM(total_fare), 2) as total_revenue_all,
        ROUND(AVG(avg_fare), 2) as avg_fare_across_all,
        ROUND(AVG(avg_distance), 2) as avg_distance_across_all,
        SUM(total_passengers) as total_passengers_all,
        ROUND(SUM(total_fare) / SUM(trip_count), 2) as overall_revenue_per_trip
    FROM borough_agg
""").show(truncate=False)

print("\n" + "="*70)
print("✅ ANALYSIS COMPLETE!")
print("="*70)
print("\n📂 Data Location: /opt/spark-jobs/output/borough_aggregates/")
print("📊 Total Records Analyzed:", df.count())
print("\n🎯 Key Insights Available:")
print("   • Revenue by borough and time period")
print("   • Trip volume patterns")
print("   • Distance and fare efficiency")
print("   • Best performing periods per borough")
print("\n")

spark.stop()
