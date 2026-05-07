# Shopify Pixel Integration Guide

## 📡 Backend API Endpoints

All endpoints require authentication via `X-Shopify-Shop-Domain` header and `X-Shop-Access-Token`.

### Base URL
- **Production**: `https://api.arkaanalyzer.com/api/analytics/customer/`
- **Development**: `http://localhost:8000/api/analytics/customer/`

### Pixel Tracking Endpoints

#### 1. Track Pixel Event
```
POST /api/analytics/customer/pixel/track/
```

**Purpose**: Track customer behavior events from Shopify storefront

**Headers**:
```json
{
  "Content-Type": "application/json",
  "X-Shopify-Shop-Domain": "your-shop.myshopify.com"
}
```

**Request Body**:
```json
{
  "session_id": "abc-123-def",
  "event_type": "product_view|add_to_cart|checkout_started|checkout_completed",
  "customer_id": "123",
  "customer_email": "user@example.com",
  "product_id": "789",
  "product_title": "Cool Product",
  "product_price": 29.99,
  "variant_id": "456",
  "cart_total": 49.99,
  "cart_item_count": 2
}
```

**Response**:
```json
{
  "success": true,
  "event_id": 123,
  "event_type": "product_view",
  "timestamp": "2025-12-08T10:30:00Z"
}
```

#### 2. Get Bundle Recommendation
```
POST /api/analytics/customer/pixel/bundle-recommendation/
```

**Purpose**: Get AI-powered bundle recommendations for current session

**Request Body**:
```json
{
  "session_id": "abc-123-def",
  "product_id": "789"
}
```

**Response**:
```json
{
  "has_recommendation": true,
  "recommendation": {
    "id": 456,
    "trigger_product": {
      "id": "789",
      "title": "Main Product"
    },
    "bundle_products": [
      {
        "product_id": "790",
        "title": "Complementary Product",
        "price": 19.99,
        "reason": "Frequently bought together"
      }
    ],
    "discount_percent": 15.0,
    "bundle_value": 49.99,
    "savings": 7.50,
    "confidence_score": 0.85
  }
}
```

#### 3. Track Bundle Interaction
```
POST /api/analytics/customer/pixel/bundle-interaction/
```

**Purpose**: Track user interaction with bundle recommendations

**Request Body**:
```json
{
  "recommendation_id": 456,
  "action": "shown|clicked|accepted"
}
```

**Response**:
```json
{
  "success": true
}
```

#### 4. Get Active Sessions
```
GET /api/analytics/customer/pixel/active-sessions/?minutes=30
```

**Purpose**: Get currently active browsing sessions

**Query Parameters**:
- `minutes` (optional, default: 30) - Time window in minutes

**Response**:
```json
{
  "count": 5,
  "sessions": [
    {
      "session_id": "abc-123",
      "customer_email": "user@example.com",
      "page_views": 10,
      "cart_value": 49.99,
      "cart_items": 2,
      "products_viewed": 5,
      "last_activity": "2025-12-08T10:30:00Z",
      "device_type": "desktop",
      "customer_segment": "VIP",
      "intent_score": 85
    }
  ]
}
```

#### 5. Get Hot Products
```
GET /api/analytics/customer/pixel/hot-products/?hours=1
```

**Purpose**: Get trending products based on recent activity

**Query Parameters**:
- `hours` (optional, default: 1) - Time window in hours

**Response**:
```json
{
  "products": [
    {
      "product_id": "789",
      "product_title": "Trending Product",
      "view_count": 50,
      "add_to_cart_count": 15,
      "conversion_rate": 6.5
    }
  ],
  "timeframe_hours": 1
}
```

#### 6. Get Cart Abandonment Analytics
```
GET /api/analytics/customer/pixel/cart-abandonment/?hours=24
```

**Purpose**: Analyze cart abandonment patterns

**Query Parameters**:
- `hours` (optional, default: 24) - Time window in hours

**Response**:
```json
{
  "abandonment_rate": 65.5,
  "total_carts": 100,
  "abandoned_carts": 65,
  "recovered_carts": 10,
  "average_cart_value": 75.50
}
```

#### 7. Get Session Analytics
```
GET /api/analytics/customer/pixel/session-analytics/?session_id=abc-123
```

**Purpose**: Get detailed analytics for specific session

**Query Parameters**:
- `session_id` (required) - Session ID to analyze

**Response**:
```json
{
  "session_id": "abc-123",
  "duration_seconds": 450,
  "page_views": 12,
  "products_viewed": 8,
  "cart_value": 99.99,
  "events": [...]
}
```

#### 8. Get Product Affinity Matrix
```
GET /api/analytics/customer/pixel/product-affinity/?limit=20
```

**Purpose**: Get products frequently viewed together

**Query Parameters**:
- `limit` (optional, default: 20) - Maximum products

**Response**:
```json
{
  "matrix": [
    {
      "product_a": "789",
      "product_b": "790",
      "co_occurrence": 25,
      "affinity_score": 0.75
    }
  ]
}
```

#### 9. Get Conversion Funnel
```
GET /api/analytics/customer/pixel/conversion-funnel/?hours=24
```

**Purpose**: Get conversion funnel metrics

**Query Parameters**:
- `hours` (optional, default: 24) - Time window in hours

**Response**:
```json
{
  "page_views": 1000,
  "product_views": 500,
  "add_to_cart": 100,
  "checkout_started": 50,
  "checkout_completed": 25,
  "product_views_dropoff": 50.0,
  "add_to_cart_dropoff": 80.0
}
```

#### 10. Get Customer Journey Paths
```
GET /api/analytics/customer/pixel/journey-paths/
```

