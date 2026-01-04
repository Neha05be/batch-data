# Batch Data Pipeline Setup Script
# This script initializes all services in the correct order

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Batch Data Pipeline Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Start all services
Write-Host "Step 1: Starting all services..." -ForegroundColor Green
docker-compose up -d

Write-Host "`nWaiting 30 seconds for services to initialize..." -ForegroundColor Yellow
Start-Sleep -Seconds 30

# Step 2: Format HDFS Namenode (only needed on first run)
Write-Host "`nStep 2: Formatting HDFS Namenode..." -ForegroundColor Green
Write-Host "Note: This will fail if already formatted - that's OK!" -ForegroundColor Yellow
docker exec -it hadoop-namenode hdfs namenode -format -force

Write-Host "`nRestarting Hadoop services..." -ForegroundColor Yellow
docker-compose restart hadoop-namenode hadoop-datanode

Write-Host "`nWaiting 20 seconds for HDFS to restart..." -ForegroundColor Yellow
Start-Sleep -Seconds 20

# Step 3: Initialize Hive Metastore Schema
Write-Host "`nStep 3: Initializing Hive Metastore schema..." -ForegroundColor Green
docker exec -it hive-metastore schematool -dbType postgres -initSchema

Write-Host "`nRestarting Hive services..." -ForegroundColor Yellow
docker-compose restart hive-metastore hive-server

# Step 4: Verify Services
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Setup Complete! Verifying Services..." -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Service Status:" -ForegroundColor Green
docker-compose ps

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Access URLs:" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "HDFS NameNode UI:     http://localhost:9870" -ForegroundColor White
Write-Host "Spark Master UI:      http://localhost:8080" -ForegroundColor White
Write-Host "Kafka Broker:         localhost:9092 (PLAINTEXT)" -ForegroundColor White
Write-Host "Kafka SSL:            localhost:9093 (SSL)" -ForegroundColor White
Write-Host "Hive Server2:         localhost:10000" -ForegroundColor White
Write-Host "PostgreSQL:           localhost:5432" -ForegroundColor White
Write-Host "Zookeeper:            localhost:2181" -ForegroundColor White
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Next Steps:" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "1. Create Kafka topics for your data pipeline" -ForegroundColor White
Write-Host "2. Upload Spark jobs to ./spark-jobs directory" -ForegroundColor White
Write-Host "3. Submit Spark jobs using spark-submit" -ForegroundColor White
Write-Host ""
Write-Host "To stop all services: docker-compose down" -ForegroundColor Yellow
Write-Host "To view logs: docker-compose logs -f [service-name]" -ForegroundColor Yellow
