// Real-Time Customer Recommendations Widget
// Add this to your Shopify theme to receive instant bundle recommendations

class SmartOffersRecommendationWidget {
  constructor() {
    console.log('🚀 Initializing Smart Offers Widget...');
    
    // Check if Shopify object exists
    if (!window.Shopify || !window.Shopify.shop) {
      console.error('❌ Shopify object not found! Widget cannot initialize.');
      console.error('   Make sure this script is loaded on a Shopify store.');
      return;
    }
    
    this.sessionId = this.getOrCreateSessionId();
    this.shopDomain = window.Shopify.shop;
    this.ws = null;
    this.currentRecommendation = null;
    this.widgetContainer = null;
    
    console.log('✅ Widget initialized for shop:', this.shopDomain);
    console.log('✅ Session ID:', this.sessionId);
    
    this.init();
  }
  
  init() {
    // Connect to WebSocket
    this.connectWebSocket();
    
    // Create widget container (hidden by default)
    this.createWidgetContainer();
    
    // Listen for page visibility changes
    document.addEventListener('visibilitychange', () => {
      if (document.visibilityState === 'visible' && !this.ws) {
        this.connectWebSocket();
      }
    });
  }
  
  connectWebSocket() {
    const wsProtocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
    const wsUrl = `${wsProtocol}//api.arkaanalyzer.com/ws/analytics/?shop=${this.shopDomain}`;
    
    console.log('🔗 Connecting to Smart Offers...');
    console.log('   Shop:', this.shopDomain);
    console.log('   Session:', this.sessionId);
    console.log('   WebSocket URL:', wsUrl);
    
    try {
      this.ws = new WebSocket(wsUrl);
      
      this.ws.onopen = () => {
        console.log('✅ Smart Offers connected');
        console.log('✅ Real-time recommendations enabled');
      };
      
      this.ws.onmessage = (event) => {
        const data = JSON.parse(event.data);
        console.log('📨 Received message:', data.type);
        this.handleMessage(data);
      };
      
      this.ws.onerror = (error) => {
        console.error('❌ Smart Offers connection error:', error);
        console.error('   This might mean:');
        console.error('   1. Backend WebSocket server is not running');
        console.error('   2. CORS/firewall blocking the connection');
        console.error('   3. Wrong domain in WebSocket URL');
      };
      
      this.ws.onclose = (event) => {
        console.log('🔌 Smart Offers disconnected');
        console.log('   Code:', event.code);
        console.log('   Reason:', event.reason || 'No reason provided');
        this.ws = null;
        
        // Reconnect after 5 seconds
        console.log('   Will reconnect in 5 seconds...');
        setTimeout(() => this.connectWebSocket(), 5000);
      };
    } catch (error) {
      console.error('❌ Failed to create WebSocket:', error);
    }
  }
  
  handleMessage(data) {
    console.log('📨 Smart Offers message:', data.type);
    
    switch (data.type) {
      case 'connected':
        console.log('✅ Real-time recommendations enabled');
        break;
      
      case 'recommendation':
        this.showRecommendation(data.data);
        break;
      
      case 'targeted_offer':
        this.showTargetedOffer(data.data);
        break;
      
      case 'pong':
        // Keep-alive response
        break;
    }
  }
  
  showRecommendation(recommendation) {
    if (!recommendation) return;
    
    console.log('🎁 Showing recommendation:', recommendation.recommendation_type);
    
    this.currentRecommendation = recommendation;
    
    // Track that recommendation was shown
    this.trackRecommendationEvent('shown');
    
    // Build and display widget
    this.renderRecommendationWidget(recommendation);
    
    // Show widget with animation
    this.widgetContainer.style.display = 'block';
    setTimeout(() => {
      this.widgetContainer.classList.add('visible');
    }, 100);
    
    // Auto-hide after 30 seconds if not interacted with
    this.autoHideTimer = setTimeout(() => {
      this.hideWidget();
    }, 30000);
  }
  
