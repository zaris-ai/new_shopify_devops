#!/bin/bash

# Quick Deployment Fix for Production Server
# Run this script on your production server to deploy with migration fix

set -e

echo "🚀 Deploying Migration Fix to Production Server"
echo "================================================"
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_step() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ️  $1${NC}"
}

# Check if we're in the right directory
if [ ! -f "docker-compose.prod.yml" ]; then
    echo "❌ Error: docker-compose.prod.yml not found!"
    echo "Please run this script from your project root directory"
    exit 1
fi

# Step 1: Make entrypoint executable
print_info "Step 1: Making entrypoint script executable..."
chmod +x back/entrypoint-migrate.sh
print_step "Entrypoint script is now executable"
echo ""

# Step 2: Stop existing containers
print_info "Step 2: Stopping existing containers..."
docker compose -f docker-compose.prod.yml down
print_step "Containers stopped"
echo ""

# Step 3: Rebuild backend with migration fix
print_info "Step 3: Rebuilding backend image (this may take a few minutes)..."
docker compose -f docker-compose.prod.yml build backend
print_step "Backend image rebuilt with migration fix"
echo ""

# Step 4: Start all services
print_info "Step 4: Starting all services..."
docker compose -f docker-compose.prod.yml up -d
print_step "Services started"
echo ""

# Step 5: Wait for services to initialize
print_info "Step 5: Waiting for services to initialize (30 seconds)..."
sleep 30
print_step "Services should be ready"
echo ""

# Step 6: Check backend logs for migration status
print_info "Step 6: Checking migration status..."
echo ""
docker compose -f docker-compose.prod.yml logs backend | tail -40
echo ""

# Step 7: Check service status
print_info "Step 7: Checking service status..."
docker compose -f docker-compose.prod.yml ps
echo ""

# Final instructions
echo "================================================"
echo "🎉 Deployment Complete!"
echo "================================================"
echo ""
echo "📝 Next Steps:"
echo ""
echo "1. Verify all services are 'Up' in the status above"
echo ""
echo "2. Check for migration success message in logs:"
echo "   Look for: '✅ Migrations completed successfully'"
echo ""
echo "3. Test your backend:"
echo "   curl http://localhost:8003/admin/"
echo ""
echo "4. If you see any errors, check full logs:"
echo "   docker compose -f docker-compose.prod.yml logs backend"
echo ""
echo "5. Collect static files (if needed):"
echo "   docker compose -f docker-compose.prod.yml exec backend python manage.py collectstatic --noinput"
echo ""
echo "================================================"
