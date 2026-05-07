#!/bin/bash

# Webhook Registration Script
# Registers Shopify webhooks for your platform

echo "======================================"
echo " Shopify Webhook Registration"
echo "======================================"
echo ""

# Check if APP_URL is set
if ! docker-compose exec -T backend printenv APP_URL | grep -q "http"; then
    echo "❌ ERROR: APP_URL is not set in .env file"
    echo ""
    echo "Please add your production URL to back/.env:"
    echo "  APP_URL=https://your-domain.com"
    echo ""
    exit 1
fi

echo "✓ APP_URL is configured"
echo ""

# Register webhooks
echo "Registering webhooks for all active shops..."
docker-compose exec backend python manage.py register_webhooks

echo ""
echo "======================================"
echo " Webhook Registration Complete!"
echo "======================================"
echo ""
echo "Next steps:"
echo "1. Verify webhooks in Shopify Partners Dashboard"
echo "2. Test by adding a product or placing an order"
echo "3. Monitor logs: docker-compose logs -f backend"
echo ""
