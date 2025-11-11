# WhatsApp Booking System - Setup Guide

## Overview
Production-ready WhatsApp booking automation system with secure admin authentication, rate limiting, and spam protection.

## Features Implemented
✅ **Admin Authentication** - Secure session-based login with persistent PostgreSQL sessions  
✅ **Rate Limiting** - 10 requests per 15 minutes on signup endpoint (prevents bot abuse)  
✅ **Admin Dashboard** - View signups, update statuses, export CSV  
✅ **Twilio Integration** - WhatsApp message automation with fallback to mock mode  
✅ **Google Sheets Integration** - Automatic lead tracking with fallback to mock mode  
✅ **Security Hardening** - Protected routes, secure sessions, input validation, production-ready session storage  

---

## Environment Variables

### Required for Admin Access
```bash
# Admin Credentials (REQUIRED)
ADMIN_EMAIL=admin@yourdomain.com
ADMIN_PASSWORD_HASH=<bcrypt-hash-of-your-password>

# Session Security (REQUIRED FOR PRODUCTION)
SESSION_SECRET=<generate-random-32-char-string>
# CRITICAL: In production, this MUST be set or the server will fail to start
# Generate with: node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

### Generate Admin Password Hash
```bash
# Run this once to generate your password hash:
node -e "const bcrypt = require('bcryptjs'); bcrypt.hash('your-secure-password', 10).then(h => console.log('ADMIN_PASSWORD_HASH=' + h));"
```

### Generate SESSION_SECRET
```bash
# PRODUCTION REQUIREMENT: Generate a secure random secret
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
# Copy the output and set as SESSION_SECRET environment variable
```

### Required for Twilio WhatsApp
```bash
TWILIO_ACCOUNT_SID=AC...
TWILIO_AUTH_TOKEN=...
TWILIO_PHONE_NUMBER=whatsapp:+14155238886
```

### Optional: Google Sheets Integration
```bash
GOOGLE_SHEET_ID=<your-sheet-id>
GOOGLE_SERVICE_ACCOUNT_KEY=<service-account-json>
# OR use Replit integration (recommended)
```

### Required for Production: PostgreSQL Database
```bash
# PostgreSQL connection string (REQUIRED FOR PERSISTENT SESSIONS)
DATABASE_URL=postgresql://user:password@host:5432/database

# Without DATABASE_URL:
# - Sessions stored in memory (development only)
# - Sessions lost on server restart
# - Cannot scale horizontally

# With DATABASE_URL:
# - Sessions stored in PostgreSQL (production-ready)
# - Sessions persist across restarts
# - Supports multiple server instances
# - Auto-creates 'session' table on first run
```

---

## Initial Setup

### 1. Install Dependencies
```bash
npm install
```

### 2. Configure Environment Variables
Create a `.env` file in the project root:
```bash
# Copy and customize:
ADMIN_EMAIL=admin@example.com
ADMIN_PASSWORD_HASH=<generated-hash>
SESSION_SECRET=<random-32-chars>
TWILIO_ACCOUNT_SID=your_sid
TWILIO_AUTH_TOKEN=your_token
TWILIO_PHONE_NUMBER=whatsapp:+14155238886
```

### 3. Test Locally
```bash
npm run dev
```

Access the application:
- Landing Page: `http://localhost:5000`
- Admin Login: `http://localhost:5000/login`
- Admin Dashboard: `http://localhost:5000/admin` (requires login)

---

## Admin Dashboard Access

### First Time Login
1. Navigate to `/login`
2. Enter your `ADMIN_EMAIL` and password (not the hash!)
3. Access protected `/admin` dashboard

### Features:
- **View all signups** with real-time status
- **Update lead status** (new, contacted, demo_scheduled, converted, etc.)
- **Export to CSV** for external analysis
- **Statistics dashboard** showing conversion metrics

---

## Twilio WhatsApp Setup

