// Shopify Web Pixel Extension
// This JavaScript code runs on the storefront and tracks customer behavior

// Initialize the pixel
analytics.subscribe("page_viewed", async (event) => {
  await trackEvent({
    event_type: "page_view",
    page_url: event.context.document.location.href,
    page_title: event.context.document.title,
    referrer: event.context.document.referrer,
  }, event.context);
});

analytics.subscribe("product_viewed", async (event) => {
  const product = event.data.productVariant;
  
  await trackEvent({
    event_type: "product_view",
    product_id: product.product.id.toString(),
    product_title: product.product.title,
    product_price: parseFloat(product.price.amount),
    variant_id: product.id.toString(),
    variant_title: product.title,
  }, event.context);
  
  // Request bundle recommendation
  const recommendation = await getBundleRecommendation(product.product.id.toString(), event.context);
  
  if (recommendation && recommendation.has_recommendation) {
    // Display bundle widget (you'll implement this in your theme)
    displayBundleWidget(recommendation.recommendation);
  }
});

analytics.subscribe("collection_viewed", async (event) => {
  const collection = event.data.collection;
  
  await trackEvent({
    event_type: "collection_view",
    collection_id: collection.id.toString(),
    collection_title: collection.title,
  }, event.context);
});

analytics.subscribe("search_submitted", async (event) => {
  await trackEvent({
    event_type: "search",
    search_query: event.data.searchResult.query,
  }, event.context);
});

analytics.subscribe("product_added_to_cart", async (event) => {
  const item = event.data.cartLine;
  
  await trackEvent({
    event_type: "add_to_cart",
    product_id: item.merchandise.product.id.toString(),
    product_title: item.merchandise.product.title,
    product_price: parseFloat(item.merchandise.price.amount),
    variant_id: item.merchandise.id.toString(),
    quantity: item.quantity,
    cart_total: await getCartTotal(),
    cart_items: await getCartItems(),
  }, event.context);
});

analytics.subscribe("product_removed_from_cart", async (event) => {
  const item = event.data.cartLine;
  
  await trackEvent({
    event_type: "remove_from_cart",
    product_id: item.merchandise.product.id.toString(),
    cart_total: await getCartTotal(),
    cart_items: await getCartItems(),
  }, event.context);
});

analytics.subscribe("checkout_started", async (event) => {
  const checkout = event.data.checkout;
  
  await trackEvent({
    event_type: "checkout_started",
    checkout_token: checkout.token,
    cart_total: parseFloat(checkout.totalPrice.amount),
    cart_item_count: checkout.lineItems.length,
  }, event.context);
});

analytics.subscribe("checkout_completed", async (event) => {
  const checkout = event.data.checkout;
  
  await trackEvent({
    event_type: "checkout_completed",
    checkout_token: checkout.token,
    order_id: checkout.order?.id.toString(),
    cart_total: parseFloat(checkout.totalPrice.amount),
  }, event.context);
});

analytics.subscribe("payment_info_submitted", async (event) => {
  await trackEvent({
    event_type: "payment_info_submitted",
    checkout_token: event.data.checkout.token,
  }, event.context);
});

// Helper function to track events
async function trackEvent(eventData, context) {
  const sessionId = getOrCreateSessionId();
  const shopDomain = context?.document?.location?.hostname || 'hamidbastore.myshopify.com';
  
  // Add session and customer info
  const payload = {
    ...eventData,
    session_id: sessionId,
    customer_id: context?.customer?.id?.toString() || null,
    customer_email: context?.customer?.email || null,
    device_type: getDeviceType(),
    user_agent: context?.navigator?.userAgent || 'unknown',
    referrer: context?.document?.referrer || '',
    timestamp: new Date().toISOString(),
  };
  
  // Add UTM parameters if present
  const urlSearch = context?.document?.location?.search || '';
  if (urlSearch.includes('utm_source')) {
    const urlParams = new URLSearchParams(urlSearch);
    if (urlParams.has('utm_source')) {
      payload.utm_source = urlParams.get('utm_source');
    }
    if (urlParams.has('utm_campaign')) {
      payload.utm_campaign = urlParams.get('utm_campaign');
    }
  }
  
  try {
    // Send to your backend
    await fetch(`https://api.arkaanalyzer.com/api/analytics/customer/pixel/track/`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Shopify-Shop-Domain': shopDomain,
      },
      body: JSON.stringify(payload),
    });
  } catch (error) {
    console.error('Pixel tracking error:', error);
  }
}

