#!/usr/bin/env python3
"""
Debug script to test pixel tracking system end-to-end.
"""

import requests
import json
import sys
from datetime import datetime

# Configuration
BACKEND_URL = "http://localhost:8000"
SHOP_DOMAIN = "dev-shop.myshopify.com"
SESSION_ID = "test-debug-session-123"

def print_section(title):
    """Print a formatted section header."""
    print(f"\n{'='*60}")
    print(f"  {title}")
    print(f"{'='*60}\n")

def test_backend_connection():
    """Test if backend is reachable."""
    print_section("1. Testing Backend Connection")
    
    try:
        response = requests.get(f"{BACKEND_URL}/admin/", timeout=5)
        print(f"✅ Backend is reachable (status: {response.status_code})")
        return True
    except Exception as e:
        print(f"❌ Cannot reach backend: {e}")
        return False

def test_shop_exists():
    """Test if shop exists in database."""
    print_section("2. Checking Shop in Database")
    
    # We'll send a test request and see if shop is found
    headers = {
        'Content-Type': 'application/json',
        'X-Shopify-Shop-Domain': SHOP_DOMAIN,
    }
    
    try:
        response = requests.get(
            f"{BACKEND_URL}/api/analytics/customer/pixel/active-sessions/",
            headers=headers,
            timeout=10
        )
        
        if response.status_code == 200:
            print(f"✅ Shop '{SHOP_DOMAIN}' found and authenticated")
            data = response.json()
            print(f"   Active sessions: {data.get('count', 0)}")
            return True
        elif response.status_code == 403:
            print(f"❌ Authentication failed for shop '{SHOP_DOMAIN}'")
            print(f"   Response: {response.text}")
            return False
        else:
            print(f"⚠️  Unexpected response: {response.status_code}")
            print(f"   Response: {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ Error checking shop: {e}")
        return False

def send_pixel_event(event_type, event_data):
    """Send a pixel event to the backend."""
    
    payload = {
        'session_id': SESSION_ID,
        'event_type': event_type,
        'device_type': 'desktop',
        'user_agent': 'Mozilla/5.0 (Test Bot)',
        'referrer': '',
        'timestamp': datetime.now().isoformat(),
        **event_data
    }
    
    headers = {
        'Content-Type': 'application/json',
        'X-Shopify-Shop-Domain': SHOP_DOMAIN,
    }
    
    try:
        response = requests.post(
            f"{BACKEND_URL}/api/analytics/customer/pixel/track/",
            headers=headers,
            json=payload,
            timeout=10
        )
        
        if response.status_code in [200, 201]:
            result = response.json()
            print(f"✅ Event '{event_type}' tracked successfully")
            print(f"   Event ID: {result.get('event_id')}")
            return True
        else:
            print(f"❌ Failed to track event: {response.status_code}")
            print(f"   Response: {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ Error sending event: {e}")
        return False

def test_pixel_tracking():
    """Test sending various pixel events."""
    print_section("3. Testing Pixel Event Tracking")
    
    events = [
        ('page_view', {
            'page_url': 'https://test-shop.com/',
            'page_title': 'Home Page'
        }),
        ('product_view', {
            'product_id': '123456789',
            'product_title': 'Test Product - Debug',
            'product_price': 29.99,
            'variant_id': '987654321'
        }),
        ('add_to_cart', {
            'product_id': '123456789',
            'product_title': 'Test Product - Debug',
            'product_price': 29.99,
            'variant_id': '987654321',
            'quantity': 1,
            'cart_total': 29.99,
            'cart_items': [
                {
                    'product_id': '123456789',
                    'variant_id': '987654321',
                    'quantity': 1,
                    'price': 29.99
                }
            ]
        }),
    ]
    
    success_count = 0
    for event_type, event_data in events:
        print(f"\nSending {event_type}...")
        if send_pixel_event(event_type, event_data):
            success_count += 1
    
    print(f"\n📊 Results: {success_count}/{len(events)} events tracked successfully")
    return success_count == len(events)

