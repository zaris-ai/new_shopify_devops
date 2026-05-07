#!/bin/bash
# Test WebSocket Connection for Real-Time Analytics

echo "=================================================="
echo "🔌 Testing WebSocket Connection"
echo "=================================================="
echo ""

# Test 1: Check if Daphne is running
echo "1️⃣ Checking Daphne WebSocket server..."
if docker compose -f docker-compose.prod.yml ps daphne | grep -q "Up"; then
    echo "   ✅ Daphne is running"
else
    echo "   ❌ Daphne is not running"
    exit 1
fi
echo ""

# Test 2: Check if Redis is running (needed for WebSocket channels)
echo "2️⃣ Checking Redis (WebSocket channel layer)..."
if docker compose -f docker-compose.prod.yml ps redis | grep -q "healthy"; then
    echo "   ✅ Redis is healthy"
else
    echo "   ⚠️  Redis may not be ready"
fi
echo ""

# Test 3: Check WebSocket endpoint
echo "3️⃣ Testing WebSocket endpoint (HTTP upgrade)..."
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" \
    -H "Connection: Upgrade" \
    -H "Upgrade: websocket" \
    -H "Sec-WebSocket-Version: 13" \
    -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" \
    http://localhost:8004/ws/analytics/?shop=test-shop.myshopify.com)

if [ "$RESPONSE" = "101" ] || [ "$RESPONSE" = "400" ] || [ "$RESPONSE" = "403" ]; then
    echo "   ✅ WebSocket endpoint is responding (HTTP $RESPONSE)"
    echo "   ℹ️  Note: 400/403 is expected for test connection without proper auth"
else
    echo "   ℹ️  WebSocket endpoint returned HTTP $RESPONSE"
fi
echo ""

# Test 4: Check if frontend can be accessed
echo "4️⃣ Testing Frontend accessibility..."
FRONTEND_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3001)
if [ "$FRONTEND_STATUS" = "200" ]; then
    echo "   ✅ Frontend is accessible (HTTP $FRONTEND_STATUS)"
else
    echo "   ❌ Frontend returned HTTP $FRONTEND_STATUS"
fi
echo ""

# Test 5: Check backend API
echo "5️⃣ Testing Backend API..."
BACKEND_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8003/api/health/)
if [ "$BACKEND_STATUS" = "200" ]; then
    echo "   ✅ Backend API is responding (HTTP $BACKEND_STATUS)"
else
    echo "   ⚠️  Backend API returned HTTP $BACKEND_STATUS"
fi
echo ""

echo "=================================================="
echo "📊 Summary"
echo "=================================================="
echo ""
echo "Your application is ready to test!"
echo ""
echo "🌐 Access Points:"
echo "   • Frontend:        http://localhost:3001"
echo "   • Backend API:     http://localhost:8003"
echo "   • WebSocket:       ws://localhost:8004"
echo ""
echo "🧪 Testing Steps:"
echo ""
echo "1. Open your browser to: http://localhost:3001"
echo "2. Navigate to Real-Time Analytics page"
echo "3. Open browser console (F12)"
echo "4. Check for:"
echo "   ✅ No postMessage errors"
echo "   ✅ WebSocket shows 'Connected'"
echo "   ✅ Connection log shows successful connection"
echo ""
echo "5. To test on production (hamidbastore.shopify.com):"
echo "   • Open storefront in browser"
echo "   • Check console for postMessage errors"
echo "   • Should see clean console with pixel tracking"
echo ""
echo "=================================================="
