#!/bin/sh
set -e

docker rm -f pg-khuyen-mai 2>/dev/null || true

docker run -d \
  --name pg-khuyen-mai \
  --restart unless-stopped \
  -p 5434:5432 \
  -e POSTGRES_DB=khuyenmai \
  -e POSTGRES_USER=km \
  -e POSTGRES_PASSWORD=km2026 \
  -v pgdata-km:/var/lib/postgresql/data \
  postgres:16-alpine
