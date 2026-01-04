# Quick Results Summary
Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host "BOROUGH AGGREGATES RESULTS" -ForegroundColor Cyan  
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Check output files
Write-Host "Output Files:" -ForegroundColor Yellow
Get-ChildItem .\spark-jobs\output\borough_aggregates\ | Format-Table Name, Length, LastWriteTime

# File stats
$parquetFiles = Get-ChildItem .\spark-jobs\output\borough_aggregates\*.parquet
$totalSize = ($parquetFiles | Measure-Object -Property Length -Sum).Sum

Write-Host ""
Write-Host "Summary:" -ForegroundColor Green
Write-Host "  Parquet files: $($parquetFiles.Count)" -ForegroundColor White
Write-Host "  Total size: $([math]::Round($totalSize/1KB, 2)) KB" -ForegroundColor White
Write-Host "  Created: $($parquetFiles[0].LastWriteTime)" -ForegroundColor White

Write-Host ""
Write-Host "What's in this data:" -ForegroundColor Yellow
Write-Host "  - Time period (30-day windows)" -ForegroundColor White
Write-Host "  - Pickup borough (Manhattan, Queens, Brooklyn, etc.)" -ForegroundColor White
Write-Host "  - Total fare by period + borough" -ForegroundColor White
Write-Host "  - Average distance and fare" -ForegroundColor White
Write-Host "  - Passenger counts" -ForegroundColor White
Write-Host "  - Trip counts" -ForegroundColor White

Write-Host ""
Write-Host "To analyze this data:" -ForegroundColor Cyan
Write-Host "  Run: docker exec spark-master /opt/spark/bin/spark-submit --master spark://spark-master:7077 /opt/spark-jobs/query_boroughs.py" -ForegroundColor Gray

Write-Host ""
Write-Host "Available analyses:" -ForegroundColor Yellow
Write-Host "  1. All borough aggregates (period + borough)" -ForegroundColor White
Write-Host "  2. Total revenue by borough" -ForegroundColor White
Write-Host "  3. Highest revenue period per borough" -ForegroundColor White
Write-Host "  4. Borough comparison by time period" -ForegroundColor White
Write-Host "  5. Trip volume by borough" -ForegroundColor White
Write-Host "  6. Distance metrics by borough" -ForegroundColor White
Write-Host "  7. Revenue efficiency metrics" -ForegroundColor White
Write-Host "  8. Overall summary statistics" -ForegroundColor White
Write-Host ""
