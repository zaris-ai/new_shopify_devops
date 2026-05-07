# Shopify Smart Offers App

A comprehensive Shopify app that helps merchants increase sales through intelligent offer suggestions and automated discount management.

## 🚀 Features

### Core Features (MVP)
- **Smart Offer Generator**: Create dynamic discount offers with various configurations
- **AI-Based Recommendations**: Heuristic-driven suggestions for optimal discounts based on:
  - Low conversion products
  - Cross-sell opportunities
  - Inventory clearance needs
- **In-Store Integration**: Automatic Shopify discount code creation
- **Analytics Dashboard**: Track offer performance, redemptions, and revenue
- **OAuth Authentication**: Secure Shopify app integration

### Technical Features
- Clean Architecture with separation of concerns
- RESTful API with Django Rest Framework
- Celery background tasks for data sync and recommendations
- Real-time webhook handling for order tracking
- React + Shopify Polaris UI
- PostgreSQL database
- Redis for caching and Celery broker

## 🏗️ Architecture

```
shopify/
├── back/                  # Django Backend
│   ├── apps/
│   │   ├── core/         # Main business logic
│   │   │   ├── models/   # Database models
│   │   │   ├── services/ # Business logic services
│   │   │   ├── tasks/    # Celery tasks
│   │   │   ├── serializers/
│   │   │   └── views/    # API endpoints
│   │   ├── authentication/  # OAuth & auth
│   │   ├── analytics/       # Metrics & reporting
│   │   └── webhooks/        # Shopify webhooks
│   ├── config/          # Django settings
│   ├── requirements.txt
│   └── Dockerfile
│
└── front/                # React Frontend
    ├── src/
    │   ├── pages/       # Page components
    │   ├── api/         # API client
    │   ├── App.jsx
    │   └── main.jsx
    ├── package.json
    └── Dockerfile
```

## 🛠️ Tech Stack

### Backend
- **Framework**: Django 5.0, Django REST Framework 3.14
- **Database**: PostgreSQL 15
- **Task Queue**: Celery 5.3 + Redis
- **API Integration**: Shopify Admin API (GraphQL/REST)
- **Security**: HMAC verification, encrypted token storage

### Frontend
- **Framework**: React 18
- **UI Library**: Shopify Polaris 12
- **Build Tool**: Vite 5
- **State Management**: TanStack Query (React Query)
- **Shopify Integration**: App Bridge 3.7

## 📦 Installation

### Prerequisites
- Python 3.11+
- Node.js 20+
- PostgreSQL 15+
- Redis 7+
- Docker & Docker Compose (optional)

### Option 1: Docker Setup (Recommended)

1. **Clone the repository**
   ```bash
   cd /Users/hamidba/Documents/DjangoProjects/shopify
   ```

2. **Create environment files**
   ```bash
   # Backend
   cp back/.env.example back/.env
   # Edit back/.env with your Shopify credentials
   
   # Frontend
   cp front/.env.example front/.env
   # Edit front/.env with your API key
   ```

3. **Start all services**
   ```bash
   docker-compose up -d
   ```

4. **Create Django superuser**
   ```bash
   docker-compose exec backend python manage.py createsuperuser
   ```

5. **Access the application**
   - Frontend: http://localhost:3000
   - Backend API: http://localhost:8000
   - Django Admin: http://localhost:8000/admin

### Option 2: Manual Setup

#### Backend Setup

1. **Create virtual environment**
   ```bash
   cd back
   python -m venv venv
   source venv/bin/activate  # On macOS/Linux
   # venv\Scripts\activate  # On Windows
   ```

2. **Install dependencies**
   ```bash
   pip install -r requirements.txt
   ```

3. **Configure environment**
   ```bash
   cp .env.example .env
   # Edit .env with your settings
   ```

4. **Run migrations**
   ```bash
   python manage.py migrate
   ```

5. **Create superuser**
   ```bash
   python manage.py createsuperuser
   ```

6. **Start development server**
   ```bash
   python manage.py runserver
   ```

7. **Start Celery worker** (in a new terminal)
   ```bash
   celery -A config worker --loglevel=info
   ```

8. **Start Celery beat** (in a new terminal)
   ```bash
   celery -A config beat --loglevel=info
   ```

#### Frontend Setup

1. **Install dependencies**
   ```bash
   cd front
   npm install
   ```

2. **Configure environment**
   ```bash
   cp .env.example .env
   # Edit .env with your Shopify API key
   ```

3. **Start development server**
   ```bash
   npm run dev
   ```

4. **Access the app**
   - Frontend: http://localhost:3000
   - Backend API: http://localhost:8000

## 🔧 Configuration

### Shopify App Setup

1. **Create a Shopify Partner Account**
   - Visit https://partners.shopify.com/
   - Create a new account or log in

2. **Create a new App**
   - Go to Apps → Create app
   - Choose "Custom app"
   - Fill in app details

3. **Configure OAuth**
   - Set App URL: `https://your-domain.com`
   - Set Redirect URLs: `https://your-domain.com/auth/callback`
   - Select required scopes:
     - `read_products`
     - `read_orders`
     - `read_customers`
     - `write_discounts`
     - `read_price_rules`

