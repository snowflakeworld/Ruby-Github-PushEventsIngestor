#!/bin/bash
set -e

# Remove stale puma pid
rm -f /app/tmp/pids/server.pid

# Wait for Postgres
until pg_isready -h "${DATABASE_HOST:-db}" -p "${DATABASE_PORT:-5432}" -U "${POSTGRES_USER:-postgres}"; do
  echo "[entrypoint] Waiting for PostgreSQL..."
  sleep 2
done

# Auto-create and migrate DB (idempotent)
bundle exec rails db:create db:migrate 2>&1 | grep -v "already exists" || true

exec "$@"