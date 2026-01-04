# Quick Test - Send Sample Data and Process with Spark

Write-Host "`n🚀 Quick Pipeline Test`n" -ForegroundColor Cyan

# Step 1: Create sample JSON messages
Write-Host "[1/3] Creating sample taxi trip messages..." -ForegroundColor Green

$sampleData = @'
{"VendorID":1,"tpep_pickup_datetime":"2024-01-15T08:30:00","tpep_dropoff_datetime":"2024-01-15T09:00:00","passenger_count":2,"trip_distance":5.2,"fare_amount":18.50,"extra":0.5,"mta_tax":0.5,"tip_amount":3.70,"tolls_amount":2.00,"total_amount":25.20,"payment_type":1,"trip_type":1,"congestion_surcharge":2.5}
{"VendorID":2,"tpep_pickup_datetime":"2024-02-20T14:15:00","tpep_dropoff_datetime":"2024-02-20T14:45:00","passenger_count":1,"trip_distance":3.8,"fare_amount":15.00,"extra":0.0,"mta_tax":0.5,"tip_amount":3.00,"tolls_amount":0.00,"total_amount":18.50,"payment_type":1,"trip_type":1,"congestion_surcharge":2.5}
{"VendorID":1,"tpep_pickup_datetime":"2024-03-10T16:45:00","tpep_dropoff_datetime":"2024-03-10T17:15:00","passenger_count":3,"trip_distance":7.5,"fare_amount":25.00,"extra":0.0,"mta_tax":0.5,"tip_amount":5.00,"tolls_amount":3.50,"total_amount":34.00,"payment_type":1,"trip_type":1,"congestion_surcharge":2.5}
{"VendorID":2,"tpep_pickup_datetime":"2024-04-05T10:00:00","tpep_dropoff_datetime":"2024-04-05T10:30:00","passenger_count":1,"trip_distance":4.2,"fare_amount":16.50,"extra":0.0,"mta_tax":0.5,"tip_amount":3.30,"tolls_amount":0.00,"total_amount":20.30,"payment_type":1,"trip_type":1,"congestion_surcharge":2.5}
{"VendorID":1,"tpep_pickup_datetime":"2024-05-22T19:30:00","tpep_dropoff_datetime":"2024-05-22T20:00:00","passenger_count":2,"trip_distance":6.0,"fare_amount":20.00,"extra":0.5,"mta_tax":0.5,"tip_amount":4.00,"tolls_amount":1.50,"total_amount":26.50,"payment_type":1,"trip_type":1,"congestion_surcharge":0.0}
'@

$sampleData | Out-File -FilePath "sample-trips.txt" -Encoding UTF8
Write-Host "✓ Created 5 sample trips" -ForegroundColor Green

# Step 2: Send to Kafka
Write-Host "`n[2/3] Sending messages to Kafka topic 'taxi-trips'..." -ForegroundColor Green
Get-Content "sample-trips.txt" | docker exec -i kafka kafka-console-producer --topic taxi-trips --bootstrap-server localhost:9092

Write-Host "✓ Messages sent to Kafka" -ForegroundColor Green

# Verify
Write-Host "`nVerifying messages in Kafka..." -ForegroundColor Yellow
docker exec kafka kafka-console-consumer --topic taxi-trips --bootstrap-server localhost:9092 --from-beginning --max-messages 5 --timeout-ms 5000

# Step 3: Run Spark Job
Write-Host "`n[3/3] Running Spark job to process data..." -ForegroundColor Green
Write-Host "This will take a moment...`n" -ForegroundColor Yellow

docker exec spark-master /opt/spark/bin/spark-submit `
    --master spark://spark-master:7077 `
    --deploy-mode client `
    --conf "spark.executor.memory=1g" `
    --conf "spark.driver.memory=1g" `
    --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0 `
    /opt/spark-jobs/process_aggregate.py

# Clean up
Remove-Item "sample-trips.txt" -ErrorAction SilentlyContinue

Write-Host "`n✅ Pipeline test complete!" -ForegroundColor Green
Write-Host "`nTo query results:" -ForegroundColor Yellow
Write-Host "  docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000" -ForegroundColor White
Write-Host "  Then: SELECT * FROM default.quarterly_taxi_aggregates;" -ForegroundColor Gray
Write-Host ""
