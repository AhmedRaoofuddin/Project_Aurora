#!/usr/bin/env bash
set -euo pipefail

echo "======================================"
echo "Project Aurora - Local Setup (No Docker)"
echo "======================================"

PROJECT_DIR="/Users/pradeepvallat/Desktop/Project Aurora"
cd "$PROJECT_DIR"

# Load nvm
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
else
  echo "[*] Installing nvm..."
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
  . "$NVM_DIR/nvm.sh"
fi

# Install Node 16
echo "[*] Setting up Node.js 16..."
nvm install 16 2>/dev/null || true
nvm alias default 16
nvm use 16

# Install Yarn
if ! command -v yarn >/dev/null 2>&1; then
  echo "[*] Installing Yarn..."
  npm install -g yarn
fi

echo "[OK] Node $(node --version) and Yarn $(yarn --version) ready"

# Install Homebrew if not present (for MongoDB)
if ! command -v brew >/dev/null 2>&1; then
  echo "[*] Installing Homebrew (needed for MongoDB)..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Install MongoDB Community Edition
if ! command -v mongod >/dev/null 2>&1; then
  echo "[*] Installing MongoDB..."
  brew tap mongodb/brew
  brew install mongodb-community@7.0
  echo "[OK] MongoDB installed"
else
  echo "[OK] MongoDB already installed"
fi

# Step 1: Patch backend package.json
echo ""
echo "[1/5] Patching backend to use local loyalty-campaigns..."
if command -v jq >/dev/null 2>&1; then
  TMP=$(mktemp)
  jq '.dependencies["@toppev/getloyalty-campaigns"] = "file:../loyalty-campaigns"' backend/package.json > "$TMP"
  mv "$TMP" backend/package.json
else
  brew install jq
  TMP=$(mktemp)
  jq '.dependencies["@toppev/getloyalty-campaigns"] = "file:../loyalty-campaigns"' backend/package.json > "$TMP"
  mv "$TMP" backend/package.json
fi
echo "[OK] Backend patched"

# Step 2: Remove .npmrc files
echo ""
echo "[2/5] Removing private registry .npmrc files..."
rm -f backend/.npmrc panel/.npmrc loyalty-app/.npmrc
echo "[OK] .npmrc files removed"

# Step 3: Create .env files
echo ""
echo "[3/5] Creating .env files..."

cat > panel/.env <<'ENV'
PORT=3002
SKIP_PREFLIGHT_CHECK=true
ENV

cat > loyalty-app/.env <<'ENV'
PORT=3000
REACT_APP_API_URL=http://localhost:3001
SKIP_PREFLIGHT_CHECK=true
ENV

# Update backend dev.env for local MongoDB
sed -i.bak 's|MONGO_URI=mongodb://mongo:27017/myapp|MONGO_URI=mongodb://localhost:27017/myapp|g' backend/dev.env
rm -f backend/dev.env.bak

echo "[OK] .env files created"

# Step 4: Install dependencies
echo ""
echo "[4/5] Installing dependencies (this may take a few minutes)..."

echo "  [*] loyalty-campaigns..."
(cd loyalty-campaigns && yarn install --frozen-lockfile 2>/dev/null || yarn install)

echo "  [*] backend..."
(cd backend && yarn install 2>/dev/null || npm install)

echo "  [*] panel..."
(cd panel && yarn install 2>/dev/null || npm install)

echo "  [*] loyalty-app..."
(cd loyalty-app && yarn install 2>/dev/null || npm install)

echo "[OK] All dependencies installed"

# Step 5: Create run scripts
echo ""
echo "[5/5] Creating run scripts..."

cat > run-all.sh <<'RUNNER'
#!/usr/bin/env bash
set -euo pipefail

echo "======================================"
echo "Starting Project Aurora Services"
echo "======================================"

PROJECT_DIR="/Users/pradeepvallat/Desktop/Project Aurora"
cd "$PROJECT_DIR"

# Load nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
nvm use 16

# Start MongoDB
echo "[*] Starting MongoDB..."
brew services start mongodb-community@7.0
sleep 3