// Get bundle recommendation from your backend
async function getBundleRecommendation(productId, context) {
  const sessionId = getOrCreateSessionId();
  const shopDomain = context?.document?.location?.hostname || 'hamidbastore.myshopify.com';
  
  try {
    const response = await fetch(`https://api.arkaanalyzer.com/api/analytics/customer/pixel/bundle-recommendation/`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Shopify-Shop-Domain': shopDomain,
      },
      body: JSON.stringify({
        session_id: sessionId,
        product_id: productId,
      }),
    });
    
    return await response.json();
  } catch (error) {
    console.error('Bundle recommendation error:', error);
    return null;
  }
}

// Track bundle interaction
async function trackBundleInteraction(recommendationId, action, shopDomain = 'hamidbastore.myshopify.com') {
  try {
    await fetch(`https://api.arkaanalyzer.com/api/analytics/customer/pixel/bundle-interaction/`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Shopify-Shop-Domain': shopDomain,
      },
      body: JSON.stringify({
        recommendation_id: recommendationId,
        action: action, // 'shown', 'clicked', 'accepted'
      }),
    });
  } catch (error) {
    console.error('Bundle interaction tracking error:', error);
  }
}

// Helper functions
function getOrCreateSessionId() {
  let sessionId = sessionStorage.getItem('smart_offers_session_id');
  
  if (!sessionId) {
    sessionId = generateUUID();
    sessionStorage.setItem('smart_offers_session_id', sessionId);
  }
  
  return sessionId;
}

function generateUUID() {
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function(c) {
    const r = Math.random() * 16 | 0;
    const v = c === 'x' ? r : (r & 0x3 | 0x8);
    return v.toString(16);
  });
}

function getDeviceType() {
  // In pixel sandbox, we can't access window.innerWidth
  // Return 'unknown' or infer from user agent if available
  return 'desktop'; // Default
}

async function getCartTotal() {
  // Get cart data from Shopify
  try {
    const response = await fetch('/cart.js');
    const cart = await response.json();
    return cart.total_price / 100; // Convert from cents to dollars
  } catch (error) {
    return 0;
  }
}

async function getCartItems() {
  try {
    const response = await fetch('/cart.js');
    const cart = await response.json();
    return cart.items.map(item => ({
      product_id: item.product_id.toString(),
      variant_id: item.variant_id.toString(),
      quantity: item.quantity,
      price: item.price / 100,
    }));
  } catch (error) {
    return [];
  }
}

// Display bundle widget on product page
function displayBundleWidget(recommendation) {
  // Track that recommendation was shown
  trackBundleInteraction(recommendation.id, 'shown');
  
  // Create widget HTML (customize styling to match your theme)
  const widget = document.createElement('div');
  widget.className = 'smart-offers-bundle-widget';
  widget.innerHTML = `
    <div class="bundle-header">
      <h3>🎁 Frequently Bought Together</h3>
      <p>Save ${recommendation.discount_percent}% when you buy this bundle!</p>
    </div>
    <div class="bundle-products">
      ${recommendation.bundle_products.map(product => `
        <div class="bundle-product">
          <h4>${product.title}</h4>
          <p>$${product.price.toFixed(2)}</p>
          <small>${product.reason}</small>
        </div>
      `).join(' + ')}
    </div>
    <div class="bundle-savings">
      <p>Bundle Value: <s>$${recommendation.bundle_value.toFixed(2)}</s></p>
      <p class="savings">You Save: $${recommendation.savings.toFixed(2)}</p>
    </div>
    <button class="bundle-add-to-cart" onclick="addBundleToCart(${recommendation.id})">
      Add Bundle to Cart
    </button>
  `;
  
  // Insert widget into page (you'll need to adjust selector based on your theme)
  const insertPoint = document.querySelector('.product-form') || 
                      document.querySelector('.product-info');
  
  if (insertPoint) {
    insertPoint.parentNode.insertBefore(widget, insertPoint.nextSibling);
  }
}

// Add bundle to cart
window.addBundleToCart = async function(recommendationId) {
  trackBundleInteraction(recommendationId, 'clicked');
  
  // You'll need to implement adding multiple products to cart
  // This is a simplified version - adapt to your theme
  
  alert('Bundle functionality - implement cart addition based on your theme');
  
  // After successful add:
  trackBundleInteraction(recommendationId, 'accepted');
};
