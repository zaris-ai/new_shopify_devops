#!/usr/bin/env python3
"""
Convert platform products CSV to Shopify product CSV format
"""
import csv
import re
from typing import Dict, List

def clean_text(text: str) -> str:
    """Clean and sanitize text for Shopify"""
    if not text:
        return ""
    # Remove extra whitespace
    text = " ".join(text.split())
    return text

def extract_color_from_name(name: str) -> str:
    """Try to extract color from product name"""
    # Common Persian color keywords
    colors = {
        'قرمز': 'Red',
        'آبی': 'Blue',
        'سبز': 'Green',
        'زرد': 'Yellow',
        'سفید': 'White',
        'مشکی': 'Black',
        'نقره‌ای': 'Silver',
        'طلایی': 'Gold',
        'کرم': 'Cream',
        'خاکستری': 'Gray',
        'قهوه‌ای': 'Brown',
        'بنفش': 'Purple',
        'نارنجی': 'Orange',
        'صورتی': 'Pink'
    }
    
    for persian, english in colors.items():
        if persian in name:
            return english
    return ""

def format_price(price_str: str) -> str:
    """Convert Rial price to Dollar (divide by 10000 for simplification)"""
    try:
        if not price_str or price_str == '':
            return ""
        price = float(price_str)
        # Convert Rial to approximate USD (1 USD ≈ 42000 Rial, but using 10000 for easier numbers)
        return f"{price / 10000:.2f}"
    except (ValueError, TypeError):
        return ""

def convert_to_shopify(input_file: str, output_file: str):
    """Convert platform CSV to Shopify CSV format"""
    
    with open(input_file, 'r', encoding='utf-8') as infile:
        reader = csv.DictReader(infile)
        products = list(reader)
    
    # Shopify CSV headers
    shopify_headers = [
        'Handle', 'Title', 'Body (HTML)', 'Vendor', 'Product Category', 'Type',
        'Tags', 'Published', 'Option1 Name', 'Option1 Value', 'Option2 Name',
        'Option2 Value', 'Option3 Name', 'Option3 Value', 'Variant SKU',
        'Variant Grams', 'Variant Inventory Tracker', 'Variant Inventory Qty',
        'Variant Inventory Policy', 'Variant Fulfillment Service', 'Variant Price',
        'Variant Compare At Price', 'Variant Requires Shipping', 'Variant Taxable',
        'Variant Barcode', 'Image Src', 'Image Position', 'Image Alt Text',
        'Gift Card', 'SEO Title', 'SEO Description', 'Google Shopping / Google Product Category',
        'Google Shopping / Gender', 'Google Shopping / Age Group', 'Google Shopping / MPN',
        'Google Shopping / Condition', 'Google Shopping / Custom Product', 'Variant Image',
        'Variant Weight Unit', 'Variant Tax Code', 'Cost per item',
        'Included / United States', 'Price / United States', 'Compare At Price / United States',
        'Included / International', 'Price / International', 'Compare At Price / International',
        'Status'
    ]
    
    shopify_products = []
    
    for product in products:
        # Skip if essential data is missing
        if not product.get('name'):
            continue
            
        # Create handle from product name
        handle = re.sub(r'[^\w\s-]', '', product['name'])
        handle = re.sub(r'[-\s]+', '-', handle)
        handle = handle.strip('-').lower()
        
        # Get basic product info
        title = clean_text(product['name'])
        sku = product.get('sku', '')
        price = format_price(product.get('price', ''))
        reference_price = format_price(product.get('reference_price', ''))
        stock = product.get('seller_stock', '0')
        
        # Extract color if available
        color = extract_color_from_name(title)
        
        # Create product description from available data
        description = f"<p>{title}</p>"
        if product.get('link'):
            description += f"<p>Original product link: {product['link']}</p>"
        
        # Get image URL
        image_url = product.get('img', '')
        
        # Create Shopify row
        shopify_row = {
            'Handle': handle,
            'Title': title,
            'Body (HTML)': description,
            'Vendor': 'My Store',
            'Product Category': 'Apparel & Accessories',
            'Type': 'Product',
            'Tags': 'Imported',
            'Published': 'TRUE',
            'Option1 Name': 'Color' if color else '',
            'Option1 Value': color if color else '',
            'Option2 Name': '',
            'Option2 Value': '',
            'Option3 Name': '',
            'Option3 Value': '',
            'Variant SKU': sku,
            'Variant Grams': '100',
            'Variant Inventory Tracker': 'shopify',
            'Variant Inventory Qty': stock,
            'Variant Inventory Policy': 'deny',
            'Variant Fulfillment Service': 'manual',
            'Variant Price': price,
            'Variant Compare At Price': reference_price if reference_price else '',
            'Variant Requires Shipping': 'TRUE',
            'Variant Taxable': 'TRUE',
            'Variant Barcode': product.get('id', ''),
            'Image Src': image_url,
            'Image Position': '1',
            'Image Alt Text': title,
            'Gift Card': 'FALSE',
            'SEO Title': title,
            'SEO Description': title,
            'Google Shopping / Google Product Category': '',
            'Google Shopping / Gender': 'unisex',
            'Google Shopping / Age Group': 'adult',
            'Google Shopping / MPN': sku,
            'Google Shopping / Condition': 'new',
            'Google Shopping / Custom Product': 'TRUE',
            'Variant Image': '',
            'Variant Weight Unit': 'g',
            'Variant Tax Code': '',
            'Cost per item': format_price(product.get('buy_price', '')),
            'Included / United States': 'TRUE',
            'Price / United States': '',
            'Compare At Price / United States': '',
            'Included / International': 'TRUE',
            'Price / International': '',
            'Compare At Price / International': '',
            'Status': 'active'
        }
        
        shopify_products.append(shopify_row)
    
    # Write to Shopify CSV
    with open(output_file, 'w', encoding='utf-8', newline='') as outfile:
        writer = csv.DictWriter(outfile, fieldnames=shopify_headers)
        writer.writeheader()
        writer.writerows(shopify_products)
    
    print(f"✓ Conversion complete!")
    print(f"✓ Converted {len(shopify_products)} products")
    print(f"✓ Output file: {output_file}")

if __name__ == "__main__":
    input_file = "my_platform_products.csv"
    output_file = "shopify_products_import.csv"
    
    print("Converting products to Shopify format...")
    convert_to_shopify(input_file, output_file)
