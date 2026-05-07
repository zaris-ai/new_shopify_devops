#!/bin/bash

# Local Development Deployment Script for Shopify Smart Offers
# Localhost: http://localhost:3000 (frontend), http://localhost:8000 (backend)

set -e  # Exit on error

echo "🚀 Shopify Smart Offers - Local Development Setup"
echo "=================================================="
echo ""
echo "Endpoints:"
echo "  Frontend: http://localhost:3000"
echo "  Backend:  http://localhost:8000"
echo "  Admin:    http://localhost:8000/admin/"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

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

# Check if .env files exist, create from examples if needed
echo "🔍 Checking environment files..."

if [ ! -f "../back/.env" ]; then
    if [ -f "../back/.env.development" ]; then
        print_info "Creating ../back/.env from .env.development"
        cp ../back/.env.development ../back/.env
        print_success "Created ../back/.env"
    else
        print_error "../back/.env.development not found!"
        echo ""
        echo "Please create ../back/.env with development settings:"
        echo "  DEBUG=True"
        echo "  SECRET_KEY=dev-secret-key-for-local-development"
        echo "  DATABASE_URL=sqlite:///db.sqlite3"
        echo "  REDIS_URL=redis://redis:6379/0"
        echo "  APP_URL=http://localhost:3000"
        echo "  BACKEND_URL=http://localhost:8000"
        exit 1
    fi
else
    print_success "../back/.env found"
fi

if [ ! -f "../front/.env" ]; then
    print_info "Creating ../front/.env for local development"
    cat > ../front/.env << 'EOF'
VITE_API_URL=http://localhost:8000
VITE_WS_URL=ws://localhost:8000
EOF
    print_success "Created ../front/.env"
else
    print_success "../front/.env found"
fi

echo ""

# Verify development mode is enabled
echo "🔍 Verifying development configuration..."

if grep -q "DEBUG=False" ../back/.env; then
    print_warning "DEBUG is False in ../back/.env"
    echo "For local development, it should be True"
    read -p "Update to DEBUG=True? (yes/no): " update_debug
    if [ "$update_debug" = "yes" ]; then
        sed -i.bak 's/DEBUG=False/DEBUG=True/' ../back/.env
        print_success "Updated DEBUG=True"
    fi
fi

print_success "Configuration verified"
echo ""

# Ask what to do
echo "📋 What would you like to do?"
echo ""
echo "  1) Fresh start (clean everything and rebuild)"
echo "  2) Quick restart (keep data, just restart services)"
echo "  3) Rebuild only (rebuild images without losing data)"
echo "  4) Stop all services"
echo ""
read -p "Enter your choice (1-4): " choice

