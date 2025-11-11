# Smoke Test Commands

These curl commands test the critical endpoints of the WhatsApp Booking System.

## Prerequisites
- Server running on `http://localhost:5000` (or replace with your deployment URL)
- Database configured and accessible
- For reCAPTCHA tests: Valid `RECAPTCHA_SECRET_KEY` set

---

## Test 1: Health Check

**Purpose**: Verify server is running and database connection is healthy

```bash
curl -X GET http://localhost:5000/api/health \
  -H "Content-Type: application/json"
```

**Expected Response** (200 OK):
```json
{
  "status": "ok",
  "db": "ok",
  "twilio": "mock",
  "uptime": 123.456,
  "timestamp": "2025-11-11T14:00:00.000Z",
  "responseTime": 15
}
```

---

## Test 2: Successful Signup

**Purpose**: Create a new lead signup

```bash
curl -X POST http://localhost:5000/api/signup \
  -H "Content-Type: application/json" \
  -d '{
    "businessName": "Sunset Salon & Spa",
    "ownerName": "Maria Garcia",
    "phone": "+14155551234",
    "businessType": "salon",
    "preferredTime": "morning",
    "recaptchaToken": "RECAPTCHA_TOKEN_PLACEHOLDER"
  }'
```

**Expected Response** (201 Created):
```json
{
  "message": "Signup successful! Check WhatsApp for confirmation.",
  "id": 1
}
```

**Notes**:
- If `RECAPTCHA_SECRET_KEY` is not set, you can omit `recaptchaToken` field
- If `RECAPTCHA_SECRET_KEY` is set, you must include a valid token from Google reCAPTCHA
- Phone number must be in international format: +[country code][number]
- Lead is saved to database even if Twilio send fails (decoupled transaction)

---

## Test 3: Rate Limit Test (Signup Endpoint)

**Purpose**: Verify rate limiting blocks excessive requests (5 req/min)

```bash
# Run this command 6 times in quick succession
for i in {1..6}; do
  echo "Request $i:"
  curl -X POST http://localhost:5000/api/signup \
    -H "Content-Type: application/json" \
    -d "{
      \"businessName\": \"Test Business $i\",
      \"ownerName\": \"Test Owner\",
      \"phone\": \"+1415555$i$i$i$i\",
      \"businessType\": \"gym\",
      \"preferredTime\": \"afternoon\"
    }"
  echo ""
done
```

**Expected Behavior**:
- Requests 1-5: Return 201 Created
- Request 6: Return 429 Too Many Requests

**Expected Response on 6th Request** (429):
```json
{
  "error": "Too many requests",
  "message": "Too many signup attempts from this IP. Please try again later."
}
```

---

## Test 4: Admin Login Rate Limit Test

**Purpose**: Verify brute-force protection on login (5 attempts per 15 min)

```bash
# Run this command 6 times in quick succession
for i in {1..6}; do
  echo "Login attempt $i:"
  curl -X POST http://localhost:5000/api/auth/login \
    -H "Content-Type: application/json" \
    -d '{
      "email": "wrong@example.com",
      "password": "wrongpassword"
    }'
  echo ""
done
```

**Expected Behavior**:
- Attempts 1-5: Return 401 Unauthorized
- Attempt 6+: Return 429 Too Many Requests

**Expected Response on 6th Attempt** (429):
```json
{
  "error": "Too many requests",
  "message": "Too many login attempts. Please try again in 15 minutes."
}
```

---

## Test 5: Unauthorized Access to Admin Endpoints

**Purpose**: Verify authentication protection

```bash
# Try to access signups without authentication
curl -X GET http://localhost:5000/api/signups \
  -H "Content-Type: application/json"
```

**Expected Response** (401 Unauthorized):
```json
{
  "error": "Unauthorized",
  "message": "Please log in to access this resource"
}
```

---

## Test 6: Successful Admin Login

**Purpose**: Verify admin authentication works

```bash
# Login with correct credentials
curl -X POST http://localhost:5000/api/auth/login \
  -H "Content-Type: application/json" \
  -c cookies.txt \
  -d '{
    "email": "admin@example.com",
    "password": "your-actual-password"
  }'
```

**Expected Response** (200 OK):
```json
{
  "message": "Login successful",
  "user": {
    "email": "admin@example.com"
  }
}
```

**Notes**:
- Replace email/password with your actual `ADMIN_EMAIL` and password (not hash)
- The `-c cookies.txt` saves the session cookie for subsequent requests

---

## Test 7: Access Admin Endpoints with Authentication

