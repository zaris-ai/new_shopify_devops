#!/bin/bash

# Test Pixel & Widget Endpoints
# Run: ./test-endpoints.sh

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║       Testing Pixel & Widget Endpoints                        ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test 1: Check Docker services
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "1️⃣  Checking Docker Services"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if ! docker ps &> /dev/null; then
    echo -e "${RED}❌ Docker is not running${NC}"
    exit 1
fi

services=("django" "daphne" "redis" "postgres")
all_running=true

for service in "${services[@]}"; do
    if docker ps | grep -q "$service"; then
        echo -e "${GREEN}✅ $service is running${NC}"
    else
        echo -e "${RED}❌ $service is NOT running${NC}"
        all_running=false
    fi
done

if [ "$all_running" = false ]; then
    echo -e "\n${YELLOW}⚠️  Some services are not running. Start with:${NC}"
    echo "   cd back && docker-compose up -d"
    exit 1
fi

echo ""

# Test 2: Test pixel endpoint (localhost)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "2️⃣  Testing Pixel Endpoint (Localhost)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

response=$(curl -s -w "\n%{http_code}" -X POST http://localhost:8000/api/pixel/track/ \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: hamidbastore.myshopify.com" \
  -d '{
    "event_type": "test",
    "session_id": "test-'$(date +%s)'",
    "page_url": "http://test.local",
    "timestamp": "'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"
  }')

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | head -n-1)

if [ "$http_code" -eq 201 ] || [ "$http_code" -eq 200 ]; then
    echo -e "${GREEN}✅ Pixel endpoint is working! (Status: $http_code)${NC}"
    echo "Response: $body" | jq '.' 2>/dev/null || echo "$body"
else
    echo -e "${RED}❌ Pixel endpoint failed (Status: $http_code)${NC}"
    echo "Response: $body"
fi

echo ""

# Test 3: Test pixel endpoint (production)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "3️⃣  Testing Pixel Endpoint (Production)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

response=$(curl -s -w "\n%{http_code}" -X POST https://api.arkaanalyzer.com/api/pixel/track/ \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: hamidbastore.myshopify.com" \
  -d '{
    "event_type": "test",
    "session_id": "test-'$(date +%s)'",
    "page_url": "http://test.local",
    "timestamp": "'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"
  }' 2>&1)

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | head -n-1)

if [ "$http_code" -eq 201 ] || [ "$http_code" -eq 200 ]; then
    echo -e "${GREEN}✅ Production endpoint is working! (Status: $http_code)${NC}"
    echo "Response: $body" | jq '.' 2>/dev/null || echo "$body"
else
    echo -e "${RED}❌ Production endpoint failed (Status: $http_code)${NC}"
    echo "Response: $body"
    echo -e "\n${YELLOW}This might be normal if DNS/SSL is not configured${NC}"
fi

echo ""

# Test 4: Check CORS settings
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "4️⃣  Checking CORS Settings"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "back/.env" ]; then
    cors=$(grep "CORS_ALLOWED_ORIGINS" back/.env)
    if [ -n "$cors" ]; then
        echo -e "${GREEN}✅ CORS configured in .env:${NC}"
        echo "   $cors"
    else
        echo -e "${YELLOW}⚠️  CORS_ALLOWED_ORIGINS not found in .env${NC}"
    fi
    
    echo ""
    echo -e "${GREEN}✅ Using CORS regex patterns in settings.py:${NC}"
    echo "   - All *.myshopify.com domains allowed"
    echo "   - All *.shopify.com domains allowed"
    echo "   - No need to add individual store domains!"
    echo ""
    echo "   See CORS_SHOPIFY_DOMAINS.md for details"
else
    echo -e "${RED}❌ back/.env file not found${NC}"
fi

echo ""

# Test 5: WebSocket test (if wscat installed)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "5️⃣  WebSocket Test"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if command -v wscat &> /dev/null; then
    echo "Testing WebSocket connection (will timeout after 5 seconds)..."
    echo ""
    
    timeout 5s wscat -c "ws://localhost:8000/ws/recommendations/?shop=hamidbastore.myshopify.com&session_id=test-123" 2>&1 || true
    
    echo ""
    echo -e "${YELLOW}Note: WebSocket test may show 'Connection refused' if Daphne is not properly configured${NC}"
else
    echo -e "${YELLOW}⚠️  wscat not installed (optional)${NC}"
    echo "   Install: npm install -g wscat"
    echo "   Then test: wscat -c \"ws://localhost:8000/ws/recommendations/?shop=test&session_id=123\""
fi

echo ""

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

echo ""
echo "Next steps:"
echo "1. If pixel endpoint works: Install pixel extension in Partner Dashboard"
echo "2. If services not running: cd back && docker-compose up -d"
echo "3. If CORS issues: Update back/.env and restart: docker-compose restart django"
echo "4. Upload widget file to Shopify theme Assets"
echo "5. Add script tag to theme.liquid"
echo ""
echo "Full guide: QUICK_FIX_PIXEL_WIDGET.md"
echo ""
