# Quick Results Checker Script
# Run this to verify your pipeline outputs

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Batch Pipeline Results Checker" -ForegroundColor Cyan
Write-Host "================================`n" -ForegroundColor Cyan

# 1. Check Parquet Output Files
Write-Host "1. Checking Parquet Output Files..." -ForegroundColor Yellow
if (Test-Path ".\spark-jobs\output\period_aggregates") {
    $files = Get-ChildItem ".\spark-jobs\output\period_aggregates" -Recurse
    Write-Host "   Found $($files.Count) files:" -ForegroundColor Green
    foreach ($file in $files) {
        $size = if ($file.Length -gt 1KB) { "{0:N2} KB" -f ($file.Length / 1KB) } else { "$($file.Length) bytes" }
        Write-Host "   - $($file.Name) ($size)" -ForegroundColor White
    }
} else {
    Write-Host "   ❌ Output directory not found!" -ForegroundColor Red
}

# 2. Quick Query via Spark
Write-Host "`n2. Running Quick Query (count records)..." -ForegroundColor Yellow
docker exec spark-master /opt/spark/bin/spark-submit `
  --master spark://spark-master:7077 `
  --deploy-mode client `
  /opt/spark-jobs/query_aggregates.py 2>&1 | Select-String -Pattern "Query|total_periods|avg_period_revenue|period_start" | Select-Object -First 20

# 3. Check HDFS Storage
Write-Host "`n3. Checking HDFS Storage..." -ForegroundColor Yellow
docker exec hadoop-namenode hdfs dfs -ls /user/spark/output/ 2>$null
if ($LASTEXITCODE -eq 0) {
    Write-Host "   ✓ HDFS files found" -ForegroundColor Green
} else {
    Write-Host "   ℹ No HDFS files yet (using local storage)" -ForegroundColor Gray
}

# 4. Check Spark Job History
Write-Host "`n4. Recent Spark Jobs..." -ForegroundColor Yellow
Write-Host "   View at: http://localhost:8080" -ForegroundColor Cyan
Write-Host "   Currently running workers:" -ForegroundColor White
docker ps --filter "name=spark-worker" --format "   - {{.Names}}: {{.Status}}"

# 5. View Raw Parquet Data (first few records)
Write-Host "`n5. Sample Data from Parquet..." -ForegroundColor Yellow
$pythonScript = @"
from pyspark.sql import SparkSession
spark = SparkSession.builder.appName('QuickCheck').getOrCreate()
df = spark.read.parquet('/opt/spark-jobs/output/period_aggregates')
print('\n--- First 3 Periods ---')
df.select('window.start', 'window.end', 'total_fare', 'total_passengers').show(3, truncate=False)
print(f'\nTotal Periods: {df.count()}')
spark.stop()
"@

$pythonScript | Out-File -FilePath ".\spark-jobs\quick_check.py" -Encoding UTF8
docker exec spark-master /opt/spark/bin/spark-submit `
  --master spark://spark-master:7077 `
  --deploy-mode client `
  /opt/spark-jobs/quick_check.py 2>&1 | Select-String -Pattern "First 3|Total Periods|^\|" -Context 0,1

Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "Results Check Complete!" -ForegroundColor Green
Write-Host "================================`n" -ForegroundColor Cyan

Write-Host "Quick Commands:" -ForegroundColor Yellow
Write-Host "  View Spark UI:  http://localhost:8080" -ForegroundColor White
Write-Host "  View HDFS UI:   http://localhost:9870" -ForegroundColor White
Write-Host "  Full query:     .\test-simple-spark.ps1" -ForegroundColor White
Write-Host "  Detailed test:  .\test-complete-pipeline.ps1`n" -ForegroundColor White
