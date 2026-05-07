#!/bin/bash

# Quick script to rebuild and restart frontend container
# Use this when you've updated frontend code

echo "🔄 Rebuilding Frontend Container"
echo "================================="
echo ""

# Check if docker compose is available
if docker compose version >/dev/null 2>&1; then
    DOCKER_COMPOSE="docker compose"
else
    DOCKER_COMPOSE="docker-compose"
fi

echo "1. Stopping frontend container..."
$DOCKER_COMPOSE -f docker-compose.prod.yml stop frontend
echo "   ✅ Stopped"
echo ""

echo "2. Rebuilding frontend (this may take a few minutes)..."
$DOCKER_COMPOSE -f docker-compose.prod.yml build --no-cache frontend
echo "   ✅ Built"
echo ""

echo "3. Starting frontend..."
$DOCKER_COMPOSE -f docker-compose.prod.yml up -d frontend
echo "   ✅ Started"
echo ""

echo "4. Checking status..."
sleep 3
$DOCKER_COMPOSE -f docker-compose.prod.yml ps frontend
echo ""

echo "✅ Frontend rebuild complete!"
echo ""
echo "Test it:"
echo "  1. Visit: https://arkaanalyzer.com/realtime"
echo "  2. Open browser console (F12)"
echo "  3. Should see: 'Connecting to WebSocket: wss://api.arkaanalyzer.com/ws/analytics/...'"
echo ""
