# Shopify Pixel Debugging - Production Store

## Issue
Your Shopify store (hamidbastore.myshopify.com) has the pixel installed, but events are not being received by the backend at https://api.arkaanalyzer.com

## Debugging Steps

### 1. Verify Pixel is Installed in Shopify Admin

**Check:**
1. Go to Shopify Admin: https://admin.shopify.com/store/hamidbastore
2. Navigate to: **Settings → Customer events → Custom pixels**
3. Verify your pixel is there and **PUBLISHED** (not draft)

**If not installed:**
- Click "Add custom pixel"
- Name it: "Smart Offers Analytics"
- Paste code from: `shopify-pixel-extension.js`
- Click "Save" and then "Publish"

---

### 2. Test Pixel in Browser Console

**Open your store in browser:**
```
https://hamidbastore.myshopify.com
```

**Open Browser DevTools (F12):**
- Go to **Console** tab
- Look for errors (red messages)
- Check for network requests to your backend

**Test if pixel is loaded:**
```javascript
// Check if analytics object exists
console.log('Analytics:', typeof analytics);

// Check session ID
console.log('Session ID:', sessionStorage.getItem('smart_offers_session_id'));
```

---

### 3. Check Network Requests

**In DevTools:**
1. Open **Network** tab
2. Filter by "XHR" or "Fetch"
3. Browse your store (view products, add to cart)
4. Look for requests to: `https://api.arkaanalyzer.com/api/analytics/customer/pixel/track/`

**What to check:**
- ✅ Requests are being made
- ✅ Status code is 201 (success) or 200
- ❌ Status code is 403 (authentication failed)
- ❌ Status code is 404 (endpoint not found)
- ❌ Status code is 500 (server error)
- ❌ CORS error in console

**Common issues:**
- **CORS Error**: Backend needs to allow your Shopify domain
- **403 Forbidden**: Shop not found in database or authentication issue
- **Network Error**: Backend is down or unreachable

---

### 4. Check Backend Logs

**Production backend logs:**
```bash
# SSH to your production server
ssh your-server

# Check Django logs
tail -f /path/to/logs/django.log

# Or check with journalctl if using systemd
journalctl -u shopify-backend -f

# Or docker logs if using Docker
docker logs -f shopify-backend
```

**Look for:**
- Incoming POST requests to `/api/analytics/customer/pixel/track/`
- Authentication errors
- Shop not found errors
- Any exceptions

---

### 5. Test Backend Endpoint Directly

**From your local machine, test if production backend is accessible:**

```bash
# Test health/status
curl https://api.arkaanalyzer.com/admin/ -I

# Test pixel endpoint with your shop
curl -X POST https://api.arkaanalyzer.com/api/analytics/customer/pixel/track/ \
  -H "Content-Type: application/json" \
  -H "X-Shopify-Shop-Domain: hamidbastore.myshopify.com" \
  -d '{
    "session_id": "test-session-123",
    "event_type": "page_view",
    "page_url": "https://hamidbastore.myshopify.com/",
    "page_title": "Home",
    "device_type": "desktop",
    "user_agent": "test",
    "referrer": "",
    "timestamp": "'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"
  }' -v
```

**Expected response:**
```json
{
  "success": true,
  "event_id": 123,
  "event_type": "page_view",
  "timestamp": "2025-12-09T..."
}
```

**If you get errors:**
- `403 Forbidden` → Shop not in database or auth issue
- `Connection refused` → Backend is down
- `SSL error` → Certificate issue
- `CORS error` → Backend CORS config needs update

---

### 6. Verify Shop Exists in Production Database

**SSH to production server and check:**
```bash
# Connect to production backend
docker exec shopify-backend python manage.py shell

# Or if not using Docker:
python manage.py shell
```

**In Django shell:**
```python
from store.models import Shop

# Check if shop exists
shop = Shop.objects.filter(shopify_domain='hamidbastore.myshopify.com').first()

if shop:
    print(f"✅ Shop found: {shop.shopify_domain}")
    print(f"   Active: {shop.is_active}")
    print(f"   ID: {shop.id}")
else:
    print("❌ Shop not found in database!")
    print("\nAvailable shops:")
    for s in Shop.objects.all()[:10]:
        print(f"  - {s.shopify_domain}")
```

**If shop doesn't exist, create it:**
```python
from store.models import Shop

shop = Shop.objects.create(
    shopify_domain='hamidbastore.myshopify.com',
    is_active=True,
    shop_name='Hamidba Store',
    # Add other required fields
)
print(f"✅ Shop created: {shop.id}")
```

---

### 7. Check CORS Configuration

**Production backend needs to allow your Shopify domain.**