**Purpose**: Verify authenticated access works

```bash
# Get signups list (must run Test 6 first to get session cookie)
curl -X GET "http://localhost:5000/api/signups?page=1&limit=20" \
  -H "Content-Type: application/json" \
  -b cookies.txt
```

**Expected Response** (200 OK):
```json
{
  "signups": [
    {
      "id": 1,
      "businessName": "Sunset Salon & Spa",
      "ownerName": "Maria Garcia",
      "phone": "+14155551234",
      "businessType": "salon",
      "preferredTime": "morning",
      "leadStatus": "new",
      "smsStatus": "sent",
      "createdAt": "2025-11-11T14:00:00.000Z",
      "updatedAt": "2025-11-11T14:00:00.000Z"
    }
  ],
  "total": 1,
  "page": 1,
  "limit": 20,
  "totalPages": 1
}
```

---

## Test 8: Update Lead Status

**Purpose**: Verify lead status updates work

```bash
# Update signup #1 status to "contacted"
curl -X PATCH http://localhost:5000/api/signups/1 \
  -H "Content-Type: application/json" \
  -b cookies.txt \
  -d '{
    "leadStatus": "contacted"
  }'
```

**Expected Response** (200 OK):
```json
{
  "id": 1,
  "businessName": "Sunset Salon & Spa",
  "ownerName": "Maria Garcia",
  "phone": "+14155551234",
  "businessType": "salon",
  "preferredTime": "morning",
  "leadStatus": "contacted",
  "smsStatus": "sent",
  "createdAt": "2025-11-11T14:00:00.000Z",
  "updatedAt": "2025-11-11T14:00:15.000Z"
}
```

---

## Test 9: CSV Export

**Purpose**: Verify CSV streaming export works

```bash
# Export all signups to CSV
curl -X GET http://localhost:5000/api/signups/export \
  -b cookies.txt \
  -o signups-export.csv
```

**Expected Behavior**:
- Creates file `signups-export.csv` with all signup data
- CSV headers: ID, Business Name, Owner Name, Phone, Business Type, Preferred Time, Lead Status, SMS Status, Created At
- Memory-safe streaming (no full load into memory)

**Verify CSV content**:
```bash
cat signups-export.csv
```

---

## Test 10: Validation Error Test

**Purpose**: Verify input validation works

```bash
# Try signup with invalid phone format
curl -X POST http://localhost:5000/api/signup \
  -H "Content-Type: application/json" \
  -d '{
    "businessName": "Test",
    "ownerName": "Test",
    "phone": "1234567890",
    "businessType": "salon",
    "preferredTime": "morning"
  }'
```

**Expected Response** (400 Bad Request):
```json
{
  "error": "Validation error",
  "message": "Phone must be in international format with country code (e.g., +14155551212)"
}
```

---

## Cleanup

```bash
# Logout
curl -X POST http://localhost:5000/api/auth/logout \
  -b cookies.txt

# Remove cookies file
rm cookies.txt
```

---

## Full Integration Test Script

```bash
#!/bin/bash

echo "========================================="
echo "WhatsApp Booking System - Smoke Tests"
echo "========================================="
echo ""

# Test 1: Health Check
echo "Test 1: Health Check"
curl -s http://localhost:5000/api/health | jq
echo ""

# Test 2: Successful Signup
echo "Test 2: Successful Signup"
curl -s -X POST http://localhost:5000/api/signup \
  -H "Content-Type: application/json" \
  -d '{
    "businessName": "Automated Test Business",
    "ownerName": "Test User",
    "phone": "+14155559999",
    "businessType": "gym",
    "preferredTime": "evening"
  }' | jq
echo ""

# Test 3: Admin Login
echo "Test 3: Admin Login"
curl -s -X POST http://localhost:5000/api/auth/login \
  -H "Content-Type: application/json" \
  -c cookies.txt \
  -d '{
    "email": "admin@example.com",
    "password": "your-password"
  }' | jq
echo ""

# Test 4: Get Signups
echo "Test 4: Get Signups (Authenticated)"
curl -s http://localhost:5000/api/signups \
  -b cookies.txt | jq
echo ""

# Test 5: Unauthorized Access
echo "Test 5: Unauthorized Access Test"
curl -s http://localhost:5000/api/signups | jq
echo ""

# Cleanup
rm -f cookies.txt

echo "========================================="
echo "Tests Complete"
echo "========================================="
```

**Make script executable and run**:
```bash
chmod +x smoke-tests.sh
./smoke-tests.sh
```