### Step 1: Get Twilio Credentials
1. Create account at [Twilio Console](https://console.twilio.com)
2. Get WhatsApp Sandbox number or activate production number
3. Copy Account SID, Auth Token, and WhatsApp number

### Step 2: Configure Environment
```bash
TWILIO_ACCOUNT_SID=ACxxxxx...
TWILIO_AUTH_TOKEN=xxxxxxx
TWILIO_PHONE_NUMBER=whatsapp:+14155238886
```

### Step 3: Test Integration
Submit a test signup form. Check server logs:
```
✅ WhatsApp message sent to +1234567890
```

If you see `⚠️ Twilio running in mock mode`, credentials are missing or invalid.

### Step 4: Verify Message Delivery
- Check recipient's WhatsApp
- Confirm message from your Twilio number
- Verify message content matches template in `server/services/twilio.ts`

---

## Google reCAPTCHA Integration (Optional)

CAPTCHA integration is prepared but requires setup:

### Step 1: Get reCAPTCHA Keys
1. Visit [Google reCAPTCHA Admin](https://www.google.com/recaptcha/admin)
2. Register your site (use v2 or v3)
3. Get Site Key (public) and Secret Key (private)

### Step 2: Frontend Integration
Add to `client/src/pages/landing.tsx`:

```tsx
// Add this to the form
const [captchaToken, setCaptchaToken] = useState("");

// Add reCAPTCHA widget before submit button:
<ReCAPTCHA
  sitekey="your-site-key"
  onChange={(token) => setCaptchaToken(token)}
/>

// Include token in signup mutation:
signupMutation.mutate({...data, captchaToken});
```

### Step 3: Backend Validation
Update `server/routes.ts` signup endpoint:

```typescript
// Verify CAPTCHA before creating signup
const captchaResponse = await fetch(
  `https://www.google.com/recaptcha/api/siteverify`,
  {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: `secret=${process.env.RECAPTCHA_SECRET_KEY}&response=${req.body.captchaToken}`
  }
);

const captchaData = await captchaResponse.json();
if (!captchaData.success) {
  return res.status(400).json({ error: "CAPTCHA verification failed" });
}
```

---

## Deployment

### Vercel/Replit Deployment

#### Build Command:
```bash
npm run build
```

#### Start Command:
```bash
npm run start
```

#### Environment Variables:
Set all variables from `.env` in your deployment platform settings.

### Health Check Endpoints:
- `/`: Landing page (should load)
- `/api/auth/me`: Auth status (returns JSON)

---

## Security Checklist

✅ **Admin routes protected** - Authentication middleware on all `/api/admin/*` routes  
✅ **Rate limiting** - 10 requests per 15 minutes per IP on signup endpoint (prevents bot abuse)  
✅ **Persistent sessions** - PostgreSQL-backed sessions when DATABASE_URL is set  
✅ **HTTP-only cookies** - Secure, sameSite=lax, 24-hour expiry  
✅ **SESSION_SECRET enforcement** - Server fails to start in production without SESSION_SECRET  
✅ **Password hashing** - Bcrypt with 10 rounds for admin passwords  
✅ **Input validation** - Zod schemas on all API endpoints  
✅ **Non-blocking integrations** - Twilio and Google Sheets calls don't block signup flow  
✅ **Graceful fallback** - Mock mode for development without API keys  

### Production Requirements:
1. **MUST SET** `SESSION_SECRET` - Server will exit(1) without it in production
2. **MUST SET** `DATABASE_URL` - Required for persistent sessions across restarts
3. **RECOMMENDED** Enable HTTPS (automatic on Vercel/Replit)
4. **RECOMMENDED** Set strong admin password (12+ characters)
5. **OPTIONAL** Enable CAPTCHA for high-traffic sites
6. **OPTIONAL** Monitor rate limit logs for abuse patterns

---

## Troubleshooting

### "Unauthorized" on Admin Dashboard
- Check `ADMIN_EMAIL` matches login email exactly
- Verify `ADMIN_PASSWORD_HASH` was generated correctly
- Clear browser cookies and try again

### Twilio Messages Not Sending
- Verify `TWILIO_ACCOUNT_SID` and `TWILIO_AUTH_TOKEN` are correct
- Check Twilio console for error logs
- Ensure WhatsApp number format: `whatsapp:+1234567890`
- Verify phone number is WhatsApp-enabled in Twilio

### Rate Limiting Too Strict
Current setting: 10 requests per 15 minutes per IP

To adjust, edit `server/middleware/rateLimit.ts`:
```typescript
max: 10,              // Increase this for more requests
windowMs: 15 * 60 * 1000,  // 15 minutes (adjust time window)
```

**Warning:** Increasing limits reduces bot protection. Monitor for abuse.

### Session Not Persisting
- Verify `SESSION_SECRET` is set
- Check cookie settings in `server/index.ts`
- Ensure cookies are enabled in browser

---

## Support & Next Steps

For production use:
1. Set up PostgreSQL database for persistence
2. Configure Google Sheets integration
3. Enable reCAPTCHA
4. Set up monitoring and alerts
5. Review Twilio message templates

All backend logic includes detailed comments explaining security measures and best practices.
