"""
Sample Taxi Data Producer for Kafka
Generates synthetic NYC taxi trip data and sends to Kafka
"""

from kafka import KafkaProducer
from kafka.errors import KafkaError
import json
import random
from datetime import datetime, timedelta
import time

# Kafka Configuration
KAFKA_BROKER = 'localhost:9092'
TOPIC = 'taxi-trips'

# Create Kafka Producer
producer = KafkaProducer(
    bootstrap_servers=KAFKA_BROKER,
    value_serializer=lambda v: json.dumps(v).encode('utf-8'),
    key_serializer=lambda k: k.encode('utf-8') if k else None
)

def generate_taxi_trip(trip_id):
    """Generate a synthetic taxi trip record"""
    
    # Random pickup time in the last year
    days_ago = random.randint(0, 365)
    pickup_time = datetime.now() - timedelta(days=days_ago, minutes=random.randint(0, 1440))
    
    # Trip duration between 5-60 minutes
    trip_duration = random.randint(5, 60)
    dropoff_time = pickup_time + timedelta(minutes=trip_duration)
    
    # Random trip distance (miles)
    trip_distance = round(random.uniform(0.5, 20.0), 2)
    
    # Calculate fare (base $2.50 + $2.50 per mile + $0.50 per minute)
    base_fare = 2.50
    distance_fare = trip_distance * 2.50
    time_fare = trip_duration * 0.50
    fare_amount = round(base_fare + distance_fare + time_fare, 2)
    
    # Additional charges
    tip_amount = round(fare_amount * random.uniform(0.10, 0.25), 2)
    tolls_amount = round(random.uniform(0, 5.0), 2) if random.random() > 0.7 else 0.0
    mta_tax = 0.50
    extra = 0.50 if pickup_time.hour >= 20 or pickup_time.hour < 6 else 0.0
    congestion_surcharge = 2.50 if pickup_time.hour >= 6 and pickup_time.hour < 20 else 0.0
    
    total_amount = round(fare_amount + tip_amount + tolls_amount + mta_tax + extra + congestion_surcharge, 2)
    
    trip = {
        "VendorID": random.randint(1, 2),
        "tpep_pickup_datetime": pickup_time.isoformat(),
        "tpep_dropoff_datetime": dropoff_time.isoformat(),
        "passenger_count": random.randint(1, 6),
        "trip_distance": trip_distance,
        "fare_amount": fare_amount,
        "extra": extra,
        "mta_tax": mta_tax,
        "tip_amount": tip_amount,
        "tolls_amount": tolls_amount,
        "total_amount": total_amount,
        "payment_type": random.randint(1, 4),  # 1=Credit card, 2=Cash, 3=No charge, 4=Dispute
        "trip_type": random.randint(1, 2),     # 1=Street-hail, 2=Dispatch
        "congestion_surcharge": congestion_surcharge
    }
    
    return trip

def send_trip_data(num_trips=100):
    """Send multiple trip records to Kafka"""
    
    print(f"Starting to send {num_trips} taxi trips to Kafka topic '{TOPIC}'...")
    print(f"Kafka Broker: {KAFKA_BROKER}\n")
    
    successful = 0
    failed = 0
    
    for i in range(num_trips):
        try:
            trip = generate_taxi_trip(i)
            
            # Send to Kafka
            future = producer.send(TOPIC, key=f"trip-{i}", value=trip)
            
            # Wait for send to complete
            record_metadata = future.get(timeout=10)
            
            successful += 1
            
            if (i + 1) % 10 == 0:
                print(f"Sent {i + 1}/{num_trips} trips... "
                      f"(Topic: {record_metadata.topic}, Partition: {record_metadata.partition}, Offset: {record_metadata.offset})")
            
        except KafkaError as e:
            failed += 1
            print(f"Failed to send trip {i}: {e}")
        
        # Small delay to avoid overwhelming Kafka
        time.sleep(0.1)
    
    # Flush any remaining messages
    producer.flush()
    
    print(f"\n{'='*60}")
    print(f"✓ Data generation complete!")
    print(f"{'='*60}")
    print(f"Successfully sent: {successful} trips")
    print(f"Failed: {failed} trips")
    print(f"\nTo process this data, run:")
    print(f"  docker exec -it spark-master spark-submit --master spark://spark-master:7077 /opt/spark-jobs/process_aggregate.py")

if __name__ == "__main__":
    import sys
    
    # Get number of trips from command line or use default
    num_trips = int(sys.argv[1]) if len(sys.argv) > 1 else 100
    
    try:
        send_trip_data(num_trips)
    except KeyboardInterrupt:
        print("\n\nInterrupted by user")
    finally:
        producer.close()
        print("\nProducer closed.")
