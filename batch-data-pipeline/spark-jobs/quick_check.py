from pyspark.sql import SparkSession
spark = SparkSession.builder.appName('QuickCheck').getOrCreate()
df = spark.read.parquet('/opt/spark-jobs/output/period_aggregates')
print('\n--- First 3 Periods ---')
df.select('window.start', 'window.end', 'total_fare', 'total_passengers').show(3, truncate=False)
print(f'\nTotal Periods: {df.count()}')
spark.stop()