def check_database_records():
    """Check if events were saved to database."""
    print_section("4. Checking Database Records")
    
    headers = {
        'X-Shopify-Shop-Domain': SHOP_DOMAIN,
    }
    
    try:
        # Check active sessions
        response = requests.get(
            f"{BACKEND_URL}/api/analytics/customer/pixel/active-sessions/?minutes=30",
            headers=headers,
            timeout=10
        )
        
        if response.status_code == 200:
            data = response.json()
            sessions = data.get('sessions', [])
            
            print(f"Active Sessions: {len(sessions)}")
            
            # Find our test session
            test_session = None
            for session in sessions:
                if session.get('session_id') == SESSION_ID:
                    test_session = session
                    break
            
            if test_session:
                print(f"\n✅ Found test session in database:")
                print(f"   Session ID: {test_session.get('session_id')}")
                print(f"   Page Views: {test_session.get('page_views', 0)}")
                print(f"   Products Viewed: {test_session.get('products_viewed', 0)}")
                print(f"   Cart Items: {test_session.get('cart_items', 0)}")
                print(f"   Cart Value: ${test_session.get('cart_value', 0):.2f}")
                print(f"   Segment: {test_session.get('customer_segment', 'unknown')}")
                return True
            else:
                print(f"❌ Test session not found in active sessions")
                print(f"   Total sessions found: {len(sessions)}")
                if sessions:
                    print(f"   Sample session IDs:")
                    for s in sessions[:3]:
                        print(f"     - {s.get('session_id', 'unknown')}")
                return False
        else:
            print(f"❌ Error fetching sessions: {response.status_code}")
            print(f"   Response: {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ Error checking database: {e}")
        return False

def check_hot_products():
    """Check hot products endpoint."""
    print_section("5. Checking Hot Products")
    
    headers = {
        'X-Shopify-Shop-Domain': SHOP_DOMAIN,
    }
    
    try:
        response = requests.get(
            f"{BACKEND_URL}/api/analytics/customer/pixel/hot-products/?hours=1",
            headers=headers,
            timeout=10
        )
        
        if response.status_code == 200:
            data = response.json()
            products = data.get('products', [])
            
            print(f"Hot Products: {len(products)}")
            
            if products:
                print("\nTop Products:")
                for i, product in enumerate(products[:5], 1):
                    print(f"  {i}. {product.get('product_title', 'Unknown')}")
                    print(f"     Views: {product.get('view_count', 0)}, "
                          f"Carts: {product.get('add_to_cart_count', 0)}, "
                          f"Conversion: {product.get('conversion_rate', 0):.1f}%")
                return True
            else:
                print("⚠️  No hot products found (this is normal if just starting)")
                return True
        else:
            print(f"❌ Error fetching hot products: {response.status_code}")
            return False
            
    except Exception as e:
        print(f"❌ Error checking hot products: {e}")
        return False

def main():
    """Run all tests."""
    print("\n" + "="*60)
    print("  PIXEL TRACKING DEBUG SCRIPT")
    print("="*60)
    print(f"\nBackend: {BACKEND_URL}")
    print(f"Shop: {SHOP_DOMAIN}")
    print(f"Test Session: {SESSION_ID}")
    
    # Run tests
    tests = [
        ("Backend Connection", test_backend_connection),
        ("Shop Authentication", test_shop_exists),
        ("Pixel Event Tracking", test_pixel_tracking),
        ("Database Records", check_database_records),
        ("Hot Products", check_hot_products),
    ]
    
    results = []
    for test_name, test_func in tests:
        try:
            result = test_func()
            results.append((test_name, result))
        except Exception as e:
            print(f"\n❌ Test '{test_name}' crashed: {e}")
            results.append((test_name, False))
    
    # Summary
    print_section("TEST SUMMARY")
    
    passed = sum(1 for _, result in results if result)
    total = len(results)
    
    for test_name, result in results:
        status = "✅ PASS" if result else "❌ FAIL"
        print(f"{status:10} {test_name}")
    
    print(f"\n{'='*60}")
    print(f"  Results: {passed}/{total} tests passed")
    print(f"{'='*60}\n")
    
    if passed == total:
        print("🎉 All tests passed! Pixel tracking is working correctly.")
        print("\nNext steps:")
        print("1. Open the frontend dashboard to see real-time data")
        print("2. Open test-pixel-tracking.html in a browser to send more events")
        print("3. Check Django Admin to see all pixel events")
        return 0
    else:
        print("⚠️  Some tests failed. Please check the errors above.")
        return 1

if __name__ == "__main__":
    sys.exit(main())
