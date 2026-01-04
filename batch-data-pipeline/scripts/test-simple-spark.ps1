# Simple Pipeline Test - No Kafka Required
# Reads from JSON file, processes with Spark, writes to Parquet

Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Simple Spark Pipeline Test" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Check if data file exists
$dataFile = ".\spark-jobs\data\taxi-trips.json"
if (Test-Path $dataFile) {
    Write-Host "Data file found: $dataFile" -ForegroundColor Green
    $lineCount = (Get-Content $dataFile).Count
    Write-Host "Records in file: $lineCount" -ForegroundColor Green
    Write-Host ""
} else {
    Write-Host "Data file not found: $dataFile" -ForegroundColor Red
    exit 1
}

# Create output directory in container (if doesn't exist)
Write-Host "Preparing output directory..." -ForegroundColor Yellow
docker exec spark-master mkdir -p /opt/spark-jobs/output 2>$null
Write-Host "Output directory ready" -ForegroundColor Green
Write-Host ""

# Run Spark job (no packages needed!)
Write-Host "Submitting Spark job..." -ForegroundColor Yellow
Write-Host "Command: spark-submit /opt/spark-jobs/process_simple.py" -ForegroundColor Gray
Write-Host "--------------------------------------------------------------------------------" -ForegroundColor Gray

docker exec spark-master /opt/spark/bin/spark-submit --master spark://spark-master:7077 --deploy-mode client --conf "spark.executor.memory=1g" --conf "spark.driver.memory=1g" /opt/spark-jobs/process_simple.py

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "================================================================================" -ForegroundColor Green
    Write-Host "Spark job completed successfully!" -ForegroundColor Green
    Write-Host "================================================================================" -ForegroundColor Green
    
    # Check output
    Write-Host ""
    Write-Host "Checking output files..." -ForegroundColor Yellow
    docker exec spark-master ls -lh /opt/spark-jobs/output/period_aggregates/
    
    Write-Host ""
    Write-Host "Pipeline test completed!" -ForegroundColor Green
} else {
    Write-Host ""
    Write-Host "Spark job failed!" -ForegroundColor Red
    exit 1
}
