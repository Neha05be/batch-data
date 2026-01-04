# Batch Data Pipeline - Setup Complete! 🎉

## ✅ Successfully Running Services

| Service | Status | Port | Purpose |
|---------|--------|------|---------|
| **Zookeeper** | ✅ RUNNING | 2181 | Kafka coordination |
| **Kafka** | ✅ RUNNING | 9092, 9093 | Message broker with SSL support |
| **Hadoop NameNode** | ✅ RUNNING (Healthy) | 9000, 9870 | HDFS master node |
| **Hadoop DataNode** | ✅ RUNNING (Healthy) | 9864 | HDFS data storage |
| **PostgreSQL** | ✅ RUNNING | 5432 | Database backend |
| **Spark Master** | ✅ RUNNING | 7077, 8080 | Spark cluster master |
| **Spark Worker** | ✅ RUNNING | - | Spark worker node |
| **Hive Server2** | ✅ RUNNING | 10000, 10002 | HiveServer2 (Derby metastore) |

## ⚠️ Service with Known Issues

| Service | Status | Issue | Workaround |
|---------|--------|-------|------------|
| **Hive Metastore** | ❌ FAILING | PostgreSQL JDBC driver missing | Use HiveServer2 with embedded Derby (running) |

## 🌐 Access URLs

### Web UIs
- **HDFS NameNode UI**: http://localhost:9870
- **Spark Master UI**: http://localhost:8080

### Service Endpoints
- **Kafka Broker (PLAINTEXT)**: `localhost:9092`
- **Kafka Broker (SSL)**: `localhost:9093`
- **HDFS**: `hdfs://localhost:9000`
- **Hive Server2**: `jdbc:hive2://localhost:10000`
- **PostgreSQL**: `localhost:5432` (user: `hive`, password: `hive`, database: `metastore`)
- **Zookeeper**: `localhost:2181`

## 🚀 Quick Start Guide

### 1. Test Kafka
```powershell
# Create a topic
docker exec -it kafka kafka-topics --create --topic test-topic --bootstrap-server localhost:9092 --partitions 3 --replication-factor 1

# List topics
docker exec -it kafka kafka-topics --list --bootstrap-server localhost:9092

# Produce messages
docker exec -it kafka kafka-console-producer --topic test-topic --bootstrap-server localhost:9092

# Consume messages (in another terminal)
docker exec -it kafka kafka-console-consumer --topic test-topic --bootstrap-server localhost:9092 --from-beginning
```

### 2. Test HDFS
```powershell
# List HDFS root
docker exec -it hadoop-namenode hdfs dfs -ls /

# Create a directory
docker exec -it hadoop-namenode hdfs dfs -mkdir -p /user/data

# Upload a file
docker exec -it hadoop-namenode hdfs dfs -put /etc/hostname /user/data/

# View the file
docker exec -it hadoop-namenode hdfs dfs -cat /user/data/hostname
```

### 3. Submit a Spark Job
```powershell
# Place your Spark job in ./spark-jobs/ directory first

# Submit job
docker exec -it spark-master spark-submit \
  --master spark://spark-master:7077 \
  --deploy-mode client \
  /opt/spark-jobs/your-job.py
```

### 4. Access Spark Shell
```powershell
docker exec -it spark-master spark-shell --master spark://spark-master:7077
```

### 5. Query with Hive
```powershell
# Access Beeline (Hive CLI)
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000

# In Beeline:
# CREATE TABLE test (id INT, name STRING);
# INSERT INTO test VALUES (1, 'Alice'), (2, 'Bob');
# SELECT * FROM test;
```

## 📊 System Architecture

```
┌─────────────┐
│  Kafka      │──┐
│  Zookeeper  │  │
└─────────────┘  │
                 ▼
┌─────────────┐  ┌──────────────┐  ┌─────────────┐
│   HDFS      │◄─│ Spark Cluster│◄─│    Hive     │
│ (NameNode + │  │(Master+Worker)│  │  Server2    │
│  DataNode)  │  └──────────────┘  └─────────────┘
└─────────────┘          │
                         ▼
                 ┌──────────────┐
                 │  PostgreSQL  │
                 └──────────────┘
```

## 🔧 Management Commands

### Start All Services
```powershell
docker-compose up -d
```

### Stop All Services
```powershell
docker-compose down
```

### View Logs
```powershell
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f kafka
docker-compose logs -f spark-master
docker-compose logs -f hadoop-namenode
```

### Restart a Service
```powershell
docker-compose restart kafka
docker-compose restart hadoop-namenode
```

### Check Service Status
```powershell
docker-compose ps
```

## 📁 Directory Structure

```
batch-data-pipeline/
├── docker-compose.yml      # Main orchestration file
├── setup.ps1              # Automated setup script
├── COMMANDS.md            # Quick reference commands
├── STATUS.md              # This file
├── TROUBLESHOOTING.md     # Troubleshooting guide
├── kafka-secrets/         # Kafka SSL certificates
│   ├── kafka.keystore.jks
│   ├── kafka.truststore.jks
│   ├── client.keystore.jks
│   ├── ca-cert
│   └── password
├── hadoop-conf/           # Hadoop configuration
│   └── core-site.xml
├── hive-conf/             # Hive configuration (if needed)
└── spark-jobs/            # Place Spark jobs here
```

## ✨ Features

- ✅ Full Kafka cluster with SSL support
- ✅ HDFS distributed file system
- ✅ Spark cluster (Master + Worker)
- ✅ HiveServer2 for SQL queries
- ✅ PostgreSQL for metadata storage
- ✅ All services containerized and orchestrated
- ✅ Persistent data volumes
- ✅ Health checks for critical services

## 🎯 Next Steps

1. **Create sample data pipeline**:
   - Produce data to Kafka
   - Consume with Spark Streaming
   - Process and write to HDFS
   - Query with Hive

2. **Add monitoring** (optional):
   - Prometheus + Grafana
   - Kafka Manager
   - Spark History Server

3. **Scale workers**:
   ```powershell
   docker-compose up -d --scale spark-worker=3
   ```

## 💡 Tips

- Access HDFS UI at http://localhost:9870 to monitor storage
- Access Spark UI at http://localhost:8080 to monitor jobs
- Kafka topics are stored persistently
- HDFS data is stored in Docker volumes
- To completely reset: `docker-compose down -v`

## 🐛 Known Limitations

1. **Hive Metastore**: Currently using Derby (embedded) instead of PostgreSQL due to missing JDBC driver
   - **Impact**: Single connection limit, not suitable for production
   - **Workaround**: Use HiveServer2 which is fully functional
   - **Fix**: Add PostgreSQL JDBC driver to Hive image (requires custom Docker image)

2. **Resource Usage**: All services running simultaneously may require 8GB+ RAM

## 📚 Additional Resources

- [Kafka Documentation](https://kafka.apache.org/documentation/)
- [Hadoop Documentation](https://hadoop.apache.org/docs/current/)
- [Spark Documentation](https://spark.apache.org/docs/latest/)
- [Hive Documentation](https://hive.apache.org/)

---

**Status**: ✅ **OPERATIONAL** - 7/8 services running successfully!

Last updated: November 13, 2025