case $choice in
    1)
        echo ""
        echo "🧹 Performing fresh start..."
        print_warning "This will delete all data (database, volumes, etc.)"
        read -p "Are you sure? (yes/no): " confirm
        
        if [ "$confirm" != "yes" ]; then
            echo "Cancelled"
            exit 0
        fi
        
        echo ""
        echo "🛑 Stopping and removing containers..."
        $DOCKER_COMPOSE -f docker-compose.yml down -v
        print_success "Containers stopped and volumes removed"
        
        echo ""
        echo "🏗️  Building Docker images..."
        $DOCKER_COMPOSE -f docker-compose.yml build --no-cache
        print_success "Images built successfully"
        
        echo ""
        echo "🚀 Starting services..."
        $DOCKER_COMPOSE -f docker-compose.yml up -d
        print_success "Services started"
        
        echo ""
        echo "⏳ Waiting for services to be ready (20 seconds)..."
        sleep 20
        
        echo ""
        echo "🗄️  Running migrations..."
        $DOCKER_COMPOSE -f docker-compose.yml exec -T backend python manage.py migrate
        print_success "Migrations completed"
        
        echo ""
        print_info "Creating superuser (for Django admin access)..."
        echo "You'll be prompted to enter username, email, and password"
        $DOCKER_COMPOSE -f docker-compose.yml exec backend python manage.py createsuperuser
        
        FRESH_START=true
        ;;
        
    2)
        echo ""
        echo "🔄 Quick restart..."
        
        echo "🛑 Stopping containers..."
        $DOCKER_COMPOSE -f docker-compose.yml down
        print_success "Containers stopped"
        
        echo ""
        echo "🚀 Starting services..."
        $DOCKER_COMPOSE -f docker-compose.yml up -d
        print_success "Services started"
        
        echo ""
        echo "⏳ Waiting for services to be ready (15 seconds)..."
        sleep 15
        
        FRESH_START=false
        ;;
        
    3)
        echo ""
        echo "🏗️  Rebuilding images..."
        
        echo "🛑 Stopping containers..."
        $DOCKER_COMPOSE -f docker-compose.yml down
        print_success "Containers stopped"
        
        echo ""
        echo "🏗️  Building Docker images..."
        $DOCKER_COMPOSE -f docker-compose.yml build --no-cache
        print_success "Images built successfully"
        
        echo ""
        echo "🚀 Starting services..."
        $DOCKER_COMPOSE -f docker-compose.yml up -d
        print_success "Services started"
        
        echo ""
        echo "⏳ Waiting for services to be ready (15 seconds)..."
        sleep 15
        
        echo ""
        echo "🗄️  Running migrations..."
        $DOCKER_COMPOSE -f docker-compose.yml exec -T backend python manage.py migrate
        print_success "Migrations completed"
        
        FRESH_START=false
        ;;
        
    4)
        echo ""
        echo "🛑 Stopping all services..."
        $DOCKER_COMPOSE -f docker-compose.yml down
        print_success "All services stopped"
        echo ""
        echo "To remove all data, run:"
        echo "  $DOCKER_COMPOSE -f docker-compose.yml down -v"
        exit 0
        ;;
        
    *)
        print_error "Invalid choice"
        exit 1
        ;;
esac

echo ""

# Check service status
echo "🔍 Checking service status..."
$DOCKER_COMPOSE -f docker-compose.yml ps
echo ""

# Test services
echo "🧪 Testing services..."
echo ""

# Test backend
print_info "Testing backend..."
if $DOCKER_COMPOSE -f docker-compose.yml exec -T backend python manage.py check; then
    print_success "Backend health check passed"
else
    print_error "Backend health check failed!"
fi

# Test database connection
print_info "Testing database connection..."
if $DOCKER_COMPOSE -f docker-compose.yml exec -T backend python manage.py showmigrations > /dev/null; then
    print_success "Database connection working"
else
    print_error "Database connection failed!"
fi

echo ""

# Check if services are accessible
print_info "Checking if services are accessible..."
sleep 2

if curl -s http://localhost:8000/admin/ > /dev/null; then
    print_success "Backend is accessible at http://localhost:8000"
else
    print_warning "Backend might not be ready yet at http://localhost:8000"
fi

if curl -s http://localhost:3000 > /dev/null; then
    print_success "Frontend is accessible at http://localhost:3000"
else
    print_warning "Frontend might not be ready yet at http://localhost:3000"
fi

echo ""
print_success "🎉 Local development environment is ready!"
echo ""

# Display helpful information
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 ACCESS YOUR APPLICATION:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Frontend:     http://localhost:3000"
echo "Backend API:  http://localhost:8000"
echo "Django Admin: http://localhost:8000/admin/"
echo ""

if [ "$FRESH_START" = true ]; then
    echo "🔑 Superuser created! Use it to login to Django admin"
else
    echo "🔑 To create a superuser for Django admin:"
    echo "   $DOCKER_COMPOSE -f docker-compose.yml exec backend python manage.py createsuperuser"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🛠️  USEFUL DEVELOPMENT COMMANDS:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "View logs (all services):"
