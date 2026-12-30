FROM python:3.12-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .

ENV APP_HOST=0.0.0.0
ENV AUTO_SEED=1
ENV AUTO_SEED_INTERVAL_SECONDS=5
ENV SAMPLE_LOG_FILE=/app/logs/sample-app.log
ENV AWS_ENDPOINT_URL=https://127.0.0.1:9297
ENV AWS_REGION=us-east-1
ENV AWS_SHARED_CREDENTIALS_FILE=/home/emulator/.aws/emulator/9297/emulator_credentials
ENV AWS_CONFIG_FILE=/home/emulator/.aws/emulator/9297/config
ENV AWS_CA_BUNDLE=/home/emulator/.aws/emulator/9297/ca.pem
ENV AWS_EC2_METADATA_DISABLED=true
ENV AWS_DISABLE_HOST_PREFIX_INJECTION=true

CMD ["python", "-u", "app.py"]
