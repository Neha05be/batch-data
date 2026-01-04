-- Create database if not exists
CREATE DATABASE IF NOT EXISTS taxi_analytics;

-- Use the database
USE taxi_analytics;

-- Create external table for the aggregated taxi data
CREATE EXTERNAL TABLE IF NOT EXISTS period_taxi_aggregates (
    window_start TIMESTAMP,
    window_end TIMESTAMP,
    total_fare DOUBLE,
    avg_distance DOUBLE,
    avg_fare DOUBLE,
    total_passengers BIGINT,
    avg_passengers DOUBLE
)
STORED AS PARQUET
LOCATION '/opt/spark-jobs/output/period_aggregates';

-- Show tables
SHOW TABLES;

-- Query the data
SELECT * FROM period_taxi_aggregates ORDER BY window_start LIMIT 10;
