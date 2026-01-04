#!/bin/sh
# Install required tools if not present
echo "Checking for required tools..."

if ! command -v keytool > /dev/null 2>&1; then
    echo "Installing OpenJDK (for keytool)..."
    sudo apt-get update && sudo apt-get install -y openjdk-11-jdk-headless
fi

if ! command -v openssl > /dev/null 2>&1; then
    echo "Installing OpenSSL..."
    sudo apt-get update && sudo apt-get install -y openssl
fi

echo "Creating kafka-secrets directory..."
mkdir -p kafka-secrets

echo "Generating Kafka keystore..."
keytool -keystore kafka-secrets/kafka.keystore.jks -alias localhost -validity 365 -genkey -keyalg RSA -storepass password -keypass password -dname "CN=localhost"

echo "Generating self-signed CA..."
openssl req -new -x509 -keyout kafka-secrets/ca-key -out kafka-secrets/ca-cert -days 365 -subj "/CN=localhost" -passout pass:password

echo "Importing CA to truststore..."
keytool -keystore kafka-secrets/kafka.truststore.jks -alias CARoot -import -file kafka-secrets/ca-cert -storepass password -noprompt

echo "Generating client keystore..."
keytool -keystore kafka-secrets/client.keystore.jks -alias client -validity 365 -genkey -keyalg RSA -storepass password -keypass password -dname "CN=client"

echo "Creating client certificate signing request..."
keytool -certreq -keystore kafka-secrets/client.keystore.jks -alias client -file client-csr -storepass password

echo "Signing client certificate..."
openssl x509 -req -CA kafka-secrets/ca-cert -CAkey kafka-secrets/ca-key -in client-csr -out client-cert-signed -days 365 -CAcreateserial -passin pass:password

echo "Importing CA root to client keystore..."
keytool -keystore kafka-secrets/client.keystore.jks -alias CARoot -import -file kafka-secrets/ca-cert -storepass password -noprompt

echo "Importing signed certificate to client keystore..."
keytool -keystore kafka-secrets/client.keystore.jks -alias client -import -file client-cert-signed -storepass password -noprompt

echo ""
echo "Done! Kafka SSL certificates have been generated in the kafka-secrets directory."
ls -lh kafka-secrets/