**Purpose**: Get common navigation paths

**Response**:
```json
{
  "paths": [
    {
      "path": ["home", "collection", "product", "cart"],
      "frequency": 150,
      "conversion_rate": 15.5
    }
  ]
}
```

#### 11. Get Live Segment Distribution
```
GET /api/analytics/customer/pixel/segment-distribution/
```

**Purpose**: Get real-time customer segment distribution

**Response**:
```json
{
  "segments": [
    {
      "segment": "VIP",
      "count": 25,
      "percentage": 35.5
    }
  ]
}
```

## 🔌 WebSocket Connection

### Analytics WebSocket
```
wss://api.arkaanalyzer.com/ws/analytics/?shop=your-shop.myshopify.com
```

**Purpose**: Real-time analytics updates

**Connection**:
```javascript
const ws = new WebSocket('wss://api.arkaanalyzer.com/ws/analytics/?shop=your-shop.myshopify.com');

ws.onopen = () => {
  console.log('✅ Connected');
};

ws.onmessage = (event) => {
  const data = JSON.parse(event.data);
  
  if (data.type === 'analytics_update') {
    // Periodic metrics update
    console.log('Active sessions:', data.data.active_sessions);
    console.log('Hot products:', data.data.hot_products);
  }
  
  if (data.type === 'pixel_event') {
    // Real-time event notification
    console.log('New event:', data.event_data);
  }
};
```

**Message Types Received**:

1. **analytics_update** (every 5 seconds)
```json
{
  "type": "analytics_update",
  "data": {
    "active_sessions": [...],
    "hot_products": [...],
    "timestamp": "2025-12-08T10:30:00Z"
  }
}
```

2. **pixel_event** (real-time)
```json
{
  "type": "pixel_event",
  "event_data": {
    "event_type": "add_to_cart",
    "product_title": "Product Name",
    "timestamp": "2025-12-08T10:30:15Z",
    "cart_total": 49.99
  }
}
```

3. **pong** (health check response)
```json
{
  "type": "pong",
  "timestamp": 1234567890
}
```

**Send Messages**:
```javascript
// Ping to keep connection alive
ws.send(JSON.stringify({
  type: 'ping',
  timestamp: Date.now()
}));

// Request immediate update
ws.send(JSON.stringify({
  type: 'request_update'
}));
```

## 📝 Integration Steps

### 1. Shopify Web Pixel Setup

1. Go to Shopify Admin → Settings → Customer events → Web pixels
2. Click "Add custom pixel"
3. Paste the code from `shopify-pixel-extension.js`
4. Update the shop domain in the code
5. Save and test

### 2. Theme Integration (Optional Widget)

1. Add `shopify-realtime-recommendation-widget.js` to your theme
2. Include in `theme.liquid` before `</body>`:
```liquid
<script src="{{ 'shopify-realtime-recommendation-widget.js' | asset_url }}" defer></script>
```

### 3. Frontend Dashboard

Access the pixel analytics dashboard at:
- **Production**: `https://arkaanalyzer.com/pixel`
- **Development**: `http://localhost:3000/pixel`

## 🔐 Authentication

All API requests require the `X-Shopify-Shop-Domain` header:

```javascript
headers: {
  'Content-Type': 'application/json',
  'X-Shopify-Shop-Domain': 'your-shop.myshopify.com'
}
```

The backend uses `ShopifyAuthentication` which:
1. Validates the shop domain
2. Retrieves the Shop instance
3. Sets `request.user` to the Shop model

## 🧪 Testing

### Test Pixel Tracking
```bash
curl -X POST https://api.arkaanalyzer.com/api/analytics/customer/pixel/track/ \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: your-shop.myshopify.com" \
  -d '{
    "session_id": "test-123",
    "event_type": "product_view",
    "product_id": "123",
    "product_title": "Test Product",
    "product_price": 29.99
  }'
```

### Test WebSocket
```javascript
// Browser console
const ws = new WebSocket('wss://api.arkaanalyzer.com/ws/analytics/?shop=your-shop.myshopify.com');
ws.onmessage = (e) => console.log(JSON.parse(e.data));
```

## 📊 Event Types Supported

- `page_view` - Page visited
- `product_view` - Product page viewed
- `collection_view` - Collection page viewed
- `search` - Search performed
- `add_to_cart` - Product added to cart
- `remove_from_cart` - Product removed from cart
- `checkout_started` - Checkout initiated
- `checkout_completed` - Purchase completed
- `payment_info_submitted` - Payment info entered

## 🚨 Error Handling

All endpoints return consistent error responses:

```json
{
  "success": false,
  "error": "Error message here"
}
```

HTTP Status Codes:
- `200` - Success
- `201` - Created
- `400` - Bad Request
- `404` - Not Found
- `500` - Server Error

## 📈 Rate Limits

- API requests: 100 requests/minute per shop
- WebSocket connections: 10 concurrent connections per shop
- Event tracking: No limit (buffered and processed asynchronously)

## 🔧 Configuration

Update shop domain in JavaScript files:
```javascript
const shopDomain = 'your-shop.myshopify.com';
```

Update API base URL for development:
```javascript
const API_BASE = 'http://localhost:8000/api/analytics/customer/';
const WS_BASE = 'ws://localhost:8000/ws/analytics/';
```

## 📚 Additional Resources

- **API Documentation**: `https://api.arkaanalyzer.com/api/schema/swagger-ui/`
- **Frontend Dashboard**: `https://arkaanalyzer.com/pixel`
- **Backend Admin**: `https://api.arkaanalyzer.com/admin/`

---

**Last Updated**: December 8, 2025
**Version**: 1.0.0
