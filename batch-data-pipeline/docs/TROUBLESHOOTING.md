# Docker Connectivity Issues - Troubleshooting Guide

## Current Issue
Docker cannot pull images from Docker Hub due to network connectivity issues.

## Error Observed
```
failed to resolve reference "docker.io/..."
context deadline exceeded
```

## Solutions

### Option 1: Fix Docker Desktop Network Settings

1. **Check Docker Desktop is running**
   - Open Docker Desktop
   - Ensure it's running and logged in

2. **Check Network Settings**
   - Docker Desktop → Settings → Resources → Network
   - Try switching between different network modes

3. **Check Proxy/VPN**
   - If behind a corporate proxy, configure it in Docker Desktop:
     - Settings → Resources → Proxies
   - If using VPN, try disabling temporarily

4. **Restart Docker Desktop**
   ```powershell
   # Restart Docker service
   Restart-Service -Name "com.docker.service"
   ```

### Option 2: Use Different Registry Mirror

Add registry mirrors in Docker Desktop:
- Settings → Docker Engine
- Add:
```json
{
  "registry-mirrors": [
    "https://mirror.gcr.io"
  ]
}
```

### Option 3: Pull Images Manually (When Connection Works)

When you have internet access, pre-pull all required images:

```powershell
# Kafka/Zookeeper
docker pull confluentinc/cp-zookeeper:7.5.0
docker pull confluentinc/cp-kafka:7.5.0

# Hadoop
docker pull apache/hadoop:3

# Hive
docker pull apache/hive:4.0.0

# Spark
docker pull bitnami/spark:3.5.3

# PostgreSQL (already have postgres:15)
# docker pull postgres:15
```

### Option 4: Use Pre-built Images (If Available in Your Registry)

If your organization has a private Docker registry:
1. Update docker-compose.yml to use your registry URLs
2. Example:
   ```yaml
   image: your-registry.com/confluentinc/cp-zookeeper:7.5.0
   ```

## Verify Docker Connectivity

Test basic Docker Hub connectivity:
```powershell
# Test if you can pull a small image
docker pull hello-world

# Check Docker daemon status
docker info

# Test DNS resolution
docker run --rm busybox nslookup docker.io
```

## Current Status

✅ Docker is installed and running
✅ PostgreSQL 15 is available locally
❌ Cannot pull images from Docker Hub (network/connectivity issue)

## Next Steps

1. **Fix network connectivity** using one of the solutions above
2. **Once connectivity is restored**, run:
   ```powershell
   docker-compose pull
   docker-compose up -d
   .\setup.ps1
   ```

## Alternative: Use Lightweight Docker Images

If network issues persist, consider using simpler alternatives:
- Use `wurstmeister/kafka` instead of Confluent images
- Use official `zookeeper` image
- Use `docker-hadoop` images from Big Data Europe

Would you like me to create an alternative docker-compose.yml with lighter images?
