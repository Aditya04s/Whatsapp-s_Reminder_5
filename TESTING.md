# WhatsApp Booking System - Testing Guide

## Smoke Tests

### 1. Health Check
Tests that the server and database are operational.

```bash
curl -X GET http://localhost:5000/api/health
```

**Expected Response:**
```json
{
  "status": "ok",
  "timestamp": "2025-11-11T12:43:11.541Z",
  "db": "ok",
  "twilio": "mock_mode"
}
```

### 2. Signup Endpoint - Success
Tests successful signup creation with Twilio WhatsApp notification (mock mode).

```bash
curl -X POST http://localhost:5000/api/signup \
  -H "Content-Type: application/json" \
  -d '{
    "businessName": "Test Salon",
    "ownerName": "John Doe",
    "whatsappNumber": "+1234567890",
    "businessType": "salon",
    "preferredDemoTime": "morning"
  }'
```

**Expected Response:**
```json
{
  "id": 1,
  "businessName": "Test Salon",
  "ownerName": "John Doe",
  "whatsappNumber": "+1234567890",
  "businessType": "salon",
  "preferredDemoTime": "morning",
  "status": "new",
  "smsStatus": "sent",
  "signupDate": "2025-11-11T12:45:19.026Z",
  "createdAt": "2025-11-11T12:45:19.026Z"
}
```

**Server Logs** should show:
- Twilio mock mode message being sent
- Google Sheets mock mode tracking
- Transaction completion

### 3. Rate Limiting Test
Tests that the signup endpoint enforces rate limits (10 requests per 15 minutes per IP).

```bash
# Send 11 requests quickly
for i in {1..11}; do 
  curl -X POST http://localhost:5000/api/signup \
    -H "Content-Type: application/json" \
    -d "{\"businessName\":\"Test$i\",\"ownerName\":\"Test\",\"whatsappNumber\":\"+123456$i\",\"businessType\":\"gym\",\"preferredDemoTime\":\"afternoon\"}"
  sleep 0.2
done
```

**Expected Results:**
- Requests 1-10: HTTP 201 with signup data
- Requests 11+: HTTP 429 with error message

**Expected 429 Response:**
```json
{
  "error": "Too many requests. Please try again later."
}
```

### 4. Admin Authentication - Unauthorized Access
Tests that admin endpoints are protected.

```bash
curl -X GET http://localhost:5000/api/signups
```

**Expected Response:**
```json
{
  "error": "Unauthorized. Please log in."
}
```

### 5. Admin Login - Successful
Tests admin login with correct credentials.

**Note:** Use your ADMIN_EMAIL and the password that corresponds to your ADMIN_PASSWORD_HASH.

```bash
curl -c cookies.txt -X POST http://localhost:5000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"your-admin-email@example.com","password":"your-admin-password"}'
```

**Expected Response:**
```json
{
  "message": "Login successful",
  "email": "your-admin-email@example.com"
}
```

### 6. Admin Dashboard - Authenticated Access
Tests accessing signups list with valid session.

```bash
curl -b cookies.txt -X GET http://localhost:5000/api/signups?limit=5
```

**Expected Response:**
```json
[
  {
    "id": 1,
    "businessName": "Test Salon",
    "ownerName": "John Doe",
    "whatsappNumber": "+1234567890",
    "businessType": "salon",
    "preferredDemoTime": "morning",
    "status": "new",
    "smsStatus": "sent",
    "signupDate": "2025-11-11T12:45:19.026Z",
    "createdAt": "2025-11-11T12:45:19.026Z"
  }
  // ... more signups
]
```

### 7. CSV Export - Authenticated
Tests CSV export functionality.

```bash
curl -b cookies.txt -X GET http://localhost:5000/api/signups/export -o signups.csv
```

**Expected Result:**
- File `signups.csv` downloaded
- Contains headers and all signup data

**Example CSV:**
```csv
ID,Business Name,Owner Name,WhatsApp Number,Business Type,Preferred Demo Time,Status,SMS Status,Signup Date
1,"Test Salon","John Doe",+1234567890,"salon","morning",new,sent,2025-11-11T12:45:19.026Z
```

