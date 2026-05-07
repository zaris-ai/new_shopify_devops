#!/bin/bash

# Quick Fix for Migration Error
# This script fakes the problematic migration since the tables already exist

set -e

echo "🔧 Fixing migration issue..."
echo ""

# Check if docker compose is available
if docker compose version >/dev/null 2>&1; then
    DOCKER_COMPOSE="docker compose"
else
    DOCKER_COMPOSE="docker-compose"
fi

echo "Step 1: Faking the problematic migration..."
$DOCKER_COMPOSE -f docker-compose.prod.yml exec -T backend python manage.py migrate core 0008_pixel_tracking_models --fake

echo ""
echo "Step 2: Running any remaining migrations..."
$DOCKER_COMPOSE -f docker-compose.prod.yml exec -T backend python manage.py migrate

echo ""
echo "✅ Migration issue fixed!"
echo ""
echo "The migration has been marked as applied without actually running it,"
echo "since the tables already exist in your database."
echo ""
echo "You can now continue with your deployment."
