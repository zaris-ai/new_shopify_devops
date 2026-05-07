#!/bin/bash

# Quick WebSocket & Pixel Verification Script
# Run after deployment to verify everything is working

echo "🔍 WebSocket & Pixel Setup Verification"
echo "========================================"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() {
    echo -e "${GREEN}✅ $1${NC}"
}

fail() {
    echo -e "${RED}❌ $1${NC}"
}

warn() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Check if docker compose is available
if docker compose version >/dev/null 2>&1; then
    DOCKER_COMPOSE="docker compose"
else
    DOCKER_COMPOSE="docker-compose"
fi

echo "1. Checking Docker Services..."
echo "------------------------------"

# Check if all services are running
if $DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -q "backend.*Up"; then
    pass "Backend (Gunicorn) is running on port 8003"
else
    fail "Backend is NOT running!"
fi

if $DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -q "daphne.*Up"; then
    pass "Daphne (WebSocket) is running on port 8004"
else
    fail "Daphne is NOT running! WebSocket won't work!"
    warn "Fix: docker compose -f docker-compose.prod.yml restart daphne"
fi

if $DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -q "frontend.*Up"; then
    pass "Frontend is running on port 3001"
else
    fail "Frontend is NOT running!"
fi

if $DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -q "redis.*Up"; then
    pass "Redis is running"
else
    fail "Redis is NOT running! WebSocket and caching won't work!"
fi

echo ""
echo "2. Checking Configuration Files..."
echo "----------------------------------"

# Check if widget file has correct domain
if grep -q "api.arkaanalyzer.com" shopify-realtime-recommendation-widget.js; then
    pass "Widget WebSocket URL is correct"
else
    fail "Widget still has wrong domain!"
    warn "Should be: api.arkaanalyzer.com (not pi.arkaanalyzer.com)"
fi

# Check frontend WebSocket URL
if grep -q "wss://api.arkaanalyzer.com\|ws://api.arkaanalyzer.com" front/src/pages/RealTimeAnalytics.jsx; then
    pass "Frontend WebSocket URL is correct"
else
    fail "Frontend WebSocket URL needs updating!"
fi

# Check Nginx config for WebSocket support
if [ -f "/etc/nginx/sites-available/shopify-app" ]; then
    if sudo grep -q "location /ws/" /etc/nginx/sites-available/shopify-app 2>/dev/null; then
        pass "Nginx has WebSocket support configured"
    else
        fail "Nginx config missing WebSocket location!"
        warn "Run: sudo cp nginx-production.conf /etc/nginx/sites-available/shopify-app"
    fi
else
    warn "Nginx config file not found (may need manual setup)"
fi

echo ""
echo "3. Testing Connections..."
echo "-------------------------"

# Test backend HTTP
if curl -s -I http://localhost:8003/api/shop/settings/ | grep -q "HTTP"; then
    pass "Backend HTTP API responding on port 8003"
else
    fail "Backend not responding on port 8003"
fi

# Test Daphne
if timeout 2 curl -s http://localhost:8004 >/dev/null 2>&1; then
    pass "Daphne responding on port 8004"
else
    warn "Daphne port check inconclusive (may be normal for WebSocket-only)"
fi

# Test frontend
if curl -s -I http://localhost:3001 | grep -q "HTTP"; then
    pass "Frontend responding on port 3001"
else
    fail "Frontend not responding on port 3001"
fi

# Test public HTTPS API
if curl -s -I https://api.arkaanalyzer.com/api/shop/settings/ 2>/dev/null | grep -q "HTTP"; then
    pass "Public API endpoint accessible (https://api.arkaanalyzer.com)"
else
    warn "Public API endpoint not accessible (may need to configure DNS/SSL)"
fi

# Test public frontend
if curl -s -I https://arkaanalyzer.com 2>/dev/null | grep -q "HTTP"; then
    pass "Public frontend accessible (https://arkaanalyzer.com)"
else
    warn "Public frontend not accessible (may need to configure DNS/SSL)"
fi

echo ""
echo "4. Checking Docker Compose Configuration..."
echo "-------------------------------------------"

if grep -q "daphne:" docker-compose.prod.yml; then
    pass "docker-compose.prod.yml has Daphne service"
else
    fail "docker-compose.prod.yml missing Daphne service!"
fi

if grep -q "8004:8000" docker-compose.prod.yml; then
    pass "Daphne port mapping is correct (8004:8000)"
else
    fail "Daphne port mapping is wrong or missing!"
fi

echo ""
echo "5. Final Status"
echo "---------------"

# Count issues
backend_ok=$($DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -c "backend.*Up" || echo "0")
daphne_ok=$($DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -c "daphne.*Up" || echo "0")
redis_ok=$($DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -c "redis.*Up" || echo "0")

if [ "$backend_ok" = "1" ] && [ "$daphne_ok" = "1" ] && [ "$redis_ok" = "1" ]; then
    echo ""
    pass "🎉 All critical services are running!"
    echo ""
    echo "Next steps:"
    echo "1. Visit https://arkaanalyzer.com/realtime"
    echo "2. Open browser console (F12)"
    echo "3. Should see: ✅ WebSocket connected"
    echo ""
    echo "To test WebSocket manually:"
    echo "  wscat -c 'wss://api.arkaanalyzer.com/ws/analytics/?shop=test-shop.myshopify.com'"
else
    echo ""
    fail "Some services are not running!"
    echo ""
    echo "Check logs:"
    echo "  docker compose -f docker-compose.prod.yml logs backend"
    echo "  docker compose -f docker-compose.prod.yml logs daphne"
    echo ""
    echo "Restart services:"
    echo "  docker compose -f docker-compose.prod.yml restart"
fi

echo ""
echo "📚 For more details see:"
echo "  - WEBSOCKET_PIXEL_PRODUCTION_SETUP.md"
echo "  - DEPLOYMENT_CHECKLIST_WEBSOCKET.md"
echo ""
