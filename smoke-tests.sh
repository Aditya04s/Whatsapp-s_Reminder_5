#!/bin/bash

# WhatsApp Booking System - Automated Smoke Tests
# This script runs basic smoke tests against the API
# Usage: ./smoke-tests.sh [base_url]
# Example: ./smoke-tests.sh http://localhost:5000

set -e

BASE_URL="${1:-http://localhost:5000}"
COOKIES_FILE="test-cookies.txt"

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

# Helper functions
print_test() {
    echo -e "\n${YELLOW}========================================${NC}"
    echo -e "${YELLOW}TEST: $1${NC}"
    echo -e "${YELLOW}========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ PASS:${NC} $1"
    ((TESTS_PASSED++))
}

print_failure() {
    echo -e "${RED}✗ FAIL:${NC} $1"
    ((TESTS_FAILED++))
}

print_info() {
    echo -e "${YELLOW}ℹ INFO:${NC} $1"
}

# Cleanup function
cleanup() {
    echo -e "\n${YELLOW}Cleaning up...${NC}"
    rm -f "$COOKIES_FILE"
}

trap cleanup EXIT

echo "========================================="
echo "WhatsApp Booking System - Smoke Tests"
echo "========================================="
echo "Base URL: $BASE_URL"
echo "========================================="

# Test 1: Health Check
print_test "Health Check Endpoint"
RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/api/health")
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" -eq 200 ]; then
    print_success "Health endpoint returned 200 OK"
    echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
    
    # Check required fields
    if echo "$BODY" | jq -e '.status' > /dev/null 2>&1; then
        print_success "Health response contains 'status' field"
    else
        print_failure "Health response missing 'status' field"
    fi
    
    if echo "$BODY" | jq -e '.db' > /dev/null 2>&1; then
        print_success "Health response contains 'db' field"
    else
        print_failure "Health response missing 'db' field"
    fi
else
    print_failure "Health endpoint returned HTTP $HTTP_CODE (expected 200)"
fi

# Test 2: Successful Signup
print_test "Successful Signup (without CAPTCHA)"
SIGNUP_DATA='{
  "businessName": "Automated Test Salon",
  "ownerName": "Test User",
  "phone": "+14155559999",
  "businessType": "salon",
  "preferredTime": "morning"
}'

RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$BASE_URL/api/signup" \
  -H "Content-Type: application/json" \
  -d "$SIGNUP_DATA")
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" -eq 201 ]; then
    print_success "Signup returned 201 Created"
    echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
    
    if echo "$BODY" | jq -e '.id' > /dev/null 2>&1; then
        print_success "Signup response contains 'id' field"
        SIGNUP_ID=$(echo "$BODY" | jq -r '.id')
        print_info "Created signup with ID: $SIGNUP_ID"
    else
        print_failure "Signup response missing 'id' field"
    fi
else
    print_failure "Signup returned HTTP $HTTP_CODE (expected 201)"
    echo "$BODY"
fi

# Test 3: Signup Validation (Invalid Phone)
print_test "Signup Validation - Invalid Phone Format"
INVALID_SIGNUP='{
  "businessName": "Test",
  "ownerName": "Test",
  "phone": "1234567890",
  "businessType": "salon",
  "preferredTime": "morning"
}'

RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$BASE_URL/api/signup" \
  -H "Content-Type: application/json" \
  -d "$INVALID_SIGNUP")
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" -eq 400 ]; then
    print_success "Invalid phone format rejected with 400 Bad Request"
    echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
else
    print_failure "Invalid signup returned HTTP $HTTP_CODE (expected 400)"
fi

# Test 4: Unauthorized Access to Admin Endpoints
print_test "Unauthorized Access Protection"
RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/api/signups")
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" -eq 401 ]; then
    print_success "Unauthorized access blocked with 401"
    echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
else
    print_failure "Unauthorized access returned HTTP $HTTP_CODE (expected 401)"
fi

# Test 5: Admin Login (if credentials provided)
print_test "Admin Login"
print_info "Testing with default credentials (may fail if not configured)"

LOGIN_DATA='{
  "email": "admin@example.com",
  "password": "admin123"
}'

RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$BASE_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -c "$COOKIES_FILE" \
  -d "$LOGIN_DATA")
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" -eq 200 ]; then
    print_success "Admin login successful"
    echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
    LOGIN_SUCCESS=true
elif [ "$HTTP_CODE" -eq 401 ]; then
    print_info "Login failed with 401 (credentials not configured or incorrect)"
    print_info "Set ADMIN_EMAIL and ADMIN_PASSWORD_HASH to test authentication"
    LOGIN_SUCCESS=false
else
    print_failure "Login returned HTTP $HTTP_CODE (expected 200 or 401)"
    LOGIN_SUCCESS=false
fi

# Test 6: Authenticated Access (if login succeeded)
if [ "$LOGIN_SUCCESS" = true ]; then
    print_test "Authenticated Access to Admin Endpoints"
    
    RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/api/signups?page=1&limit=5" \
      -b "$COOKIES_FILE")
    HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
    BODY=$(echo "$RESPONSE" | head -n-1)
    
    if [ "$HTTP_CODE" -eq 200 ]; then
        print_success "Authenticated access successful"
        echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
        
        if echo "$BODY" | jq -e '.signups' > /dev/null 2>&1; then
            print_success "Response contains 'signups' array"
            SIGNUP_COUNT=$(echo "$BODY" | jq '.signups | length')
            print_info "Retrieved $SIGNUP_COUNT signups"
        fi
    else
        print_failure "Authenticated request returned HTTP $HTTP_CODE (expected 200)"
    fi
fi

# Test 7: Rate Limiting Test
print_test "Rate Limiting (Signup Endpoint)"
print_info "Sending 6 rapid requests to test 5 req/min limit..."

RATE_LIMIT_TRIGGERED=false
for i in {1..6}; do
    RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$BASE_URL/api/signup" \
      -H "Content-Type: application/json" \
      -d "{
        \"businessName\": \"Rate Test $i\",
        \"ownerName\": \"Test\",
        \"phone\": \"+1415555000$i\",
        \"businessType\": \"gym\",
        \"preferredTime\": \"afternoon\"
      }")
    HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
    
    if [ "$HTTP_CODE" -eq 429 ]; then
        print_success "Rate limit triggered on request #$i (HTTP 429)"
        RATE_LIMIT_TRIGGERED=true
        break
    fi
done

if [ "$RATE_LIMIT_TRIGGERED" = false ]; then
    print_info "Rate limit not triggered in 6 requests (may be configured higher)"
fi

# Test 8: Auth Status Check
print_test "Auth Status Endpoint"
RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/api/auth/me" \
  $([ -f "$COOKIES_FILE" ] && echo "-b $COOKIES_FILE"))
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" -eq 200 ]; then
    print_success "Auth status endpoint accessible"
    echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
else
    print_failure "Auth status returned HTTP $HTTP_CODE (expected 200)"
fi

# Summary
echo ""
echo "========================================="
echo "SMOKE TEST SUMMARY"
echo "========================================="
echo -e "Tests Passed: ${GREEN}$TESTS_PASSED${NC}"
echo -e "Tests Failed: ${RED}$TESTS_FAILED${NC}"
echo "========================================="

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}All critical tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed. Review output above.${NC}"
    exit 1
fi
