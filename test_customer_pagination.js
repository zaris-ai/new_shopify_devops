// Test script to verify customer pagination API
const baseUrl = 'http://localhost:8000/api/customers/';
const headers = {
  'X-Shopify-Shop-Domain': 'hamidbastore.myshopify.com',
  'Content-Type': 'application/json'
};

async function testPagination() {
  console.log('🧪 Testing Customer Pagination API');
  console.log('=====================================\n');
  
  try {
    // Test page 1
    console.log('📄 Testing Page 1:');
    const page1Response = await fetch(`${baseUrl}?page=1`, { headers });
    const page1Data = await page1Response.json();
    
    console.log(`  Total customers: ${page1Data.count}`);
    console.log(`  Results on page 1: ${page1Data.results.length}`);
    console.log(`  Next page URL: ${page1Data.next || 'None'}`);
    console.log(`  Previous page URL: ${page1Data.previous || 'None'}`);
    
    // Test page 2 if it exists
    if (page1Data.next) {
      console.log('\n📄 Testing Page 2:');
      const page2Response = await fetch(page1Data.next, { headers });
      const page2Data = await page2Response.json();
      
      console.log(`  Total customers: ${page2Data.count}`);
      console.log(`  Results on page 2: ${page2Data.results.length}`);
      console.log(`  Next page URL: ${page2Data.next || 'None'}`);
      console.log(`  Previous page URL: ${page2Data.previous || 'None'}`);
      
      // Calculate totals
      const totalOnBothPages = page1Data.results.length + page2Data.results.length;
      console.log(`\n📊 Summary:`);
      console.log(`  Expected total customers: ${page1Data.count}`);
      console.log(`  Customers on page 1 + 2: ${totalOnBothPages}`);
      console.log(`  Remaining: ${page1Data.count - totalOnBothPages}`);
      
      if (totalOnBothPages <= page1Data.count) {
        console.log('  ✅ Pagination is working correctly!');
      } else {
        console.log('  ❌ Pagination has issues');
      }
    } else {
      console.log('\n📊 Summary:');
      console.log('  All customers fit on one page - no pagination needed');
      console.log('  ✅ Single page response is correct!');
    }
    
    // Test with filter
    console.log('\n🔍 Testing with segment filter (loyal):');
    const loyalResponse = await fetch(`${baseUrl}?segment=loyal`, { headers });
    const loyalData = await loyalResponse.json();
    console.log(`  Loyal customers: ${loyalData.count || loyalData.results.length}`);
    console.log(`  Results returned: ${loyalData.results.length}`);
    
  } catch (error) {
    console.error('❌ Test failed:', error.message);
  }
}

// Run the test
testPagination();