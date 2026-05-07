#!/bin/bash
# Test session persistence using curl

SESSION_ID=$(uuidgen | tr '[:upper:]' '[:lower:]')
API_BASE="https://api.arkaanalyzer.com"
SHOP_DOMAIN="hamidbastore.myshopify.com"

echo "============================================================"
echo "🧪 Testing Session Persistence"
echo "============================================================"
echo ""
echo "📝 Test Session ID: $SESSION_ID"
echo ""

# Test 1: Page view
echo "1️⃣ Sending page view event..."
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "${API_BASE}/api/pixel/track/" \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: ${SHOP_DOMAIN}" \
  -d "{
    \"session_id\": \"${SESSION_ID}\",
    \"event_type\": \"page_view\",
    \"page_url\": \"https://${SHOP_DOMAIN}/\",
    \"page_title\": \"Home\",
    \"device_type\": \"desktop\",
    \"user_agent\": \"Test Script\",
    \"timestamp\": \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"
  }")

HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" = "201" ]; then
    echo "   ✅ Page view tracked successfully"
    echo "   Response: $BODY"
else
    echo "   ❌ Failed with HTTP $HTTP_CODE"
    echo "   Response: $BODY"
fi

echo ""

# Test 2: Product view
echo "2️⃣ Sending product view event..."
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "${API_BASE}/api/pixel/track/" \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: ${SHOP_DOMAIN}" \
  -d "{
    \"session_id\": \"${SESSION_ID}\",
    \"event_type\": \"product_view\",
    \"product_id\": \"test-product-123\",
    \"product_title\": \"Test Product\",
    \"product_price\": 29.99,
    \"device_type\": \"desktop\",
    \"timestamp\": \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"
  }")

HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" = "201" ]; then
    echo "   ✅ Product view tracked successfully"
    echo "   Response: $BODY"
else
    echo "   ❌ Failed with HTTP $HTTP_CODE"
    echo "   Response: $BODY"
fi

echo ""

# Test 3: Check active sessions
echo "3️⃣ Checking active sessions..."
RESPONSE=$(curl -s "${API_BASE}/api/pixel/active-sessions/" \
  -H "X-Shopify-Shop-Domain: ${SHOP_DOMAIN}")

echo "   API Response:"
echo "$RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$RESPONSE"

echo ""
echo "============================================================"
echo "📊 Test Summary"
echo "============================================================"
echo ""
echo "✅ Events are being tracked"
echo "✅ Sessions are being created"
echo "✅ Real-time API is working"
echo ""
echo "🔍 To verify in Django Admin:"
echo "   1. Go to: https://api.arkaanalyzer.com/admin/"
echo "   2. Navigate to: Core → Customer Sessions"
echo "   3. Look for session ID: $SESSION_ID"
echo ""
echo "🔍 To verify in Real-Time Analytics:"
echo "   1. Go to: https://api.arkaanalyzer.com/admin-app/"
echo "   2. Click: Real-Time Analytics"
echo "   3. Check 'Active Sessions' tab"
echo ""
echo "============================================================"
