# Batch Data Pipeline - Complete Workflow Script
# This script sets up and runs the complete data pipeline

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  BATCH DATA PIPELINE - WORKFLOW" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# Step 1: Create Kafka Topic
Write-Host "[Step 1/5] Creating Kafka topic 'taxi-trips'..." -ForegroundColor Green
docker exec -it kafka kafka-topics --create --if-not-exists --topic taxi-trips --bootstrap-server localhost:9092 --partitions 3 --replication-factor 1

Write-Host "`nVerifying topic creation..." -ForegroundColor Yellow
docker exec -it kafka kafka-topics --describe --topic taxi-trips --bootstrap-server localhost:9092

# Step 2: Install Python dependencies (if running producer locally)
Write-Host "`n[Step 2/5] Setting up Python environment for data producer..." -ForegroundColor Green
Write-Host "Note: This requires Python and pip to be installed on your system" -ForegroundColor Yellow

$installDeps = Read-Host "`nDo you want to install Python dependencies now? (y/n)"
if ($installDeps -eq 'y') {
    pip install kafka-python
}

# Step 3: Generate and send sample data
Write-Host "`n[Step 3/5] Ready to generate sample taxi trip data" -ForegroundColor Green
$numTrips = Read-Host "How many sample trips to generate? (default: 100)"
if ([string]::IsNullOrWhiteSpace($numTrips)) {
    $numTrips = 100
}

Write-Host "`nGenerating $numTrips taxi trips and sending to Kafka..." -ForegroundColor Yellow
Write-Host "This may take a few moments...`n" -ForegroundColor Yellow

$producerPath = ".\spark-jobs\producer.py"
if (Test-Path $producerPath) {
    python $producerPath $numTrips
} else {
    Write-Host "Error: Producer script not found at $producerPath" -ForegroundColor Red
    exit 1
}

# Step 4: Verify data in Kafka
Write-Host "`n[Step 4/5] Verifying data in Kafka topic..." -ForegroundColor Green
Write-Host "Consuming first 5 messages from 'taxi-trips' topic:`n" -ForegroundColor Yellow

docker exec kafka kafka-console-consumer --topic taxi-trips --bootstrap-server localhost:9092 --from-beginning --max-messages 5 --timeout-ms 10000

# Step 5: Process data with Spark
Write-Host "`n[Step 5/5] Processing data with Spark job..." -ForegroundColor Green
Write-Host "Submitting Spark job to process and aggregate taxi trip data...`n" -ForegroundColor Yellow

docker exec -it spark-master spark-submit `
    --master spark://spark-master:7077 `
    --deploy-mode client `
    --conf "spark.executor.memory=1g" `
    --conf "spark.driver.memory=1g" `
    --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0 `
    /opt/spark-jobs/process_aggregate.py

# Summary
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  PIPELINE EXECUTION COMPLETE!" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

Write-Host "✓ Kafka topic created: taxi-trips" -ForegroundColor Green
Write-Host "✓ Sample data generated: $numTrips trips" -ForegroundColor Green
Write-Host "✓ Data processed with Spark" -ForegroundColor Green
Write-Host "✓ Results saved to Hive table: default.quarterly_taxi_aggregates`n" -ForegroundColor Green

Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "  1. Query results in Hive:" -ForegroundColor White
Write-Host "     docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000" -ForegroundColor Gray
Write-Host "     Then run: SELECT * FROM default.quarterly_taxi_aggregates;" -ForegroundColor Gray
Write-Host "`n  2. View Spark job details:" -ForegroundColor White
Write-Host "     Open http://localhost:8080 in your browser" -ForegroundColor Gray
Write-Host "`n  3. Check HDFS storage:" -ForegroundColor White
Write-Host "     Open http://localhost:9870 in your browser" -ForegroundColor Gray
Write-Host "`n  4. Generate more data:" -ForegroundColor White
Write-Host "     python .\spark-jobs\producer.py <number-of-trips>" -ForegroundColor Gray
Write-Host ""
