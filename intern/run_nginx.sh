#!/bin/sh
set -e

docker rm -f trang-gioi-thieu 2>/dev/null || true

docker run -d \
  --name trang-gioi-thieu \
  --restart unless-stopped \
  -p 8082:80 \
  -v "$(pwd)/intern/site:/usr/share/nginx/html:ro" \
  nginx:1.27-alpine
