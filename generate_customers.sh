#!/bin/bash
# Quick script to generate customer test data

echo "🚀 Customer Test Data Generator"
echo "==============================="
echo ""

# Check if virtual environment exists
if [ -d "venv" ]; then
    echo "✅ Found virtual environment"
    source venv/bin/activate
elif [ -d "../venv" ]; then
    echo "✅ Found virtual environment in parent directory"
    source ../venv/bin/activate
elif [ -d "env" ]; then
    echo "✅ Found environment"
    source env/bin/activate
else
    echo "⚠️  No virtual environment found!"
    echo "   Please activate your Python environment first:"
    echo "   source venv/bin/activate"
    echo ""
    echo "   Or run directly:"
    echo "   python manage.py shell -c \"exec(open('generate_customer_test_data.py').read())\""
    exit 1
fi

cd back 2>/dev/null || cd .

echo "📊 Generating customer test data..."
echo ""

python manage.py shell -c "exec(open('generate_customer_test_data.py').read())"

echo ""
echo "✅ Done! Check CUSTOMER_TEST_DATA.md for usage guide"
