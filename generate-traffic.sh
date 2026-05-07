#!/bin/bash
# Generate continuous test traffic for pixel analytics dashboard
# This simulates multiple customers browsing your store

SHOP="dev-shop.myshopify.com"
URL="http://localhost:8000/api/analytics/customer/pixel/track/"

# Product catalog
declare -a PRODUCTS=(
  "prod-headphones-001:Premium Wireless Headphones:199.99"
  "prod-watch-002:Smart Watch Series 5:299.99"
  "prod-laptop-003:MacBook Pro 16:2499.99"
  "prod-phone-004:iPhone 15 Pro:999.99"
  "prod-tablet-005:iPad Air:599.99"
  "prod-camera-006:DSLR Camera 4K:1299.99"
  "prod-speaker-007:Bluetooth Speaker:149.99"
  "prod-keyboard-008:Mechanical Keyboard:179.99"
)

# Event types weighted by frequency
send_random_event() {
  local session_id=$1
  local event_num=$2
  
  # Pick random product
  local product_index=$((RANDOM % ${#PRODUCTS[@]}))
  local product_data="${PRODUCTS[$product_index]}"
  IFS=':' read -r prod_id prod_title prod_price <<< "$product_data"
  
  # Determine event type based on customer journey
  if [ $event_num -eq 1 ]; then
    # First event is always page view
    echo "  📄 Page View"
    curl -s -X POST "$URL" \
      -H "Content-Type: application/json" \
      -H "X-Shopify-Shop-Domain: $SHOP" \
      -d "{
        \"session_id\": \"$session_id\",
        \"event_type\": \"page_view\",
        \"page_url\": \"https://shop.com/\",
        \"page_title\": \"Home\",
        \"device_type\": \"desktop\"
      }" > /dev/null
  else
    # Random subsequent events
    local rand=$((RANDOM % 10))
    
    if [ $rand -lt 6 ]; then
      # 60% product view
      echo "  👁️  Product View: $prod_title"
      curl -s -X POST "$URL" \
        -H "Content-Type: application/json" \
        -H "X-Shopify-Shop-Domain: $SHOP" \
        -d "{
          \"session_id\": \"$session_id\",
          \"event_type\": \"product_view\",
          \"product_id\": \"$prod_id\",
          \"product_title\": \"$prod_title\",
          \"product_price\": $prod_price,
          \"device_type\": \"desktop\"
        }" > /dev/null
    elif [ $rand -lt 8 ]; then
      # 20% add to cart
      echo "  🛒 Add to Cart: $prod_title"
      curl -s -X POST "$URL" \
        -H "Content-Type: application/json" \
        -H "X-Shopify-Shop-Domain: $SHOP" \
        -d "{
          \"session_id\": \"$session_id\",
          \"event_type\": \"add_to_cart\",
          \"product_id\": \"$prod_id\",
          \"product_title\": \"$prod_title\",
          \"product_price\": $prod_price,
          \"quantity\": 1,
          \"cart_total\": $prod_price,
          \"device_type\": \"desktop\"
        }" > /dev/null
    elif [ $rand -lt 9 ]; then
      # 10% checkout started
      echo "  💳 Checkout Started"
      curl -s -X POST "$URL" \
        -H "Content-Type: application/json" \
        -H "X-Shopify-Shop-Domain: $SHOP" \
        -d "{
          \"session_id\": \"$session_id\",
          \"event_type\": \"checkout_started\",
          \"checkout_token\": \"checkout-$session_id\",
          \"cart_total\": $prod_price,
          \"cart_item_count\": 1,
          \"device_type\": \"desktop\"
        }" > /dev/null
    else
      # 10% search
      echo "  🔍 Search"
      curl -s -X POST "$URL" \
        -H "Content-Type: application/json" \
        -H "X-Shopify-Shop-Domain: $SHOP" \
        -d "{
          \"session_id\": \"$session_id\",
          \"event_type\": \"search\",
          \"search_query\": \"wireless\",
          \"device_type\": \"desktop\"
        }" > /dev/null
    fi
  fi
}

# Simulate a customer session
simulate_customer() {
  local customer_num=$1
  local session_id="customer-$customer_num-$(date +%s)"
  local num_events=$((RANDOM % 5 + 2))  # 2-6 events per session
  
  echo ""
  echo "👤 Customer $customer_num (Session: ${session_id:0:20}...)"
  echo "   Events: $num_events"
  
  for ((i=1; i<=num_events; i++)); do
    send_random_event "$session_id" $i
    sleep 0.5  # Small delay between events
  done
}

# Main loop
echo "🎯 Starting Pixel Traffic Generator"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Shop: $SHOP"
echo "Products: ${#PRODUCTS[@]} items in catalog"
echo ""
echo "Press Ctrl+C to stop"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

customer_count=0

if [ "$1" == "--once" ]; then
  # Run once with 3 customers
  for ((i=1; i<=3; i++)); do
    simulate_customer $i
    sleep 1
  done
  echo ""
  echo "✅ Done! Generated 3 customer sessions"
else
  # Continuous mode
  while true; do
    customer_count=$((customer_count + 1))
    simulate_customer $customer_count
    
    # Random delay between customers (2-5 seconds)
    delay=$((RANDOM % 4 + 2))
    sleep $delay
    
    # Show stats every 10 customers
    if [ $((customer_count % 10)) -eq 0 ]; then
      echo ""
      echo "📊 Stats: $customer_count customers simulated"
      echo "   Check dashboard: http://localhost:3000"
      echo ""
    fi
  done
fi