### 8. Update Signup Status - Authenticated
Tests updating a signup's status.

```bash
curl -b cookies.txt -X PATCH http://localhost:5000/api/signups/1 \
  -H "Content-Type: application/json" \
  -d '{"status":"converted"}'
```

**Expected Response:**
```json
{
  "id": 1,
  "businessName": "Test Salon",
  "ownerName": "John Doe",
  "whatsappNumber": "+1234567890",
  "businessType": "salon",
  "preferredDemoTime": "morning",
  "status": "converted",
  "smsStatus": "sent",
  "signupDate": "2025-11-11T12:45:19.026Z",
  "createdAt": "2025-11-11T12:45:19.026Z"
}
```

## Frontend Tests

### 1. Landing Page
Navigate to http://localhost:5000/

**Expected:**
- WhatsApp Booking branding
- Signup form with all fields
- Feature highlights (Instant Confirmations, Reduce No-Shows, Save Time)

### 2. Login Page
Navigate to http://localhost:5000/login

**Expected:**
- Admin login form
- Email and password fields
- Login button

### 3. Admin Dashboard
1. Log in via /login
2. Navigate to http://localhost:5000/admin

**Expected:**
- Statistics cards (Total, New, Converted, Conversion Rate)
- Table with all signups
- Status dropdown for each signup
- Export CSV button
- Logout button

## Production Readiness Checklist

### Security ✅
- [x] Admin authentication with bcrypt hashing
- [x] Session-based auth with PostgreSQL persistence
- [x] Rate limiting (10 req/15min per IP)
- [x] Protected admin routes (401 for unauthorized)
- [x] SESSION_SECRET enforced in production
- [x] HTTP-only cookies with secure flag in production
- [x] Input validation with Zod schemas

### Database ✅
- [x] PostgreSQL with Drizzle ORM
- [x] Transaction support for signup operations
- [x] Persistent sessions in database
- [x] `sms_status` field for tracking message delivery
- [x] Schema migration completed

### Twilio Integration ✅
- [x] Retry logic (3 attempts with exponential backoff)
- [x] Detailed error logging with full response
- [x] Mock mode fallback when credentials not set
- [x] sms_status updates in database
- [x] Transaction rollback on Twilio failure

### API Endpoints ✅
- [x] POST /api/signup - With CAPTCHA verification support
- [x] GET /api/signups - With pagination (page & limit params)
- [x] PATCH /api/signups/:id - Update status
- [x] GET /api/signups/export - CSV download
- [x] POST /api/auth/login - Admin authentication
- [x] POST /api/auth/logout - Session destruction
- [x] GET /api/auth/me - Check auth status
- [x] GET /api/health - DB and Twilio health check

### Frontend ✅
- [x] Landing page with signup form
- [x] Admin login page
- [x] Admin dashboard with statistics
- [x] reCAPTCHA integration ready (requires site key)
- [x] CSV export button
- [x] Status update dropdowns
- [x] Responsive design

### Google Sheets Integration ✅
- [x] Non-blocking async tracking
- [x] Mock mode when credentials not configured
- [x] Error handling with logging

### Documentation ✅
- [x] .env.example with all variables
- [x] SETUP.md with deployment instructions
- [x] Testing guide (this file)
- [x] Environment variable descriptions

## Known Limitations

1. **reCAPTCHA** - Requires RECAPTCHA_SECRET_KEY and VITE_RECAPTCHA_SITE_KEY to be fully functional
2. **Twilio** - Running in mock mode without TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_PHONE_NUMBER
3. **Google Sheets** - Running in mock mode without GOOGLE_SHEET_ID and GOOGLE_SERVICE_ACCOUNT_KEY
4. **Admin Password** - You need to verify your ADMIN_PASSWORD_HASH matches a known password. Use `bcrypt.compare()` to test.

## Deployment Notes

- All workflows restart automatically after package installation
- Database schema is already pushed to PostgreSQL
- Frontend server runs on port 5000 (webview enabled)
- Rate limiting uses in-memory storage (consider Redis for production multi-instance deployments)
