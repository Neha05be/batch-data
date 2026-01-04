# Security, Governance, and Protection Configuration Guide

## Overview
This guide covers implementing security features for the batch data pipeline including RBAC, encryption, and audit logging.

## 1. Kafka Security (Already Implemented ✓)

### SSL/TLS Encryption
- **Status**: Enabled
- **Certificates Location**: `./kafka-secrets/`
- **Ports**:
  - Plaintext: `9092`
  - SSL: `9093`

### Files Generated:
- `kafka.keystore.jks` - Kafka broker keystore
- `kafka.truststore.jks` - Kafka broker truststore
- `client.keystore.jks` - Client keystore
- `ca-cert` - Certificate Authority certificate
- `ca-key` - Certificate Authority private key

### Testing SSL Connection:
```bash
docker exec kafka kafka-console-producer \
  --broker-list localhost:9093 \
  --topic taxi-trips \
  --producer-property security.protocol=SSL \
  --producer-property ssl.truststore.location=/etc/kafka/secrets/kafka.truststore.jks \
  --producer-property ssl.truststore.password=password
```

## 2. Hive RBAC (Role-Based Access Control)

### Prerequisites
HiveServer2 must be running with authentication enabled.

### Create Roles and Grant Permissions:

```sql
-- Connect to HiveServer2
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000 -n hive

-- Create roles
CREATE ROLE ml_user;
CREATE ROLE data_analyst;
CREATE ROLE admin_user;

-- Grant permissions to ml_user (read-only on aggregated data)
GRANT SELECT ON DATABASE taxi_analytics TO ROLE ml_user;
GRANT SELECT ON taxi_analytics.period_taxi_aggregates TO ROLE ml_user;

-- Grant permissions to data_analyst (read and insert)
GRANT SELECT, INSERT ON DATABASE taxi_analytics TO ROLE data_analyst;

-- Grant admin permissions
GRANT ALL ON DATABASE taxi_analytics TO ROLE admin_user;

-- Assign roles to users
GRANT ROLE ml_user TO USER ml_service_account;
GRANT ROLE data_analyst TO USER analyst1;
GRANT ROLE admin_user TO USER admin;

-- Show roles
SHOW ROLES;

-- Show grants for a role
SHOW GRANT ROLE ml_user;
```

### Enable Hive Authorization:
Add to `hive-site.xml`:
```xml
<property>
    <name>hive.security.authorization.enabled</name>
    <value>true</value>
</property>
<property>
    <name>hive.security.authorization.manager</name>
    <value>org.apache.hadoop.hive.ql.security.authorization.plugin.sqlstd.SQLStdHiveAuthorizerFactory</value>
</property>
```

## 3. HDFS Encryption Zones

### Create Encryption Key:
```bash
# Connect to NameNode
docker exec -it hadoop-namenode bash

# Create encryption key
hadoop key create myKey

# List keys
hadoop key list
```

### Create Encryption Zone:
```bash
# Create directory for encrypted data
hdfs dfs -mkdir -p /user/hive/warehouse/encrypted

# Create encryption zone
hdfs crypto -createZone -keyName myKey -path /user/hive/warehouse/encrypted

# List encryption zones
hdfs crypto -listZones
```

### Verify Encryption:
```bash
# Write data to encrypted zone
echo "sensitive data" > /tmp/test.txt
hdfs dfs -put /tmp/test.txt /user/hive/warehouse/encrypted/

# Check encryption
hdfs dfs -ls /user/hive/warehouse/encrypted/
```

## 4. Audit Logging

### Hive Audit Logging:
Add to `hive-site.xml`:
```xml
<property>
    <name>hive.server2.logging.operation.enabled</name>
    <value>true</value>
</property>
<property>
    <name>hive.server2.logging.operation.log.location</name>
    <value>/opt/hive/logs/operation</value>
</property>
```

### HDFS Audit Logging:
Add to `hdfs-site.xml`:
```xml
<property>
    <name>dfs.namenode.audit.loggers</name>
    <value>default</value>
</property>
<property>
    <name>dfs.namenode.audit.log.async</name>
    <value>true</value>
</property>
```