  renderRecommendationWidget(rec) {
    const urgencyBadge = rec.urgency === 'high' 
      ? '<span class="urgency-badge high">⚡ Limited Time</span>' 
      : '';
    
    const html = `
      <div class="smart-offers-widget-content">
        <button class="close-btn" onclick="smartOffersWidget.hideWidget()">×</button>
        
        <div class="widget-header">
          <h3>${rec.message}</h3>
          ${urgencyBadge}
        </div>
        
        <div class="recommendation-products">
          ${rec.products.map((product, index) => `
            <div class="rec-product">
              <div class="product-info">
                <span class="product-number">${index + 1}</span>
                <div>
                  <h4>${product.title}</h4>
                  <p class="product-reason">${product.reason}</p>
                  ${product.price ? `<p class="product-price">$${product.price.toFixed(2)}</p>` : ''}
                </div>
              </div>
            </div>
          `).join('')}
        </div>
        
        <div class="widget-footer">
          <div class="savings-info">
            <p class="bundle-value">Bundle Value: <s>$${rec.bundle_value.toFixed(2)}</s></p>
            <p class="savings-amount">Save ${rec.discount_percent}% = <strong>$${rec.savings.toFixed(2)}</strong></p>
          </div>
          
          <button class="add-bundle-btn" onclick="smartOffersWidget.acceptRecommendation()">
            Add Bundle to Cart
          </button>
          
          <button class="view-details-btn" onclick="smartOffersWidget.viewRecommendationDetails()">
            View Details
          </button>
        </div>
        
        <p class="confidence-indicator">
          ${this.getConfidenceMessage(rec.confidence)}
        </p>
      </div>
    `;
    
    this.widgetContainer.innerHTML = html;
  }
  
  getConfidenceMessage(confidence) {
    if (confidence > 0.8) {
      return '⭐⭐⭐ Highly recommended based on customer behavior';
    } else if (confidence > 0.6) {
      return '⭐⭐ Popular combination';
    } else {
      return '⭐ Trending now';
    }
  }
  
  acceptRecommendation() {
    if (!this.currentRecommendation) return;
    
    // Track acceptance
    this.trackRecommendationEvent('accepted');
    
    // Add products to cart
    const products = this.currentRecommendation.products;
    
    // Show loading
    const btn = this.widgetContainer.querySelector('.add-bundle-btn');
    btn.textContent = 'Adding to cart...';
    btn.disabled = true;
    
    // Add each product to cart
    this.addProductsToCart(products)
      .then(() => {
        // Show success
        btn.textContent = '✓ Added to Cart!';
        btn.classList.add('success');
        
        // Hide widget after 2 seconds
        setTimeout(() => {
          this.hideWidget();
          
          // Optionally redirect to cart
          // window.location.href = '/cart';
        }, 2000);
      })
      .catch((error) => {
        console.error('Error adding to cart:', error);
        btn.textContent = 'Error - Try Again';
        btn.disabled = false;
      });
  }
  
