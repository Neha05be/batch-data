# PowerShell script to generate Kafka SSL certificates
# Requires Java keytool and OpenSSL to be installed and in PATH

Write-Host "Creating kafka-secrets directory..." -ForegroundColor Green
New-Item -ItemType Directory -Force -Path "kafka-secrets" | Out-Null

Write-Host "Generating Kafka keystore..." -ForegroundColor Green
keytool -keystore kafka-secrets/kafka.keystore.jks -alias localhost -validity 365 -genkey -keyalg RSA -storepass password -keypass password -dname "CN=localhost"

Write-Host "Generating self-signed CA..." -ForegroundColor Green
openssl req -new -x509 -keyout kafka-secrets/ca-key -out kafka-secrets/ca-cert -days 365 -subj "/CN=localhost" -passout pass:password

Write-Host "Importing CA to truststore..." -ForegroundColor Green
keytool -keystore kafka-secrets/kafka.truststore.jks -alias CARoot -import -file kafka-secrets/ca-cert -storepass password -noprompt

Write-Host "Generating client keystore..." -ForegroundColor Green
keytool -keystore kafka-secrets/client.keystore.jks -alias client -validity 365 -genkey -keyalg RSA -storepass password -keypass password -dname "CN=client"

Write-Host "Creating client certificate signing request..." -ForegroundColor Green
keytool -certreq -keystore kafka-secrets/client.keystore.jks -alias client -file client-csr -storepass password

Write-Host "Signing client certificate..." -ForegroundColor Green
openssl x509 -req -CA kafka-secrets/ca-cert -CAkey kafka-secrets/ca-key -in client-csr -out client-cert-signed -days 365 -CAcreateserial -passin pass:password

Write-Host "Importing CA root to client keystore..." -ForegroundColor Green
keytool -keystore kafka-secrets/client.keystore.jks -alias CARoot -import -file kafka-secrets/ca-cert -storepass password -noprompt

Write-Host "Importing signed certificate to client keystore..." -ForegroundColor Green
keytool -keystore kafka-secrets/client.keystore.jks -alias client -import -file client-cert-signed -storepass password -noprompt

Write-Host "`nDone! Kafka SSL certificates have been generated in the kafka-secrets directory." -ForegroundColor Cyan
Write-Host "Files created:" -ForegroundColor Cyan
Get-ChildItem -Path "kafka-secrets" | Format-Table Name, Length, LastWriteTime
