# Quick Start Commands

## Start all services
docker-compose up -d

## Stop all services
docker-compose down

## Stop and remove volumes (clean slate)
docker-compose down -v

## View logs for all services
docker-compose logs -f

## View logs for specific service
docker-compose logs -f kafka
docker-compose logs -f spark-master
docker-compose logs -f hadoop-namenode

## Check service status
docker-compose ps

## Initialize HDFS (first time only)
docker exec -it hadoop-namenode hdfs namenode -format -force
docker-compose restart hadoop-namenode hadoop-datanode

## Initialize Hive Metastore (first time only)
docker exec -it hive-metastore schematool -dbType postgres -initSchema
docker-compose restart hive-metastore hive-server

## Create Kafka topic
docker exec -it kafka kafka-topics --create --topic test-topic --bootstrap-server localhost:9092 --partitions 3 --replication-factor 1

## List Kafka topics
docker exec -it kafka kafka-topics --list --bootstrap-server localhost:9092

## Test Kafka producer
docker exec -it kafka kafka-console-producer --topic test-topic --bootstrap-server localhost:9092

## Test Kafka consumer
docker exec -it kafka kafka-console-consumer --topic test-topic --bootstrap-server localhost:9092 --from-beginning

## Access HDFS CLI
docker exec -it hadoop-namenode hdfs dfs -ls /

## Submit Spark job
docker exec -it spark-master spark-submit \
  --master spark://spark-master:7077 \
  --deploy-mode client \
  /opt/spark-jobs/your-job.py

## Access Spark shell
docker exec -it spark-master spark-shell --master spark://spark-master:7077

## Access Hive Beeline CLI
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000

## Access PostgreSQL
docker exec -it postgres psql -U hive -d metastore

## Web UIs
# HDFS NameNode: http://localhost:9870
# Spark Master: http://localhost:8080
