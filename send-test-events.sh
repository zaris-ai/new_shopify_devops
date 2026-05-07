#!/bin/bash
# Send test pixel events to populate dashboard

SESSION_ID="demo-session-$(date +%s)"
SHOP="dev-shop.myshopify.com"
URL="http://localhost:8000/api/analytics/customer/pixel/track/"

echo "📤 Sending test pixel events..."
echo "Session: $SESSION_ID"
echo "Shop: $SHOP"
echo ""

# Page view
echo "1. Sending Page View..."
curl -s -X POST "$URL" \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: $SHOP" \
  -d "{
    \"session_id\": \"$SESSION_ID\",
    \"event_type\": \"page_view\",
    \"page_url\": \"https://test-shop.com/\",
    \"page_title\": \"Home Page\",
    \"device_type\": \"desktop\"
  }" | python3 -m json.tool

sleep 1

# Product view 1
echo ""
echo "2. Sending Product View (Premium Headphones)..."
curl -s -X POST "$URL" \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: $SHOP" \
  -d "{
    \"session_id\": \"$SESSION_ID\",
    \"event_type\": \"product_view\",
    \"product_id\": \"prod-headphones-001\",
    \"product_title\": \"Premium Wireless Headphones\",
    \"product_price\": 199.99,
    \"device_type\": \"desktop\"
  }" | python3 -m json.tool

sleep 1

# Product view 2
echo ""
echo "3. Sending Product View (Smart Watch)..."
curl -s -X POST "$URL" \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: $SHOP" \
  -d "{
    \"session_id\": \"$SESSION_ID\",
    \"event_type\": \"product_view\",
    \"product_id\": \"prod-watch-002\",
    \"product_title\": \"Smart Watch Series 5\",
    \"product_price\": 299.99,
    \"device_type\": \"desktop\"
  }" | python3 -m json.tool

sleep 1

# Add to cart
echo ""
echo "4. Sending Add to Cart..."
curl -s -X POST "$URL" \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: $SHOP" \
  -d "{
    \"session_id\": \"$SESSION_ID\",
    \"event_type\": \"add_to_cart\",
    \"product_id\": \"prod-headphones-001\",
    \"product_title\": \"Premium Wireless Headphones\",
    \"product_price\": 199.99,
    \"quantity\": 1,
    \"cart_total\": 199.99,
    \"cart_items\": [{
      \"product_id\": \"prod-headphones-001\",
      \"quantity\": 1,
      \"price\": 199.99
    }],
    \"device_type\": \"desktop\"
  }" | python3 -m json.tool

sleep 1

# Checkout started
echo ""
echo "5. Sending Checkout Started..."
curl -s -X POST "$URL" \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: $SHOP" \
  -d "{
    \"session_id\": \"$SESSION_ID\",
    \"event_type\": \"checkout_started\",
    \"checkout_token\": \"checkout-${SESSION_ID}\",
    \"cart_total\": 199.99,
    \"cart_item_count\": 1,
    \"device_type\": \"desktop\"
  }" | python3 -m json.tool

echo ""
echo "✅ Test events sent successfully!"
echo ""
echo "📊 Now check:"
echo "   - Django Admin: http://localhost:8000/admin/"
echo "   - Frontend Dashboard: http://localhost:3000"
echo "   - API: curl http://localhost:8000/api/analytics/customer/pixel/active-sessions/ -H 'X-Shopify-Shop-Domain: $SHOP'"