echo "  $DOCKER_COMPOSE -f docker-compose.yml logs -f"
echo ""
echo "View logs (specific service):"
echo "  $DOCKER_COMPOSE -f docker-compose.yml logs -f backend"
echo "  $DOCKER_COMPOSE -f docker-compose.yml logs -f frontend"
echo "  $DOCKER_COMPOSE -f docker-compose.yml logs -f celery_worker"
echo ""
echo "Restart a service:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml restart backend"
echo ""
echo "Stop all services:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml down"
echo ""
echo "Stop all + remove volumes (fresh start):"
echo "  $DOCKER_COMPOSE -f docker-compose.yml down -v"
echo ""
echo "Run Django commands:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml exec backend python manage.py [command]"
echo ""
echo "Django shell:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml exec backend python manage.py shell"
echo ""
echo "Create migrations:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml exec backend python manage.py makemigrations"
echo ""
echo "Run migrations:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml exec backend python manage.py migrate"
echo ""
echo "Database shell:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml exec db psql -U shopify_user shopify_db"
echo ""
echo "Redis CLI:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml exec redis redis-cli"
echo ""
echo "Install Python packages:"
echo "  $DOCKER_COMPOSE -f docker-compose.yml exec backend pip install package-name"
echo "  (Don't forget to update requirements.txt!)"
echo ""
echo "Install npm packages (frontend):"
echo "  cd ../front && npm install package-name"
echo "  (Container will auto-reload)"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🐛 DEBUGGING TIPS:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "If backend won't start:"
echo "  1. Check logs: $DOCKER_COMPOSE -f docker-compose.yml logs backend"
echo "  2. Verify .env file exists in ../back/"
echo "  3. Try: $DOCKER_COMPOSE -f docker-compose.yml restart backend"
echo ""
echo "If frontend won't start:"
echo "  1. Check logs: $DOCKER_COMPOSE -f docker-compose.yml logs frontend"
echo "  2. Verify .env file exists in ../front/"
echo "  3. Check if node_modules exists in ../front/"
echo ""
echo "If database errors:"
echo "  1. Check if PostgreSQL is running: $DOCKER_COMPOSE -f docker-compose.yml ps db"
echo "  2. Run migrations: $DOCKER_COMPOSE -f docker-compose.yml exec backend python manage.py migrate"
echo "  3. Fresh start: $DOCKER_COMPOSE -f docker-compose.yml down -v && ./deploy-local.sh"
echo ""
echo "If Redis/Celery issues:"
echo "  1. Check Redis: $DOCKER_COMPOSE -f docker-compose.yml exec redis redis-cli ping"
echo "  2. Check Celery worker logs: $DOCKER_COMPOSE -f docker-compose.yml logs celery_worker"
echo "  3. Restart Celery: $DOCKER_COMPOSE -f docker-compose.yml restart celery_worker celery_beat"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📚 DEVELOPMENT WORKFLOW:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Backend (Django) development:"
echo "  • Code changes auto-reload (thanks to runserver)"
echo "  • Add/modify models → makemigrations → migrate"
echo "  • Files are in: ../back/"
echo ""
echo "Frontend (React) development:"
echo "  • Code changes auto-reload (Vite HMR)"
echo "  • Files are in: ../front/src/"
echo "  • Install packages: cd ../front && npm install"
echo ""
echo "Testing webhooks locally:"
echo "  • Use ngrok: ngrok http 8000"
echo "  • Update BACKEND_URL in .env with ngrok URL"
echo "  • Register webhooks in Shopify Partner Dashboard"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔄 RE-RUN THIS SCRIPT:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Fresh start:     ./deploy-local.sh → choose option 1"
echo "Quick restart:   ./deploy-local.sh → choose option 2"
echo "Rebuild images:  ./deploy-local.sh → choose option 3"
echo "Stop services:   ./deploy-local.sh → choose option 4"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
print_success "Happy coding! 🚀"
echo ""