**Check `back/config/settings.py`:**
```python
CORS_ALLOWED_ORIGINS = [
    "https://hamidbastore.myshopify.com",
    "https://admin.shopify.com",
    # ... other origins
]

# Or for development (NOT for production):
# CORS_ALLOW_ALL_ORIGINS = True
```

**Also check WebSocket CORS (if using channels):**
```python
CHANNEL_LAYERS = {
    'default': {
        'BACKEND': 'channels_redis.core.RedisChannelLayer',
        'CONFIG': {
            "hosts": [('redis', 6379)],
            # Allow WebSocket from Shopify
        },
    },
}
```

---

### 8. Verify SSL/HTTPS Configuration

**Your Shopify store uses HTTPS, so your backend must too.**

**Check:**
- ✅ Backend URL starts with `https://`
- ✅ Valid SSL certificate (not self-signed)
- ✅ Certificate not expired

**Test SSL:**
```bash
curl -v https://api.arkaanalyzer.com 2>&1 | grep -i ssl
```

---

### 9. Create Test Pixel Code for Debugging

**Create a test HTML page to simulate Shopify pixel:**

```html
<!DOCTYPE html>
<html>
<head>
  <title>Pixel Test - Shopify Simulation</title>
</head>
<body>
  <h1>Testing Pixel Events</h1>
  <button onclick="sendTestEvent()">Send Test Event</button>
  <div id="log"></div>

  <script>
    const BACKEND_URL = 'https://api.arkaanalyzer.com';
    const SHOP_DOMAIN = 'hamidbastore.myshopify.com';

    function log(msg) {
      document.getElementById('log').innerHTML += '<p>' + msg + '</p>';
      console.log(msg);
    }

    async function sendTestEvent() {
      log('Sending test event...');
      
      const sessionId = 'test-' + Date.now();
      
      try {
        const response = await fetch(`${BACKEND_URL}/api/analytics/customer/pixel/track/`, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-Shopify-Shop-Domain': SHOP_DOMAIN,
          },
          body: JSON.stringify({
            session_id: sessionId,
            event_type: 'page_view',
            page_url: 'https://hamidbastore.myshopify.com/',
            page_title: 'Test',
            device_type: 'desktop',
            user_agent: navigator.userAgent,
            referrer: '',
            timestamp: new Date().toISOString()
          })
        });

        if (response.ok) {
          const data = await response.json();
          log('✅ Success: ' + JSON.stringify(data));
        } else {
          log('❌ Error: ' + response.status + ' - ' + await response.text());
        }
      } catch (error) {
        log('❌ Network Error: ' + error.message);
      }
    }
  </script>
</body>
</html>
```

Save this and open in browser to test if events reach your backend.

---

### 10. Check Pixel Code Configuration

**In your `shopify-pixel-extension.js`, verify:**

```javascript
// Line ~150 - Backend URL should be:
await fetch(`https://api.arkaanalyzer.com/api/analytics/customer/pixel/track/`, {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    'X-Shopify-Shop-Domain': shopDomain,
  },
  body: JSON.stringify(payload),
});
```

**Common mistakes:**
- ❌ Wrong URL (http instead of https)
- ❌ Trailing slash issues
- ❌ Wrong shop domain
- ❌ Missing headers

---

## Most Common Issues & Solutions

### Issue 1: Shop Not in Database
**Symptom:** 403 Forbidden error
**Solution:** Add shop to production database (see Step 6)

### Issue 2: CORS Error
**Symptom:** Console error: "blocked by CORS policy"
**Solution:** Add Shopify domain to CORS_ALLOWED_ORIGINS (see Step 7)

### Issue 3: Pixel Not Published
**Symptom:** No network requests at all
**Solution:** Publish pixel in Shopify Admin (see Step 1)

### Issue 4: Backend Down/Unreachable
**Symptom:** Network errors, timeouts
**Solution:** Check backend status, restart services

### Issue 5: SSL Certificate Issues
**Symptom:** SSL/TLS errors in console
**Solution:** Renew or fix SSL certificate

---

## Quick Verification Checklist

- [ ] Pixel installed and PUBLISHED in Shopify Admin
- [ ] Shop `hamidbastore.myshopify.com` exists in production database
- [ ] Shop is marked as `is_active=True`
- [ ] Backend is running at `https://api.arkaanalyzer.com`
- [ ] CORS allows requests from `https://hamidbastore.myshopify.com`
- [ ] SSL certificate is valid
- [ ] Pixel code has correct backend URL
- [ ] Network tab shows requests being made
- [ ] Backend logs show incoming requests

---

## Next Steps

1. **Start with Step 1-2**: Check if pixel is installed and browser console
2. **Then Step 3**: Check network requests - this is most important!
3. **If no requests**: Pixel not installed or not published
4. **If requests fail**: Check backend (Step 4-6)
5. **If CORS errors**: Fix CORS config (Step 7)

Once you identify where the issue is, we can fix it specifically!
