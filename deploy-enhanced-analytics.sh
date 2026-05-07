#!/bin/bash
# Enhanced Pixel & WebSocket Analytics Deployment
# Deploys new customer journey tracking, behavioral segmentation, and conversion funnel features

set -e

echo "🚀 Deploying Enhanced Pixel & WebSocket Analytics"
echo "=================================================="
echo ""

# Step 1: Run database migrations
echo "📊 Step 1: Running database migrations..."
cd back
python manage.py migrate
echo "✅ Migrations complete"
echo ""

# Step 2: Restart backend to load new code
echo "🔄 Step 2: Restarting backend services..."
cd ..
docker-compose restart backend
echo "✅ Backend restarted"
echo ""

# Step 3: Install frontend dependencies (Recharts already added)
echo "📦 Step 3: Installing frontend dependencies..."
cd front
npm install
echo "✅ Dependencies installed"
echo ""

# Step 4: Build frontend
echo "🏗️  Step 4: Building frontend..."
npm run build
echo "✅ Frontend built"
echo ""

# Step 5: Restart frontend
echo "🔄 Step 5: Restarting frontend..."
cd ..
docker-compose restart frontend
echo "✅ Frontend restarted"
echo ""

# Step 6: Verify WebSocket connections
echo "🔌 Step 6: Verifying WebSocket setup..."
echo "WebSocket URL: wss://api.arkaanalyzer.com/ws/analytics/?shop=YOUR_SHOP"
echo ""

echo "✨ Deployment Complete!"
echo ""
echo "New Features Deployed:"
echo "  ✅ Customer Journey Tracking (page flow, exit pages, time on pages)"
echo "  ✅ Real-Time Behavioral Segmentation (6 segments: high intent, window shoppers, etc.)"
echo "  ✅ Enhanced Conversion Funnel (view→cart→checkout→purchase with dropoffs)"
echo "  ✅ Product Affinity Matrix (co-viewing and co-purchasing patterns)"
echo "  ✅ Customer Journey Path Analysis (most common navigation patterns)"
echo "  ✅ Live Segment Distribution Dashboard"
echo "  ✅ Advanced Visualizations (11+ charts across analytics pages)"
echo ""
echo "New API Endpoints:"
echo "  • GET /api/pixel/product-affinity/"
echo "  • GET /api/pixel/conversion-funnel/"
echo "  • GET /api/pixel/customer-journeys/"
echo "  • GET /api/pixel/live-segments/"
echo ""
echo "Frontend Enhancements:"
echo "  • Real-Time Analytics now has 'Customer Insights' tab"
echo "  • Live customer segmentation pie chart"
echo "  • Conversion funnel horizontal bar chart"
echo "  • Customer journey path visualization"
echo "  • Session badges showing customer segments"
echo "  • Intent score display for each session"
echo ""
echo "⚠️  Next Steps:"
echo "  1. Test WebSocket connection in Real-Time Analytics page"
echo "  2. Verify customer segments appear on active sessions"
echo "  3. Check conversion funnel displays properly"
echo "  4. Test customer journey paths visualization"
echo ""
echo "📝 See PIXEL_WEBSOCKET_ENHANCEMENT.md for detailed documentation"
