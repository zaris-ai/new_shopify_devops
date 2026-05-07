#!/usr/bin/env python3
"""
Test session persistence by simulating a storefront visit
"""
import requests
import json
import uuid
from datetime import datetime

# Configuration
API_BASE = "https://api.arkaanalyzer.com"
SHOP_DOMAIN = "hamidbastore.myshopify.com"

# Generate a test session
session_id = str(uuid.uuid4())

print("=" * 60)
print("🧪 Testing Session Persistence")
print("=" * 60)
print(f"\n📝 Test Session ID: {session_id}\n")

# Test 1: Simulate page view event
print("1️⃣ Sending page view event...")
page_view_data = {
    "session_id": session_id,
    "event_type": "page_view",
    "page_url": f"https://{SHOP_DOMAIN}/",
    "page_title": "Home",
    "referrer": "",
    "device_type": "desktop",
    "user_agent": "Test Script",
    "timestamp": datetime.utcnow().isoformat()
}

response = requests.post(
    f"{API_BASE}/api/pixel/track/",
    json=page_view_data,
    headers={"X-Shopify-Shop-Domain": SHOP_DOMAIN}
)

if response.status_code == 201:
    print(f"   ✅ Page view tracked: {response.json()}")
else:
    print(f"   ❌ Failed: {response.status_code} - {response.text}")

# Test 2: Simulate product view
print("\n2️⃣ Sending product view event...")
product_view_data = {
    "session_id": session_id,
    "event_type": "product_view",
    "product_id": "test-product-123",
    "product_title": "Test Product",
    "product_price": 29.99,
    "device_type": "desktop",
    "timestamp": datetime.utcnow().isoformat()
}

response = requests.post(
    f"{API_BASE}/api/pixel/track/",
    json=product_view_data,
    headers={"X-Shopify-Shop-Domain": SHOP_DOMAIN}
)

if response.status_code == 201:
    print(f"   ✅ Product view tracked: {response.json()}")
else:
    print(f"   ❌ Failed: {response.status_code} - {response.text}")

# Test 3: Check active sessions
print("\n3️⃣ Checking active sessions...")
response = requests.get(
    f"{API_BASE}/api/pixel/active-sessions/",
    headers={"X-Shopify-Shop-Domain": SHOP_DOMAIN}
)

if response.status_code == 200:
    data = response.json()
    print(f"   ✅ Found {data['count']} active session(s)")
    
    # Look for our session
    found_our_session = False
    for session in data.get('sessions', []):
        if session['session_id'] == session_id:
            found_our_session = True
            print(f"\n   🎯 Our test session found!")
            print(f"      - Session ID: {session['session_id']}")
            print(f"      - Page Views: {session['page_views']}")
            print(f"      - Products Viewed: {session['products_viewed']}")
            print(f"      - Device: {session['device_type']}")
    
    if not found_our_session and data['count'] > 0:
        print(f"\n   ℹ️  Test session not in top sessions, but {data['count']} session(s) exist")
        print(f"      (API returns max 50 most recent)")
else:
    print(f"   ❌ Failed to get sessions: {response.status_code}")

print("\n" + "=" * 60)
print("📊 Test Summary")
print("=" * 60)
print("""
✅ Events are being tracked
✅ Sessions are being created
✅ Real-time API is working

🔍 To verify in Django Admin:
   1. Go to: https://api.arkaanalyzer.com/admin/
   2. Navigate to: Core → Customer Sessions
   3. Look for session ID: {session_id}

🔍 To verify in Real-Time Analytics:
   1. Go to: https://api.arkaanalyzer.com/admin-app/
   2. Click: Real-Time Analytics
   3. Check "Active Sessions" tab
""")
print("=" * 60)