### View Audit Logs:
```bash
# Hive audit logs
docker exec hive-server tail -f /opt/hive/logs/operation/hiveserver2.log

# HDFS audit logs
docker exec hadoop-namenode tail -f /opt/hadoop/logs/hdfs-audit.log
```

## 5. Network Security

### Container Network Isolation:
```yaml
networks:
  backend:
    driver: bridge
    internal: true
  frontend:
    driver: bridge
```

### Firewall Rules:
Only expose necessary ports:
- Spark Master UI: 8080 (read-only)
- HDFS NameNode UI: 9870 (read-only)
- Kafka: 9092 (internal), 9093 (SSL)

## 6. Data Governance

### Data Lineage:
Track data flow from source to destination:
1. **Source**: JSON files in `/opt/spark-jobs/data/`
2. **Processing**: Spark aggregation (process_simple.py)
3. **Storage**: Parquet files in `/opt/spark-jobs/output/period_aggregates/`
4. **Catalog**: Hive table `taxi_analytics.period_taxi_aggregates`

### Data Quality Checks:
```python
# Add to Spark job
df_clean = df_clean.filter(
    (col("fare_amount") > 0) &
    (col("trip_distance") > 0) &
    (col("passenger_count") >= 1) &
    (col("passenger_count") <= 8)
)
```

### Metadata Management:
- Use Hive Metastore for schema management
- Document table schemas and transformations
- Version control for SQL scripts and Spark jobs

## 7. Compliance and Retention

### Data Retention Policy:
```sql
-- Set table retention period
ALTER TABLE taxi_analytics.period_taxi_aggregates 
SET TBLPROPERTIES ('retention.days'='90');

-- Create partitioned table for efficient deletion
CREATE TABLE taxi_analytics.period_taxi_aggregates_partitioned (
    total_fare DOUBLE,
    avg_distance DOUBLE,
    avg_fare DOUBLE,
    total_passengers BIGINT,
    avg_passengers DOUBLE
)
PARTITIONED BY (year INT, month INT)
STORED AS PARQUET;

-- Drop old partitions
ALTER TABLE taxi_analytics.period_taxi_aggregates_partitioned 
DROP IF EXISTS PARTITION (year=2023, month=1);
```

## 8. Testing Security Configuration

### Test RBAC:
```bash
# Try to access as ml_user (should succeed)
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000 -n ml_service_account \
  -e "SELECT * FROM taxi_analytics.period_taxi_aggregates LIMIT 5;"

# Try to insert as ml_user (should fail)
docker exec -it hive-server beeline -u jdbc:hive2://localhost:10000 -n ml_service_account \
  -e "INSERT INTO taxi_analytics.period_taxi_aggregates VALUES (...);"
```

### Test Encryption:
```bash
# Verify data is encrypted at rest
docker exec hadoop-namenode hdfs dfs -cat /user/hive/warehouse/encrypted/test.txt
```

### Review Audit Logs:
```bash
# Check who accessed data
docker exec hive-server grep "SELECT" /opt/hive/logs/operation/hiveserver2.log | tail -20
```

## 9. Security Checklist

- [x] Kafka SSL/TLS configured
- [ ] Hive RBAC roles created
- [ ] HDFS encryption zones configured
- [ ] Audit logging enabled
- [ ] Network segmentation implemented
- [ ] Data retention policies defined
- [ ] Access logs reviewed regularly
- [ ] Security testing completed

## 10. Troubleshooting

### HiveServer2 not starting:
```bash
docker logs hive-server
docker exec hive-server cat /opt/hive/logs/hiveserver2.log
```

### HDFS encryption issues:
```bash
docker exec hadoop-namenode hadoop key list -metadata
docker exec hadoop-namenode hdfs crypto -listZones
```

### Permission denied errors:
```bash
# Check HDFS permissions
docker exec hadoop-namenode hdfs dfs -ls -R /user/hive/warehouse/

# Fix permissions
docker exec hadoop-namenode hdfs dfs -chmod -R 755 /user/hive/warehouse/
```

## References

- [Apache Hive Security](https://cwiki.apache.org/confluence/display/Hive/SQL+Standard+Based+Hive+Authorization)
- [HDFS Encryption](https://hadoop.apache.org/docs/current/hadoop-project-dist/hadoop-hdfs/TransparentEncryption.html)
- [Kafka Security](https://kafka.apache.org/documentation/#security)