# Wait for MongoDB to be ready
echo "[*] Waiting for MongoDB..."
for i in {1..30}; do
  if mongosh --eval "db.version()" >/dev/null 2>&1; then
    echo "[OK] MongoDB is ready"
    break
  fi
  sleep 1
done

# Create logs directory
mkdir -p logs

echo ""
echo "[*] Starting Backend on http://localhost:3001 ..."
cd "$PROJECT_DIR/backend"
source dev.env
export MONGO_URI=mongodb://localhost:27017/myapp
nohup yarn dev > ../logs/backend.log 2>&1 &
BACKEND_PID=$!
echo "[OK] Backend PID: $BACKEND_PID"

# Wait for backend
echo "[*] Waiting for backend to be ready..."
sleep 10
for i in {1..30}; do
  if curl -fsS http://localhost:3001/status >/dev/null 2>&1; then
    echo "[OK] Backend is ready"
    break
  fi
  sleep 2
done

echo ""
echo "[*] Starting Panel on http://localhost:3002 ..."
cd "$PROJECT_DIR/panel"
nohup yarn start > ../logs/panel.log 2>&1 &
PANEL_PID=$!
echo "[OK] Panel PID: $PANEL_PID"

echo ""
echo "[*] Starting PWA App on http://localhost:3000 ..."
cd "$PROJECT_DIR/loyalty-app"
nohup yarn start > ../logs/pwa.log 2>&1 &
PWA_PID=$!
echo "[OK] PWA PID: $PWA_PID"

cd "$PROJECT_DIR"

# Save PIDs
echo "$BACKEND_PID" > logs/backend.pid
echo "$PANEL_PID" > logs/panel.pid
echo "$PWA_PID" > logs/pwa.pid

echo ""
echo "======================================"
echo "✓ All Services Started!"
echo "======================================"
echo ""
echo "Services:"
echo "  • Backend:  http://localhost:3001 (PID: $BACKEND_PID)"
echo "  • Panel:    http://localhost:3002 (PID: $PANEL_PID)"
echo "  • PWA:      http://localhost:3000 (PID: $PWA_PID)"
echo ""
echo "Logs:"
echo "  • Backend:  tail -f logs/backend.log"
echo "  • Panel:    tail -f logs/panel.log"
echo "  • PWA:      tail -f logs/pwa.log"
echo ""
echo "Wait ~30 seconds for all services to compile and start,"
echo "then run: ./bootstrap-user.sh"
echo ""
echo "To stop all services: ./stop-all.sh"
echo ""
RUNNER

cat > stop-all.sh <<'STOPPER'
#!/usr/bin/env bash
set -euo pipefail

echo "Stopping all services..."

PROJECT_DIR="/Users/pradeepvallat/Desktop/Project Aurora"
cd "$PROJECT_DIR"

# Stop processes
if [ -f logs/backend.pid ]; then
  kill $(cat logs/backend.pid) 2>/dev/null || true
  rm logs/backend.pid
fi

if [ -f logs/panel.pid ]; then
  kill $(cat logs/panel.pid) 2>/dev/null || true
  rm logs/panel.pid
fi

if [ -f logs/pwa.pid ]; then
  kill $(cat logs/pwa.pid) 2>/dev/null || true
  rm logs/pwa.pid
fi

# Kill any remaining processes on the ports
lsof -ti:3000 | xargs kill -9 2>/dev/null || true
lsof -ti:3001 | xargs kill -9 2>/dev/null || true
lsof -ti:3002 | xargs kill -9 2>/dev/null || true

# Stop MongoDB
brew services stop mongodb-community@7.0

echo "All services stopped."
STOPPER

chmod +x run-all.sh stop-all.sh

echo "[OK] Run scripts created"

echo ""
echo "======================================"
echo "✓ Setup Complete!"
echo "======================================"
echo ""
echo "Next steps:"
echo "  1. ./run-all.sh         - Start all services"
echo "  2. ./bootstrap-user.sh  - Create first admin user"
echo "  3. ./stop-all.sh        - Stop all services"
echo ""

