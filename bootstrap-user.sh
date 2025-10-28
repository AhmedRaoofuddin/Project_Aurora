#!/usr/bin/env bash
set -euo pipefail

echo "======================================"
echo "Project Aurora - Bootstrap First User"
echo "======================================"

# Default credentials
EMAIL="${EMAIL:-owner@example.com}"
PASSWORD="${PASSWORD:-changeme123}"

echo ""
echo "Creating first admin user:"
echo "  Email:    $EMAIL"
echo "  Password: $PASSWORD"
echo ""

# Wait for backend to be ready
echo "[*] Checking backend availability..."
BACKEND_URL="http://localhost:3001"
ATTEMPTS=0
until curl -fsS "$BACKEND_URL/status" >/dev/null 2>&1; do
  if [ $ATTEMPTS -eq 0 ]; then
    echo "[*] Waiting for backend to be ready..."
  fi
  sleep 2
  ATTEMPTS=$((ATTEMPTS+1))
  if [ $ATTEMPTS -gt 30 ]; then
    echo "[ERR] Backend is not responding at $BACKEND_URL"
    echo "[TIP] Check if services are running: docker compose -f docker-compose.dev.yml ps"
    exit 1
  fi
done
echo "[OK] Backend is ready"

# Create temp cookie jar
COOKIEJAR=$(mktemp)
trap "rm -f $COOKIEJAR" EXIT

# Step 1: Register user
echo ""
echo "[1/4] Registering user..."
REGISTER_RESPONSE=$(curl -fsS -X POST "$BACKEND_URL/user/register" \
  -H 'Content-Type: application/json' \
  -d '{
    "email":"'"$EMAIL"'",
    "password":"'"$PASSWORD"'",
    "acceptAll": true
  }' 2>&1)

if echo "$REGISTER_RESPONSE" | grep -q "email"; then
  echo "[OK] User registered successfully"
elif echo "$REGISTER_RESPONSE" | grep -qi "already"; then
  echo "[OK] User already exists"
else
  echo "[WARN] Registration response: $REGISTER_RESPONSE"
fi

# Step 2: Login
echo ""
echo "[2/4] Logging in..."
LOGIN_RESPONSE=$(curl -fsS -c "$COOKIEJAR" -b "$COOKIEJAR" -X POST "$BACKEND_URL/user/login" \
  -H 'Content-Type: application/json' \
  -d '{"email":"'"$EMAIL"'","password":"'"$PASSWORD"'"}' 2>&1)

if echo "$LOGIN_RESPONSE" | grep -q "email"; then
  echo "[OK] Login successful"
else
  echo "[ERR] Login failed: $LOGIN_RESPONSE"
  exit 1
fi

# Step 3: Create business
echo ""
echo "[3/4] Creating business..."
BUSINESS_RESPONSE=$(curl -fsS -c "$COOKIEJAR" -b "$COOKIEJAR" -X POST "$BACKEND_URL/business/create" \
  -H 'Content-Type: application/json' \
  -d '{
    "name":"Demo Coffee Shop",
    "description":"Demo merchant for development and testing",
    "contactEmail":"'"$EMAIL"'"
  }' 2>&1)

if echo "$BUSINESS_RESPONSE" | grep -q "name"; then
  echo "[OK] Business created successfully"
elif echo "$BUSINESS_RESPONSE" | grep -qi "already\|exist"; then
  echo "[OK] Business already exists"
else
  echo "[WARN] Business creation response: $BUSINESS_RESPONSE"
fi

# Step 4: Verify setup
echo ""
echo "[4/4] Verifying setup..."
ME_RESPONSE=$(curl -fsS -b "$COOKIEJAR" "$BACKEND_URL/user/me" 2>&1)

if echo "$ME_RESPONSE" | grep -q "business"; then
  echo "[OK] User has business role"
else
  echo "[WARN] Could not verify business role"
fi

echo ""
echo "======================================"
echo "✓ Bootstrap Complete!"
echo "======================================"
echo ""
echo "Login Credentials:"
echo "  Email:    $EMAIL"
echo "  Password: $PASSWORD"
echo ""
echo "Access the application:"
echo "  • Panel (Admin): http://localhost:3002"
echo "  • PWA (Customer): http://localhost:3000"
echo ""
echo "You can now:"
echo "  1. Open http://localhost:3002 in your browser"
echo "  2. Log in with the credentials above"
echo "  3. Start configuring your loyalty program!"
echo ""

