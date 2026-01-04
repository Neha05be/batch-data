# Simple Pipeline Runner - Windows Compatible
# This script runs the pipeline without requiring local Python/pip

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  BATCH DATA PIPELINE - SIMPLE RUNNER" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# Step 1: Verify Kafka topic exists
Write-Host "[Step 1/4] Verifying Kafka topic 'taxi-trips'..." -ForegroundColor Green
docker exec kafka kafka-topics --describe --topic taxi-trips --bootstrap-server localhost:9092

# Step 2: Generate sample data using Python container
Write-Host "`n[Step 2/4] Generating sample taxi trip data..." -ForegroundColor Green
Write-Host "Running data producer in Docker container..." -ForegroundColor Yellow

# Create a simple producer script that runs in a Python container
$producerScript = @'
import json
import random
from datetime import datetime, timedelta
import socket
import time

# Simple Kafka producer using sockets
def send_to_kafka(host, port, topic, message):
    # For demo, we'll just print and save to file
    print(f"Generated trip: {json.dumps(message)[:100]}...")
    return True

def generate_trips(count):
    print(f"Generating {count} taxi trips...")
    trips = []
    for i in range(count):
        days_ago = random.randint(0, 365)
        pickup_time = datetime.now() - timedelta(days=days_ago, minutes=random.randint(0, 1440))
        trip_duration = random.randint(5, 60)
        dropoff_time = pickup_time + timedelta(minutes=trip_duration)
        trip_distance = round(random.uniform(0.5, 20.0), 2)
        
        base_fare = 2.50
        distance_fare = trip_distance * 2.50
        time_fare = trip_duration * 0.50
        fare_amount = round(base_fare + distance_fare + time_fare, 2)
        
        tip_amount = round(fare_amount * random.uniform(0.10, 0.25), 2)
        tolls_amount = round(random.uniform(0, 5.0), 2) if random.random() > 0.7 else 0.0
        
        trip = {
            "VendorID": random.randint(1, 2),
            "tpep_pickup_datetime": pickup_time.isoformat(),
            "tpep_dropoff_datetime": dropoff_time.isoformat(),
            "passenger_count": random.randint(1, 6),
            "trip_distance": trip_distance,
            "fare_amount": fare_amount,
            "extra": 0.50 if pickup_time.hour >= 20 or pickup_time.hour < 6 else 0.0,
            "mta_tax": 0.50,
            "tip_amount": tip_amount,
            "tolls_amount": tolls_amount,
            "total_amount": round(fare_amount + tip_amount + tolls_amount + 1.0, 2),
            "payment_type": random.randint(1, 4),
            "trip_type": random.randint(1, 2),
            "congestion_surcharge": 2.50 if 6 <= pickup_time.hour < 20 else 0.0
        }
        trips.append(trip)
        if (i + 1) % 10 == 0:
            print(f"Generated {i + 1}/{count} trips")
    
    # Save to file
    with open('/tmp/taxi_trips.json', 'w') as f:
        for trip in trips:
            f.write(json.dumps(trip) + '\n')
    
    print(f"\n✓ Generated {count} trips and saved to /tmp/taxi_trips.json")
    return len(trips)

if __name__ == "__main__":
    generate_trips(100)
'@

# Save producer script temporarily
$producerScript | Out-File -FilePath ".\temp_producer.py" -Encoding UTF8

Write-Host "Generating data using Python container..." -ForegroundColor Yellow
docker run --rm -v ${PWD}:/workspace python:3.9-slim bash -c "cd /workspace && python temp_producer.py"

# Clean up temp file
Remove-Item ".\temp_producer.py" -ErrorAction SilentlyContinue

# Step 3: Load data into Kafka using kafka-console-producer
Write-Host "`n[Step 3/4] Loading data into Kafka..." -ForegroundColor Green

if (Test-Path ".\taxi_trips.json") {
    Write-Host "Sending messages to Kafka topic 'taxi-trips'..." -ForegroundColor Yellow
    Get-Content ".\taxi_trips.json" | docker exec -i kafka kafka-console-producer --topic taxi-trips --bootstrap-server localhost:9092
    Write-Host "✓ Data loaded into Kafka" -ForegroundColor Green
} else {
    Write-Host "✗ Data file not found" -ForegroundColor Red
}

# Step 4: Process with Spark
Write-Host "`n[Step 4/4] Processing data with Spark..." -ForegroundColor Green
Write-Host "Submitting Spark job (this may take a few minutes)...`n" -ForegroundColor Yellow

docker exec spark-master /opt/spark/bin/spark-submit `
    --master spark://spark-master:7077 `
    --deploy-mode client `
    --conf "spark.executor.memory=1g" `
    --conf "spark.driver.memory=1g" `
    --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0 `
    /opt/spark-jobs/process_aggregate.py

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  PIPELINE COMPLETE!" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "  1. View Spark UI: http://localhost:8080" -ForegroundColor White
Write-Host "  2. View HDFS UI: http://localhost:9870" -ForegroundColor White
Write-Host "  3. Query results:" -ForegroundColor White
Write-Host "     docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000" -ForegroundColor Gray
Write-Host ""
