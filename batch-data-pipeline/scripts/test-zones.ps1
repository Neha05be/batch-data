# Test Enhanced Processing with Zone Data
Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host "NYC Taxi Processing with Zones" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Check zone lookup file
if (Test-Path ".\spark-jobs\data\taxi_zone_lookup.csv") {
    Write-Host "[OK] Zone lookup file found" -ForegroundColor Green
    $zoneCount = (Get-Content ".\spark-jobs\data\taxi_zone_lookup.csv" | Measure-Object -Line).Lines - 1
    Write-Host "     Contains $zoneCount NYC taxi zones" -ForegroundColor White
    Write-Host ""
} else {
    Write-Host "[ERROR] Zone lookup file missing!" -ForegroundColor Red
    Write-Host "        Expected: .\spark-jobs\data\taxi_zone_lookup.csv" -ForegroundColor Yellow
    Write-Host ""
    exit 1
}

# Check enhanced trip data
if (Test-Path ".\spark-jobs\data\taxi-trips-with-zones.json") {
    Write-Host "[OK] Enhanced trip data found" -ForegroundColor Green
    $tripCount = (Get-Content ".\spark-jobs\data\taxi-trips-with-zones.json" | Measure-Object -Line).Lines
    Write-Host "     Contains $tripCount trip records with location IDs" -ForegroundColor White
    Write-Host ""
} else {
    Write-Host "[ERROR] Enhanced trip data missing!" -ForegroundColor Red
    Write-Host "        Expected: .\spark-jobs\data\taxi-trips-with-zones.json" -ForegroundColor Yellow
    Write-Host ""
    exit 1
}

# Run the enhanced processing job
Write-Host "Running enhanced Spark job..." -ForegroundColor Yellow
Write-Host "(This will join trip data with zone lookup table)" -ForegroundColor Gray
Write-Host ""

docker exec spark-master /opt/spark/bin/spark-submit --master spark://spark-master:7077 --deploy-mode client /opt/spark-jobs/process_with_zones.py

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "================================" -ForegroundColor Green
    Write-Host "Processing Complete!" -ForegroundColor Green
    Write-Host "================================" -ForegroundColor Green
    Write-Host ""
    
    Write-Host "Results saved to:" -ForegroundColor Yellow
    Write-Host "  .\spark-jobs\output\borough_aggregates\" -ForegroundColor White
    Write-Host ""
    
    Write-Host "The output includes:" -ForegroundColor Yellow
    Write-Host "  - Time period + Borough aggregations" -ForegroundColor White
    Write-Host "  - Borough-level statistics" -ForegroundColor White
    Write-Host "  - Top pickup zones by revenue" -ForegroundColor White
    Write-Host "  - Common routes between boroughs" -ForegroundColor White
    Write-Host ""
    
    # Check output
    if (Test-Path ".\spark-jobs\output\borough_aggregates") {
        $files = Get-ChildItem ".\spark-jobs\output\borough_aggregates" -Recurse -File
        Write-Host "Output files created: $($files.Count)" -ForegroundColor Green
        foreach ($file in $files) {
            $size = if ($file.Length -gt 1KB) { "{0:N2} KB" -f ($file.Length / 1KB) } else { "$($file.Length) bytes" }
            Write-Host "  - $($file.Name) ($size)" -ForegroundColor Gray
        }
        Write-Host ""
    }
} else {
    Write-Host ""
    Write-Host "[ERROR] Processing failed!" -ForegroundColor Red
    Write-Host "Check the logs above for errors" -ForegroundColor Yellow
    Write-Host ""
}

Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Check output files" -ForegroundColor White
Write-Host "  2. Query borough aggregates" -ForegroundColor White
Write-Host "  3. View Spark UI at http://localhost:8080" -ForegroundColor White
Write-Host ""