  async addProductsToCart(products) {
    // Get variant IDs for products (you'll need to fetch these)
    const items = products.map(product => ({
      id: product.variant_id || product.product_id, // Use variant ID if available
      quantity: 1
    }));
    
    // Add to cart using Shopify Ajax API
    const response = await fetch('/cart/add.js', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ items })
    });
    
    if (!response.ok) {
      throw new Error('Failed to add to cart');
    }
    
    // Update cart count in theme
    const cart = await response.json();
    this.updateCartCount(cart.item_count);
    
    return cart;
  }
  
  updateCartCount(count) {
    // Update cart count in your theme
    const cartCountElements = document.querySelectorAll('[data-cart-count]');
    cartCountElements.forEach(el => {
      el.textContent = count;
    });
  }
  
  viewRecommendationDetails() {
    // Track click
    this.trackRecommendationEvent('clicked');
    
    // Navigate to first product or show modal with all products
    if (this.currentRecommendation.products.length > 0) {
      // Option 1: Navigate to first product
      // window.location.href = `/products/${this.currentRecommendation.products[0].handle}`;
      
      // Option 2: Open all products in collection view
      // This requires creating a temporary collection or using search
      const productIds = this.currentRecommendation.products
        .map(p => p.product_id)
        .join(',');
      
      console.log('Product IDs:', productIds);
      // You can open a modal or navigate to a search page
    }
  }
  
  hideWidget() {
    this.widgetContainer.classList.remove('visible');
    
    setTimeout(() => {
      this.widgetContainer.style.display = 'none';
    }, 300);
    
    if (this.autoHideTimer) {
      clearTimeout(this.autoHideTimer);
    }
  }
  
  trackRecommendationEvent(eventType) {
    if (!this.currentRecommendation || !this.ws) return;
    
    // Find recommendation ID (should be added by backend)
    const recommendationId = this.currentRecommendation.id || 
                            this.currentRecommendation.recommendation_id;
    
    if (recommendationId) {
      this.ws.send(JSON.stringify({
        type: `recommendation_${eventType}`,
        recommendation_id: recommendationId
      }));
    }
  }
  
  createWidgetContainer() {
    // Create widget container
    this.widgetContainer = document.createElement('div');
    this.widgetContainer.id = 'smart-offers-widget';
    this.widgetContainer.className = 'smart-offers-widget';
    this.widgetContainer.style.display = 'none';
    
    document.body.appendChild(this.widgetContainer);
    
    // Add CSS
    this.injectStyles();
  }
  
  injectStyles() {
    const style = document.createElement('style');
    style.textContent = `
      .smart-offers-widget {
        position: fixed;
        bottom: 20px;
        right: 20px;
        width: 400px;
        max-width: calc(100vw - 40px);
        background: white;
        border-radius: 12px;
        box-shadow: 0 8px 32px rgba(0, 0, 0, 0.15);
        z-index: 10000;
        opacity: 0;
        transform: translateY(20px);
        transition: opacity 0.3s ease, transform 0.3s ease;
      }
      
      .smart-offers-widget.visible {
        opacity: 1;
        transform: translateY(0);
      }
      
      .smart-offers-widget-content {
        padding: 20px;
      }
      
      .close-btn {
        position: absolute;
        top: 10px;
        right: 10px;
        background: none;
        border: none;
        font-size: 24px;
        cursor: pointer;
        color: #999;
        padding: 5px 10px;
      }
      
      .close-btn:hover {
        color: #333;
      }
      
      .widget-header {
        margin-bottom: 15px;
      }
      
      .widget-header h3 {
        margin: 0 0 8px 0;
        font-size: 18px;
        color: #333;
      }
      
      .urgency-badge {
        display: inline-block;
        padding: 4px 12px;
        border-radius: 12px;
        font-size: 12px;
        font-weight: 600;
      }
      
      .urgency-badge.high {
        background: #ff6b6b;
        color: white;
      }
      
      .recommendation-products {
        margin: 15px 0;
        max-height: 300px;
        overflow-y: auto;
      }
      
      .rec-product {
        padding: 12px;
        background: #f8f9fa;
        border-radius: 8px;
        margin-bottom: 10px;
      }
      
      .product-info {
        display: flex;
        gap: 12px;
        align-items: flex-start;
      }
      
      .product-number {
        display: inline-flex;
        align-items: center;
        justify-content: center;
        width: 24px;
        height: 24px;
        background: #007bff;
        color: white;
        border-radius: 50%;
        font-size: 12px;
        font-weight: 600;
        flex-shrink: 0;
      }
      
      .rec-product h4 {
        margin: 0 0 4px 0;
        font-size: 14px;
        color: #333;
      }
      
      .product-reason {
        margin: 0 0 4px 0;
        font-size: 12px;
        color: #666;
      }
      
      .product-price {
        margin: 0;
        font-size: 14px;
        font-weight: 600;
        color: #007bff;
      }
      
      .widget-footer {
        border-top: 1px solid #eee;
        padding-top: 15px;
      }
      
      .savings-info {
        margin-bottom: 12px;
        text-align: center;
      }
      
      .bundle-value {
        margin: 0 0 4px 0;
        font-size: 13px;
        color: #666;
      }
      
      .savings-amount {
        margin: 0;
        font-size: 18px;
        color: #28a745;
        font-weight: 700;
      }
      
      .add-bundle-btn,
      .view-details-btn {
        width: 100%;
        padding: 12px;
        border: none;
        border-radius: 6px;
        font-size: 14px;
        font-weight: 600;
        cursor: pointer;
        transition: all 0.2s;
        margin-bottom: 8px;
      }
      
      .add-bundle-btn {
        background: #007bff;
        color: white;
      }
      
      .add-bundle-btn:hover {
        background: #0056b3;
      }
      
      .add-bundle-btn.success {
        background: #28a745;
      }
      
      .view-details-btn {
        background: white;
        color: #007bff;
        border: 1px solid #007bff;
      }
      
      .view-details-btn:hover {
        background: #f8f9fa;
      }
      
      .confidence-indicator {
        margin: 12px 0 0 0;
        font-size: 11px;
        color: #999;
        text-align: center;
      }
      
      @media (max-width: 768px) {
        .smart-offers-widget {
          bottom: 0;
          right: 0;
          left: 0;
          width: 100%;
          max-width: 100%;
          border-radius: 12px 12px 0 0;
        }
      }
    `;
    
    document.head.appendChild(style);
  }
  
  getOrCreateSessionId() {
    let sessionId = sessionStorage.getItem('smart_offers_session_id');
    
    if (!sessionId) {
      sessionId = this.generateUUID();
      sessionStorage.setItem('smart_offers_session_id', sessionId);
    }
    
    return sessionId;
  }
  
  generateUUID() {
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function(c) {
      const r = Math.random() * 16 | 0;
      const v = c === 'x' ? r : (r & 0x3 | 0x8);
      return v.toString(16);
    });
  }
}

// Initialize widget when DOM is ready
if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', () => {
    window.smartOffersWidget = new SmartOffersRecommendationWidget();
  });
} else {
  window.smartOffersWidget = new SmartOffersRecommendationWidget();
}
