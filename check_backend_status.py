#!/usr/bin/env python
"""
Quick diagnostic script to check if backend is ready for pixel & widget.
Run: python check_backend_status.py
"""

import os
import sys
import django

# Setup Django
sys.path.insert(0, '/Users/hamidba/Documents/DjangoProjects/shopify/back')
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from apps.core.models import Shop
from django.conf import settings
import subprocess
import requests

def print_section(title):
    print(f"\n{'='*60}")
    print(f"  {title}")
    print('='*60)

def check_mark(condition):
    return "✅" if condition else "❌"

def main():
    print("\n🔍 Backend Status Diagnostic\n")
    
    # 1. Check Django settings
    print_section("1. Django Configuration")
    print(f"{check_mark(settings.DEBUG)} DEBUG mode: {settings.DEBUG}")
    print(f"{check_mark(len(settings.ALLOWED_HOSTS) > 0)} ALLOWED_HOSTS: {settings.ALLOWED_HOSTS}")
    print(f"{check_mark(settings.CORS_ALLOW_ALL_ORIGINS or len(settings.CORS_ALLOWED_ORIGINS) > 0)} CORS configured: {settings.CORS_ALLOW_ALL_ORIGINS or settings.CORS_ALLOWED_ORIGINS}")
    
    # 2. Check Shop
    print_section("2. Shop Configuration")
    try:
        shop = Shop.objects.filter(shop_url__icontains='hamidbastore').first()
        if shop:
            print(f"✅ Shop found: {shop.shop_url}")
            print(f"{check_mark(shop.is_active)} Shop is active: {shop.is_active}")
            print(f"   Access token present: {bool(shop.access_token)}")
        else:
            print("❌ Shop 'hamidbastore' not found in database")
            print("\n   Available shops:")
            for s in Shop.objects.all()[:5]:
                print(f"   - {s.shop_url}")
    except Exception as e:
        print(f"❌ Error querying shops: {e}")
    
    # 3. Check Docker containers
    print_section("3. Docker Services")
    try:
        result = subprocess.run(['docker', 'ps', '--format', '{{.Names}}\t{{.Status}}'], 
                              capture_output=True, text=True)
        if result.returncode == 0:
            containers = result.stdout.strip().split('\n')
            
            required = ['django', 'redis', 'daphne', 'postgres']
            for req in required:
                found = any(req in c.lower() for c in containers)
                print(f"{check_mark(found)} {req.capitalize()} container running")
                
            print("\n   Running containers:")
            for container in containers:
                if container:
                    print(f"   - {container}")
        else:
            print("❌ Cannot check Docker status (is Docker running?)")
    except FileNotFoundError:
        print("❌ Docker not found (is it installed?)")
    except Exception as e:
        print(f"❌ Error checking Docker: {e}")
    
    # 4. Test pixel endpoint
    print_section("4. Pixel Endpoint Test")
    try:
        test_data = {
            'event_type': 'test',
            'session_id': 'diagnostic-test',
            'page_url': 'http://test.local',
            'timestamp': '2024-01-01T00:00:00Z'
        }
        
        # Try localhost first
        try:
            response = requests.post(
                'http://localhost:8000/api/pixel/track/',
                json=test_data,
                headers={'X-Shopify-Shop-Domain': 'hamidbastore.myshopify.com'},
                timeout=5
            )
            print(f"{check_mark(response.status_code < 500)} Localhost: {response.status_code}")
            if response.status_code < 500:
                print(f"   Response: {response.json()}")
        except requests.exceptions.RequestException as e:
            print(f"❌ Localhost endpoint not reachable: {e}")
        
        # Try production domain
        try:
            response = requests.post(
                'https://api.arkaanalyzer.com/api/pixel/track/',
                json=test_data,
                headers={'X-Shopify-Shop-Domain': 'hamidbastore.myshopify.com'},
                timeout=5
            )
            print(f"{check_mark(response.status_code < 500)} Production: {response.status_code}")
            if response.status_code < 500:
                print(f"   Response: {response.json()}")
        except requests.exceptions.RequestException as e:
            print(f"❌ Production endpoint not reachable: {e}")
            
    except Exception as e:
        print(f"❌ Error testing endpoints: {e}")
    
    # 5. Check WebSocket routing
    print_section("5. WebSocket Configuration")
    try:
        from config import routing
        print(f"✅ Routing module found")
        print(f"   Application: {routing.application.__class__.__name__}")
    except Exception as e:
        print(f"❌ Error checking routing: {e}")
    
    # 6. Check CORS headers
    print_section("6. CORS Headers")
    cors_headers = getattr(settings, 'CORS_ALLOW_HEADERS', [])
    required_headers = ['x-shopify-shop-domain', 'content-type']
    for header in required_headers:
        found = header in [h.lower() for h in cors_headers]
        print(f"{check_mark(found)} {header}")
    
    # Summary
    print_section("Summary & Next Steps")
    print("""
If all checks pass:
1. ✅ Pixel Extension: Install in Shopify Partner Dashboard (NOT in theme)
2. ✅ Widget File: Upload to Shopify theme Assets folder
3. ✅ Theme Script: Add script tag to theme.liquid before </body>

If checks fail:
1. ❌ Start Docker: cd back && docker-compose up -d
2. ❌ Run migrations: docker-compose exec django python manage.py migrate
3. ❌ Check .env file: Make sure CORS_ALLOWED_ORIGINS includes Shopify domains

For detailed instructions, see: PIXEL_WIDGET_TROUBLESHOOTING.md
""")

if __name__ == '__main__':
    main()
