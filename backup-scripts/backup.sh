#!/bin/sh
set -e

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
PG_BASE_DIR="/tmp/pg_base_${TIMESTAMP}"
REDIS_RDB_TMP="/tmp/circuitverse_redis_${TIMESTAMP}.rdb"
REDIS_AOF_TMP="/tmp/circuitverse_redis_${TIMESTAMP}.aof"
S3_PREFIX="${S3_PREFIX:-daily/}"

echo "[$(date)] Starting incremental backup..."

# PostgreSQL incremental backup using pg_basebackup (PostgreSQL 17+)
echo "[$(date)] Backing up PostgreSQL (incremental)..."
mkdir -p "$PG_BASE_DIR"

# Find latest backup_manifest in S3 for incremental reference
LATEST_MANIFEST=$(aws s3 ls "s3://${S3_BUCKET}/${S3_PREFIX}pg_base/" --region "$S3_REGION" 2>/dev/null | grep backup_manifest | tail -1 | awk '{print $4}' || true)

if [ -n "$LATEST_MANIFEST" ] && [ "$LATEST_MANIFEST" != "PRE" ]; then
  echo "[$(date)] Found previous backup manifest: $LATEST_MANIFEST"
  aws s3 cp "s3://${S3_BUCKET}/${S3_PREFIX}pg_base/$LATEST_MANIFEST" "/tmp/${LATEST_MANIFEST}" --region "$S3_REGION" 2>/dev/null || true
  
  if [ -f "/tmp/${LATEST_MANIFEST}" ]; then
    echo "[$(date)] Running incremental pg_basebackup..."
    pg_basebackup -h "$POSTGRES_HOST" -U "$POSTGRES_USER" -D "$PG_BASE_DIR" -Ft -z -P --incremental -M "/tmp/${LATEST_MANIFEST}" 2>&1 | tail -20
  else
    echo "[$(date)] Manifest not found locally, falling back to full backup..."
    pg_basebackup -h "$POSTGRES_HOST" -U "$POSTGRES_USER" -D "$PG_BASE_DIR" -Ft -z -P 2>&1 | tail -20
  fi
else
  echo "[$(date)] No previous backup found, running full pg_basebackup..."
  pg_basebackup -h "$POSTGRES_HOST" -U "$POSTGRES_USER" -D "$PG_BASE_DIR" -Ft -z -P 2>&1 | tail -20
fi

# Upload PostgreSQL backup (tar.gz format from pg_basebackup)
echo "[$(date)] Uploading PostgreSQL backup to S3..."
for file in "$PG_BASE_DIR"/*; do
  [ -f "$file" ] && aws s3 cp "$file" "s3://${S3_BUCKET}/${S3_PREFIX}pg_base/$(basename "$file")" --region "$S3_REGION"
done
rm -rf "$PG_BASE_DIR"

# Redis backup - copy both RDB and AOF
echo "[$(date)] Backing up Redis (RDB + AOF)..."
# Trigger BGSAVE for RDB
redis-cli -h redis -p 6379 BGSAVE > /dev/null
LAST_SAVE=$(redis-cli -h redis -p 6379 LASTSAVE)
while [ "$(redis-cli -h redis -p 6379 LASTSAVE)" = "$LAST_SAVE" ]; do
  sleep 1
done

# Copy RDB from redis container via docker
CONTAINER_NAME="circuitverse-redis"
docker cp "${CONTAINER_NAME}:/data/dump.rdb" "$REDIS_RDB_TMP" 2>/dev/null || {
  redis-cli -h redis -p 6379 --rdb "$REDIS_RDB_TMP"
}

# Copy AOF file
docker cp "${CONTAINER_NAME}:/data/appendonly.aof" "$REDIS_AOF_TMP" 2>/dev/null || true

# Upload Redis backups
echo "[$(date)] Uploading Redis backups to S3..."
[ -f "$REDIS_RDB_TMP" ] && aws s3 cp "$REDIS_RDB_TMP" "s3://${S3_BUCKET}/${S3_PREFIX}$(basename "$REDIS_RDB_TMP")" --region "$S3_REGION"
[ -f "$REDIS_AOF_TMP" ] && aws s3 cp "$REDIS_AOF_TMP" "s3://${S3_BUCKET}/${S3_PREFIX}$(basename "$REDIS_AOF_TMP")" --region "$S3_REGION"
rm -f "$REDIS_RDB_TMP" "$REDIS_AOF_TMP"

# Delete backups older than 30 days
echo "[$(date)] Cleaning old backups (older than 30 days)..."
aws s3 ls "s3://${S3_BUCKET}/${S3_PREFIX}" --region "$S3_REGION" --recursive | while read -r line; do
  FILE_DATE=$(echo "$line" | awk '{print $1}')
  FILE_NAME=$(echo "$line" | awk '{print $4}')
  if [ -n "$FILE_NAME" ] && [ "$FILE_NAME" != "PRE" ]; then
    FILE_EPOCH=$(date -d "$FILE_DATE" +%s 2>/dev/null || date -j -f "%Y-%m-%d" "$FILE_DATE" +%s 2>/dev/null)
    CUTOFF_EPOCH=$(date -d "30 days ago" +%s 2>/dev/null || date -j -v-30d +%s 2>/dev/null)
    if [ "$FILE_EPOCH" -lt "$CUTOFF_EPOCH" ]; then
      aws s3 rm "s3://${S3_BUCKET}/${S3_PREFIX}${FILE_NAME}" --region "$S3_REGION"
      echo "[$(date)] Deleted old backup: $FILE_NAME"
    fi
  fi
done

echo "[$(date)] Incremental backup complete"