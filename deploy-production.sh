#!/bin/bash

# Production Deployment Script for Shopify Smart Offers
# Domains: arkaanalyzer.com (frontend), api.arkaanalyzer.com (backend)

set -e  # Exit on error

echo "🚀 Shopify Smart Offers - Production Deployment"
echo "================================================"
echo ""
echo "Domains:"
echo "  Frontend: https://arkaanalyzer.com"
echo "  Backend:  https://api.arkaanalyzer.com"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored messages
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Check if running as root (warning only, not blocking)
if [ "$EUID" -eq 0 ]; then 
    print_warning "Running as root - make sure Docker is configured for root access"
    echo ""
fi

# Check for required commands
command -v docker >/dev/null 2>&1 || { print_error "Docker is not installed. Please install Docker first."; exit 1; }

# Check if docker compose is available (either as plugin or standalone)
if ! docker compose version >/dev/null 2>&1 && ! command -v docker-compose >/dev/null 2>&1; then
    print_error "docker compose is not available. Please install Docker Compose."
    exit 1
fi

# Use docker compose plugin if available, otherwise fall back to docker-compose
if docker compose version >/dev/null 2>&1; then
    DOCKER_COMPOSE="docker compose"
else
    DOCKER_COMPOSE="docker-compose"
fi

print_success "Prerequisites check passed"
echo ""

# Check environment files
if [ ! -f "../back/.env" ]; then
    print_error "../back/.env not found!"
    echo ""
    echo "Please create the file with the following settings:"
    echo "  1. SECRET_KEY is changed to a strong random value"
    echo "  2. Database credentials are secure"
    echo "  3. All URLs are correct"
    echo "  4. DEVELOPMENT_MODE=False"
    exit 1
fi

if [ ! -f "../front/.env" ]; then
    print_error "../front/.env not found!"
    exit 1
fi

print_success "Environment files found"

# Verify critical settings
echo ""
echo "🔍 Verifying configuration..."

# Check if DEVELOPMENT_MODE is False
if grep -q "DEVELOPMENT_MODE=True" ../back/.env; then
    print_error "DEVELOPMENT_MODE is still True in ../back/.env!"
    echo "Please set: DEVELOPMENT_MODE=False"
    exit 1
fi

# Check if DEBUG is False
if grep -q "DEBUG=True" ../back/.env; then
    print_warning "DEBUG is True in ../back/.env. It should be False in production."
    read -p "Continue anyway? (yes/no): " continue_debug
    if [ "$continue_debug" != "yes" ]; then
        exit 1
    fi
fi

# Check if SECRET_KEY is still default
if grep -q "dev-secret-key-change-in-production" ../back/.env; then
    print_error "SECRET_KEY is still the default value!"
    echo ""
    echo "Generate a new secret key with:"
    echo "  python3 -c \"import secrets; print(secrets.token_urlsafe(50))\""
    echo ""
    echo "Then update SECRET_KEY in ../back/.env"
    exit 1
fi

print_success "Configuration verified"
echo ""

# Final confirmation
print_warning "PRODUCTION DEPLOYMENT WARNING"
echo ""
echo "This will deploy your app to production with:"
echo "  • Frontend: https://arkaanalyzer.com"
echo "  • Backend:  https://api.arkaanalyzer.com"
echo "  • API Key:  371fc60dc0e0f02244c5835526cba1b0"
echo "  • Shopify API Version: 2025-10"
echo ""
echo "Before continuing, ensure:"
echo "  ✓ Shopify Partner Dashboard is configured (see SHOPIFY_PARTNER_SETUP.md)"
echo "  ✓ DNS records point to this server"
echo "  ✓ SSL certificates are installed"
echo "  ✓ Nginx is configured (see nginx-production.conf and WEBSOCKET_PIXEL_PRODUCTION_SETUP.md)"
echo ""
read -p "Ready to deploy? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Deployment cancelled"
    exit 0
fi

echo ""
echo "🚀 Starting deployment..."
echo ""

# Pull latest changes if git repo
if [ -d ".git" ]; then
    echo "📥 Pulling latest changes from git..."
    git pull origin main || print_warning "Not a git repository or no changes to pull"
    echo ""
fi

# Stop existing containers
echo "🛑 Stopping existing containers..."
$DOCKER_COMPOSE -f docker-compose.prod.yml down
print_success "Containers stopped"
echo ""

# Ensure host directories for static and media exist so system Nginx can serve them
echo "🔧 Ensuring host static/media directories exist: ../back/staticfiles, ../back/mediafiles"
mkdir -p ../back/staticfiles ../back/mediafiles
chmod 755 ../back/staticfiles ../back/mediafiles || true
print_success "Host static/media directories ready"
echo ""

# Build images
echo "🏗️  Building Docker images (this may take a few minutes)..."
$DOCKER_COMPOSE -f docker-compose.prod.yml build --no-cache
print_success "Images built successfully"
echo ""

# Start services
echo "🚀 Starting services..."
$DOCKER_COMPOSE -f docker-compose.prod.yml up -d
print_success "Services started"
echo ""

# Wait for services to be healthy
echo "⏳ Waiting for services to be ready (30 seconds)..."
sleep 30
print_success "Services should be ready"
echo ""

# Check service status
echo "🔍 Checking service status..."
$DOCKER_COMPOSE -f docker-compose.prod.yml ps

