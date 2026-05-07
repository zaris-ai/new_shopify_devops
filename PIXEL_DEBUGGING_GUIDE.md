# Pixel Tracking & WebSocket Debugging Guide

## ✅ Current Status

**Good News:** Your pixel tracking system is working! Here's what we verified:

1. ✅ **Backend is running** - Django + Daphne on port 8000
2. ✅ **Pixel endpoint works** - Events are being received and saved
3. ✅ **Database is working** - Events are persisted in CustomerSession and PixelEvent tables
4. ✅ **WebSocket connects** - Real-time connection established successfully
5. ✅ **Redis is running** - Caching layer operational

## ❓ The Issue

The WebSocket connects, but **no data appears in the frontend dashboard** because:

### Root Cause

You need to actually **send pixel events** from a Shopify storefront (or test page) for data to appear. The WebSocket connection alone doesn't create data - it only broadcasts events when they occur.

## 🧪 Testing Instructions

### Step 1: Send Test Pixel Events

I've created two HTML test files for you. Open them in your browser:

**File 1: `test-pixel-tracking.html`** - Simulate Shopify pixel events
```bash
open /Users/hamidba/Documents/full_stack/shopify/deploy_infra/test-pixel-tracking.html
```

This page allows you to:
- Send individual pixel events (page views, product views, add to cart, etc.)
- Send a complete customer journey simulation
- See real-time responses from the backend

**Actions to take:**
1. Click "Test Backend Connection" to verify
2. Click buttons to send events:
   - Page View
   - Product View  
   - Add to Cart
   - Checkout Started
3. Or click "Send Multiple Events (Journey)" to send a complete flow

**File 2: `test-frontend-dashboard.html`** - Debug frontend API calls
```bash
open /Users/hamidba/Documents/full_stack/shopify/deploy_infra/test-frontend-dashboard.html
```

This page lets you:
- Test API endpoints directly
- Test WebSocket connection
- See exactly what data is being returned

**Actions to take:**
1. Click "Setup Mock Auth" (only needed for dev)
2. Click "Test Active Sessions" - Should show your test session
3. Click "Test Hot Products" - Should show products you viewed
4. Click "Test WebSocket" - Should connect and receive updates

### Step 2: Check Django Admin

Open Django Admin to see all pixel data:
```bash
open http://localhost:8000/admin/
```

Navigate to:
- **Customer Analyze > Customer Sessions** - See all active sessions
- **Customer Analyze > Pixel Events** - See all tracked events
- **Customer Analyze > Product Interactions** - See product-level metrics

### Step 3: Check Frontend Dashboard

Open your actual frontend dashboard:
```bash
open http://localhost:3000
```

Navigate to the **Pixel Analytics** section. You should now see:
- Active sessions (if sent in last 30 minutes)
- Hot products (if viewed in last hour)
- Real-time event stream (when new events occur)

## 🔍 Verification Steps

### 1. Verify Backend Receives Events

```bash
# Send a test event
curl -X POST http://localhost:8000/api/analytics/customer/pixel/track/ \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: dev-shop.myshopify.com" \
  -d '{
    "session_id": "manual-test-' + $(date +%s) + '",
    "event_type": "product_view",
    "product_id": "123456789",
    "product_title": "Manual Test Product",
    "product_price": 99.99,
    "device_type": "desktop"
  }'

# Expected response:
# {"success":true,"event_id":XXX,"event_type":"product_view","timestamp":"..."}
```

### 2. Verify Data in Database

```bash
docker exec shopify_backend python manage.py shell -c "
from customer_analyze.models import CustomerSession, PixelEvent
print(f'Total sessions: {CustomerSession.objects.count()}')
print(f'Total events: {PixelEvent.objects.count()}')
print(f'Active sessions (30min): {CustomerSession.objects.filter(is_active=True).count()}')
"
```

### 3. Verify API Returns Data

