#!/bin/bash
echo "=========================================="
echo "PROJECT AURORA - SERVICE STATUS"
echo "=========================================="
echo ""

# Check MongoDB
echo -n "MongoDB (27017): "
if mongosh --eval "db.version()" --quiet > /dev/null 2>&1; then
  echo "✓ RUNNING"
else
  echo "✗ NOT RUNNING"
fi

# Check Backend
echo -n "Backend (3001):  "
if curl -s http://localhost:3001/status > /dev/null 2>&1; then
  echo "✓ RUNNING - http://localhost:3001"
else
  echo "✗ NOT RUNNING"
fi

# Check Panel
echo -n "Panel (3002):    "
if curl -s http://localhost:3002 > /dev/null 2>&1; then
  echo "✓ RUNNING - http://localhost:3002"
else
  echo "✗ NOT RUNNING"
fi

# Check PWA
echo -n "PWA (3000):      "
if curl -s http://localhost:3000 > /dev/null 2>&1; then
  echo "✓ RUNNING - http://localhost:3000"
else
  echo "⏳ STARTING (may take 30-60 seconds)"
  echo ""
  echo "Check logs: tail -f logs/pwa.log"
fi

echo ""
echo "Login: owner@example.com / changeme123"
echo "=========================================="