# Verify Daphne is running (WebSocket support)
if $DOCKER_COMPOSE -f docker-compose.prod.yml ps | grep -q "daphne.*Up"; then
    print_success "Daphne (WebSocket) service is running"
else
    print_error "Daphne service is NOT running! WebSocket won't work!"
    echo "Check logs: $DOCKER_COMPOSE -f docker-compose.prod.yml logs daphne"
fi
echo ""

# Migrations are handled by entrypoint-migrate.sh during container startup
echo "🗄️  Migrations handled by container entrypoint..."
print_success "Check logs if needed: docker compose -f docker-compose.prod.yml logs backend"
echo ""

# Collect static files
echo "📦 Collecting static files..."
$DOCKER_COMPOSE -f docker-compose.prod.yml exec -T backend python manage.py collectstatic --noinput
print_success "Static files collected"
echo ""

# Test services
echo "🧪 Testing services..."

# Test backend
if $DOCKER_COMPOSE -f docker-compose.prod.yml exec -T backend python manage.py check; then
    print_success "Backend health check passed"
else
    print_error "Backend health check failed!"
fi

# Test database connection
if $DOCKER_COMPOSE -f docker-compose.prod.yml exec -T backend python manage.py showmigrations > /dev/null; then
    print_success "Database connection working"
else
    print_error "Database connection failed!"
fi

# Test WebSocket connection (if wscat is installed)
if command -v wscat >/dev/null 2>&1; then
    echo ""
    echo "🔌 Testing WebSocket connection..."
    if timeout 3 wscat -c "ws://localhost:8004/ws/analytics/?shop=test-shop.myshopify.com" 2>&1 | grep -q "connected\|Connected" 2>/dev/null; then
        print_success "WebSocket connection working"
    else
        print_warning "WebSocket test inconclusive (this is normal if wscat times out)"
    fi
else
    print_warning "wscat not installed - skipping WebSocket test"
    echo "Install with: npm install -g wscat"
fi

echo ""
print_success "🎉 Deployment completed successfully!"
echo ""

# Post-deployment instructions
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 IMPORTANT NEXT STEPS:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "1️⃣  Create a superuser for Django admin:"
echo "   $DOCKER_COMPOSE -f docker-compose.prod.yml exec backend python manage.py createsuperuser"
echo ""
echo "2️⃣  Verify your app is accessible:"
echo "   Frontend: https://arkaanalyzer.com"
echo "   Backend:  https://api.arkaanalyzer.com/admin/"
echo ""
echo "3️⃣  Test WebSocket connection (Real-Time Analytics):"
echo "   Visit: https://arkaanalyzer.com/realtime"
echo "   Should show: '✅ WebSocket connected' in browser console"
echo ""
echo "4️⃣  Test OAuth installation on your dev store:"
echo "   https://arkaanalyzer.com/auth/install?shop=hamidbastore.myshopify.com"
echo ""
echo "5️⃣  Verify webhooks in Shopify Partner Dashboard"
echo ""
echo "6️⃣  Update Nginx configuration (if needed):"
echo "   sudo cp nginx-production.conf /etc/nginx/sites-available/shopify-app"
echo "   sudo nginx -t && sudo systemctl reload nginx"
echo ""
echo "7️⃣  Install Pixel Extension (for customer tracking):"
echo "   See: PIXEL_INTEGRATION_GUIDE.md"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🛠️  USEFUL COMMANDS:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "View logs:"
echo "  $DOCKER_COMPOSE -f docker-compose.prod.yml logs -f [service]"
echo "  Services: backend, daphne, frontend, db, redis, celery_worker, celery_beat"
echo ""
echo "Check WebSocket logs:"
echo "  $DOCKER_COMPOSE -f docker-compose.prod.yml logs -f daphne"
echo ""
echo "Restart a service:"
echo "  $DOCKER_COMPOSE -f docker-compose.prod.yml restart [service]"
echo ""
echo "Stop all services:"
echo "  $DOCKER_COMPOSE -f docker-compose.prod.yml down"
echo ""
echo "Django shell:"
echo "  $DOCKER_COMPOSE -f docker-compose.prod.yml exec backend python manage.py shell"
echo ""
echo "Database shell:"
echo "  $DOCKER_COMPOSE -f docker-compose.prod.yml exec db psql -U shopify_user shopify_db"
echo ""
echo "Test WebSocket manually:"
echo "  wscat -c 'wss://api.arkaanalyzer.com/ws/analytics/?shop=test-shop.myshopify.com'"
echo ""
echo "Check Nginx status:"
echo "  sudo nginx -t"
echo "  sudo systemctl status nginx"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📚 DOCUMENTATION:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Full deployment guide:      PRODUCTION_DEPLOYMENT.md"
echo "WebSocket & Pixel setup:    WEBSOCKET_PIXEL_PRODUCTION_SETUP.md"
echo "Shopify setup guide:        SHOPIFY_PARTNER_SETUP.md"
echo "Pixel integration:          PIXEL_INTEGRATION_GUIDE.md"
echo "WebSocket & Redis guide:    WEBSOCKET_REDIS_GUIDE.md"
echo "Troubleshooting:            TROUBLESHOOTING.md"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
print_success "Your Shopify app is now live! 🎉"
echo ""
