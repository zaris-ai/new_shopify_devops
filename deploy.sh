#!/bin/bash

# Production Deployment Script for Shopify Smart Offers App

echo "🚀 Shopify Smart Offers - Production Deployment"
echo "==============================================="
echo ""

# Check if running as root (warning only, not blocking)
if [ "$EUID" -eq 0 ]; then 
    echo "⚠️  Running as root - make sure Docker is configured for root access"
    echo ""
fi

# Check for required files
if [ ! -f "back/.env" ]; then
    echo "❌ back/.env not found!"
    echo ""
    echo "Please create back/.env with your production settings:"
    echo "  cp back/.env.example back/.env"
    echo "  # Then edit back/.env with your production values"
    exit 1
fi

if [ ! -f "front/.env" ]; then
    echo "❌ front/.env not found!"
    echo ""
    echo "Please create front/.env with your production settings:"
    echo "  cp front/.env.example front/.env"
    echo "  # Then edit front/.env with your production values"
    exit 1
fi

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed"
    echo "Please install Docker: https://docs.docker.com/get-docker/"
    exit 1
fi

# Check if docker compose is available (either as plugin or standalone)
if ! docker compose version &> /dev/null && ! command -v docker-compose &> /dev/null; then
    echo "❌ docker compose is not available"
    echo "Please install Docker Compose"
    exit 1
fi

# Use docker compose plugin if available, otherwise fall back to docker-compose
if docker compose version &> /dev/null; then
    DOCKER_COMPOSE="docker compose"
else
    DOCKER_COMPOSE="docker-compose"
fi

echo "✅ Prerequisites check passed"
echo ""

# Ask for confirmation
echo "⚠️  WARNING: This will deploy to PRODUCTION"
echo ""
echo "Make sure you have:"
echo "  ✓ Updated back/.env with production settings"
echo "  ✓ Updated front/.env with production settings"
echo "  ✓ Set DEVELOPMENT_MODE=False in back/.env"
echo "  ✓ Set proper ALLOWED_HOSTS in back/.env"
echo "  ✓ Configured SSL certificates (if using HTTPS)"
echo ""
read -p "Continue with deployment? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Deployment cancelled"
    exit 0
fi

echo ""
echo "📦 Step 1: Pulling latest changes..."
git pull origin main || echo "⚠️  Not a git repository or no changes to pull"

echo ""
echo "🛑 Step 2: Stopping existing containers..."
$DOCKER_COMPOSE -f docker-compose.prod.yml down

echo ""
echo "🏗️  Step 3: Building containers..."
$DOCKER_COMPOSE -f docker-compose.prod.yml build --no-cache

echo ""
echo "🚀 Step 4: Starting services..."
$DOCKER_COMPOSE -f docker-compose.prod.yml up -d

echo ""
echo "⏳ Step 5: Waiting for services to start..."
sleep 15

echo ""
echo "🗄️  Step 6: Running database migrations..."
$DOCKER_COMPOSE -f docker-compose.prod.yml exec -T backend python manage.py migrate

echo ""
echo "📊 Step 7: Collecting static files..."
$DOCKER_COMPOSE -f docker-compose.prod.yml exec -T backend python manage.py collectstatic --noinput

echo ""
echo "🔍 Step 8: Checking service status..."
$DOCKER_COMPOSE -f docker-compose.prod.yml ps

echo ""
echo "✅ Deployment complete!"
echo ""
echo "📝 Next steps:"
echo "  1. Create superuser (if needed):"
echo "     $DOCKER_COMPOSE -f docker-compose.prod.yml exec backend python manage.py createsuperuser"
echo ""
echo "  2. Check logs:"
echo "     $DOCKER_COMPOSE -f docker-compose.prod.yml logs -f"
echo ""
echo "  3. Test your app:"
echo "     curl https://yourdomain.com"
echo ""
echo "  4. Install on Shopify development store to test"
echo ""
echo "🛠️  Useful commands:"
echo "  - View logs: $DOCKER_COMPOSE -f docker-compose.prod.yml logs -f [service]"
echo "  - Restart: $DOCKER_COMPOSE -f docker-compose.prod.yml restart [service]"
echo "  - Stop: $DOCKER_COMPOSE -f docker-compose.prod.yml down"
echo "  - Shell: $DOCKER_COMPOSE -f docker-compose.prod.yml exec backend python manage.py shell"
echo ""