4. **Get API Credentials**
   - Copy API key and API secret
   - Update `.env` files in both back and front

5. **Configure Webhooks**
   - In Shopify Partner Dashboard, set webhook URL:
     - `https://your-domain.com/webhooks/{topic}/`
   - Subscribe to topics:
     - `orders/create`
     - `orders/updated`
     - `products/update`
     - `app/uninstalled`

### Environment Variables

#### Backend (.env)
```bash
SECRET_KEY=your-django-secret-key
DEBUG=True
ALLOWED_HOSTS=localhost,127.0.0.1

DB_NAME=shopify_app
DB_USER=postgres
DB_PASSWORD=postgres
DB_HOST=localhost
DB_PORT=5432

REDIS_URL=redis://localhost:6379/0
CELERY_BROKER_URL=redis://localhost:6379/0

SHOPIFY_API_KEY=your-api-key
SHOPIFY_API_SECRET=your-api-secret
SHOPIFY_SCOPES=read_products,read_orders,read_customers,write_discounts
SHOPIFY_APP_URL=https://your-app-url.com
```

#### Frontend (.env)
```bash
VITE_SHOPIFY_API_KEY=your-api-key
VITE_API_URL=http://localhost:8000
```

## 📖 API Documentation

### Authentication
All API endpoints require shop authentication via `X-Shopify-Shop-Domain` header.

### Endpoints

#### Shop
- `GET /api/shop/settings/` - Get shop settings
- `POST /api/shop/sync/` - Trigger data sync

#### Products
- `GET /api/products/` - List products
- `GET /api/products/{id}/` - Get product details

#### Offers
- `GET /api/offers/` - List offers
- `POST /api/offers/` - Create offer
- `GET /api/offers/{id}/` - Get offer details
- `PATCH /api/offers/{id}/` - Update offer
- `DELETE /api/offers/{id}/` - Delete offer
- `POST /api/offers/{id}/apply/` - Apply offer to Shopify
- `POST /api/offers/{id}/pause/` - Pause offer
- `POST /api/offers/{id}/resume/` - Resume offer

#### Recommendations
- `GET /api/recommendations/` - List recommendations
- `POST /api/recommendations/generate/` - Generate recommendations
- `POST /api/recommendations/{id}/respond/` - Accept/reject recommendation

#### Analytics
- `GET /api/analytics/dashboard/` - Dashboard metrics
- `GET /api/analytics/offers/{id}/` - Offer analytics

## 🧪 Testing

```bash
# Backend tests
cd back
python manage.py test

# Frontend tests
cd front
npm run test
```

## 🚢 Deployment

### Using Docker Compose (Production)

1. **Update environment files for production**
   ```bash
   # Set DEBUG=False
   # Use strong SECRET_KEY
   # Configure production database
   # Set proper ALLOWED_HOSTS
   ```

2. **Build and start**
   ```bash
   docker-compose -f docker-compose.prod.yml up -d --build
   ```

3. **Collect static files**
   ```bash
   docker-compose exec backend python manage.py collectstatic --noinput
   ```

### Manual Deployment

See deployment guides for:
- AWS (EC2, RDS, ElastiCache)
- Heroku
- DigitalOcean
- Your preferred hosting provider

## 📚 Development

### Code Structure

#### Backend (Django)
- **Models**: Database schema definitions
- **Services**: Business logic layer
- **Serializers**: API data serialization
- **Views**: API endpoints
- **Tasks**: Background jobs (Celery)
- **Queries**: Database query optimization

#### Frontend (React)
- **Pages**: Route components
- **Components**: Reusable UI components (if needed)
- **API**: API client and hooks
- **Utils**: Helper functions

### Adding New Features

1. **Backend**
   - Add model in `apps/core/models/`
   - Create service in `apps/core/services/`
   - Add serializer in `apps/core/serializers/`
   - Create view in `apps/core/views/`
   - Add URL in `apps/core/urls.py`

2. **Frontend**
   - Add page in `src/pages/`
   - Add API method in `src/api/client.js`
   - Add route in `src/routes.jsx`

## 🐛 Troubleshooting

### Common Issues

**Database connection error**
- Ensure PostgreSQL is running
- Check DB credentials in `.env`

**Celery tasks not running**
- Ensure Redis is running
- Check Celery worker and beat are started

**Frontend API calls failing**
- Check CORS settings in Django
- Verify API_URL in frontend `.env`

**Shopify OAuth fails**
- Verify API credentials
- Check redirect URLs match exactly
- Ensure app is installed on a test store

## 📄 License

This project is proprietary. All rights reserved.

## 👥 Contributing

This is a private project. Contributions are managed internally.

## 📧 Support

For support, please contact the development team.

---

## 🎯 Roadmap

### Future Enhancements (Post-MVP)
- [ ] Machine Learning-based recommendations
- [ ] A/B testing for offers
- [ ] Customer segmentation
- [ ] Email/SMS integration (Klaviyo, Twilio)
- [ ] Predictive analytics
- [ ] Theme app extension for storefront popups
- [ ] Multi-language support
- [ ] Advanced reporting and exports

---

Built with ❤️ using Django, React, and Shopify Polaris
