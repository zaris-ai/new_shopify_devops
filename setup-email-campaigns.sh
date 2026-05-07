#!/bin/bash
# Email Campaign Setup Script
# Run this to set up the email campaign system

set -e  # Exit on error

echo "🚀 Setting up Email Campaign System..."
echo "========================================"

# Navigate to backend directory
cd "$(dirname "$0")/back"

# Step 1: Install Python dependencies
echo ""
echo "📦 Step 1: Installing Python packages..."
echo "   - sendgrid (email delivery)"
echo "   - premailer (CSS inlining for emails)"
echo "   - drf-spectacular (API docs)"
pip install sendgrid premailer drf-spectacular

# Step 2: Run migrations
echo ""
echo "🗄️  Step 2: Creating database tables..."
python manage.py migrate email_campaigns

echo ""
echo "✅ Installation complete!"
echo ""
echo "========================================"
echo "� SANDBOX MODE (Default)"
echo "========================================"
echo ""
echo "The email system is now in SANDBOX MODE:"
echo "- ✅ All features work (campaigns, tracking, admin)"
echo "- ✅ Emails logged to console and files"
echo "- ✅ No actual emails sent (perfect for testing)"
echo "- ✅ Zero cost, no API key needed"
echo ""
echo "HTML emails saved to: back/logs/sandbox_emails/"
echo ""
echo "To test:"
echo "  python manage.py shell"
echo "  >>> from apps.core.models import Shop, Offer"
echo "  >>> shop = Shop.objects.first()"
echo "  >>> offer = Offer.objects.create("
echo "  ...     shop=shop,"
echo "  ...     name='Test - 20% Off',"
echo "  ...     status='active',  # Triggers email in sandbox!"
echo "  ...     discount_value=20,"
echo "  ...     discount_type='percentage'"
echo "  ... )"
echo ""
echo "  Check: back/logs/sandbox_emails/*.html"
echo ""
echo "========================================"
echo "📧 PRODUCTION MODE (Optional)"
echo "========================================"
echo ""
echo "When ready to send real emails, add to .env:"
echo ""
echo "  SENDGRID_API_KEY=SG.your_api_key_here"
echo "  SENDGRID_FROM_EMAIL=noreply@yourdomain.com"
echo "  SENDGRID_FROM_NAME=Your Store Name"
echo ""
echo "And verify your sender:"
echo "  Visit: https://app.sendgrid.com/settings/sender_auth"
echo ""
echo "========================================"
echo "📚 Documentation:"
echo "========================================"
echo ""
echo "- EMAIL_SANDBOX_MODE.md - Complete sandbox guide"
echo "- EMAIL_INTEGRATION_GUIDE.md - Full integration guide"
echo "- EMAIL_SETUP_CHECKLIST.md - Quick setup checklist"
echo "- md/EMAIL_ARCHITECTURE_DIAGRAM.md - System architecture"
echo ""
echo "🎉 Ready to test email campaigns in sandbox mode!"
echo ""