```bash
# Check active sessions
curl -s "http://localhost:8000/api/analytics/customer/pixel/active-sessions/?minutes=30" \
  -H "X-Shopify-Shop-Domain: dev-shop.myshopify.com" | python3 -m json.tool

# Check hot products  
curl -s "http://localhost:8000/api/analytics/customer/pixel/hot-products/?hours=1" \
  -H "X-Shopify-Shop-Domain: dev-shop.myshopify.com" | python3 -m json.tool
```

### 4. Check WebSocket Logs

```bash
# Watch backend logs for WebSocket activity
docker logs -f shopify_backend | grep -i "websocket\|pixel\|analytics"
```

## 📊 Understanding the Data Flow

```
Shopify Storefront (Pixel)
    ↓
    ↓ POST /api/analytics/customer/pixel/track/
    ↓
Django Backend
    ↓
    ├─→ Save to Database (CustomerSession, PixelEvent)
    ├─→ Update Cache (Redis)
    └─→ Broadcast to WebSocket (Channel Layer)
            ↓
        Frontend Dashboard
            ↓
        Real-time Updates!
```

## 🚀 Production Setup

For production with real Shopify stores:

### 1. Install Shopify Web Pixel

Copy `shopify-pixel-extension.js` to your Shopify Admin:
1. Go to Settings > Customer events > Add custom pixel
2. Paste the pixel code
3. Update the backend URL to your production URL
4. Save and activate

### 2. Install Real-time Widget (Optional)

Add `shopify-realtime-recommendation-widget.js` to your theme:
1. Edit your theme code
2. Add as a new asset or in theme.liquid
3. Widget will show bundle recommendations in real-time

## 🔧 Troubleshooting

### Issue: WebSocket connects but no updates

**Cause:** No events are being sent
**Solution:** Send test events using test-pixel-tracking.html

### Issue: Frontend shows "No data"

**Cause:** Events were sent too long ago (outside time range)
**Solution:** 
- Send fresh events using test page
- Adjust time range in dashboard filters

### Issue: Events not saving to database

**Cause:** Authentication issue with shop
**Solution:**
- Verify shop exists: `docker exec shopify_backend python manage.py shell -c "from store.models import Shop; print(list(Shop.objects.values_list('shopify_domain', flat=True)))"`
- Use correct shop domain in X-Shopify-Shop-Domain header

### Issue: WebSocket won't connect

**Cause:** Daphne not running or wrong URL
**Solution:**
- Check backend is running: `docker ps | grep shopify_backend`
- Verify WebSocket URL uses correct protocol (ws:// for HTTP, wss:// for HTTPS)
- Check CORS settings allow WebSocket connections

## 📝 Next Steps

1. **Test the system** using the HTML test files
2. **Send multiple events** to populate the dashboard
3. **Check Django Admin** to verify data is saved
4. **Open frontend dashboard** to see real-time updates
5. **Monitor WebSocket** connection status

## 🎯 Expected Results

After sending test events, you should see:

**In Django Admin:**
- Multiple CustomerSession entries
- Multiple PixelEvent entries  
- ProductInteraction entries for viewed products

**In Frontend Dashboard:**
- Active sessions count > 0
- Hot products list populated
- Real-time event stream showing recent activities
- Conversion funnel with data
- Cart abandonment metrics

**WebSocket behavior:**
- Connects immediately on page load
- Receives "analytics_update" every 5 seconds
- Receives "pixel_event" when significant events occur (add to cart, checkout)

## ✅ Success Criteria

Your system is working correctly if:

1. ✅ Test events return `{"success": true, "event_id": ...}`
2. ✅ Events appear in Django Admin within seconds
3. ✅ API endpoints return data: `{"count": X, "sessions": [...]}`
4. ✅ WebSocket receives messages: `{"type": "analytics_update", ...}`
5. ✅ Frontend dashboard displays active sessions and hot products

---

**Current System Status:** ✅ **WORKING**

The system is functional. You just need to send events for data to appear!

Use the test HTML files I created to verify everything end-to-end.
