#!/usr/bin/env bash
set -euo pipefail

echo "======================================"
echo "Project Aurora - Setup & Run"
echo "======================================"

PROJECT_DIR="/Users/pradeepvallat/Desktop/Project Aurora"
cd "$PROJECT_DIR"

# Load nvm
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
  nvm use 16 2>/dev/null || nvm use default
fi

# Step 1: Patch backend package.json to use local loyalty-campaigns
echo ""
echo "[1/7] Patching backend to use local loyalty-campaigns package..."
if command -v jq >/dev/null 2>&1; then
  TMP=$(mktemp)
  jq '.dependencies["@toppev/getloyalty-campaigns"] = "file:../loyalty-campaigns"' backend/package.json > "$TMP"
  mv "$TMP" backend/package.json
  echo "[OK] Backend package.json patched"
else
  # Fallback manual patch
  if grep -q '"@toppev/getloyalty-campaigns": "\^' backend/package.json; then
    sed -i.bak 's|"@toppev/getloyalty-campaigns": "[^"]*"|"@toppev/getloyalty-campaigns": "file:../loyalty-campaigns"|g' backend/package.json
    rm -f backend/package.json.bak
    echo "[OK] Backend package.json patched (sed)"
  else
    echo "[OK] Already using local package"
  fi
fi

# Step 2: Remove .npmrc files that require NPM_TOKEN
echo ""
echo "[2/7] Removing private registry .npmrc files..."
rm -f backend/.npmrc panel/.npmrc loyalty-app/.npmrc
echo "[OK] .npmrc files removed"

# Step 3: Create .env files for panel and loyalty-app
echo ""
echo "[3/7] Creating .env files..."

# Panel .env
cat > panel/.env <<'ENV'
PORT=3002
SKIP_PREFLIGHT_CHECK=true
ENV

echo "[OK] Created panel/.env"

# Loyalty-app .env
cat > loyalty-app/.env <<'ENV'
PORT=3000
REACT_APP_API_URL=http://localhost:3001
SKIP_PREFLIGHT_CHECK=true
ENV

echo "[OK] Created loyalty-app/.env"

# Step 4: Create improved docker-compose.dev.yml
echo ""
echo "[4/7] Creating docker-compose.dev.yml..."

cat > docker-compose.dev.yml <<'COMPOSE'
version: '3.8'

services:
  mongo:
    image: mongo:5
    container_name: loyalty-mongo
    restart: unless-stopped
    ports:
      - "27017:27017"
    volumes:
      - dbdata:/data/db
    healthcheck:
      test: echo 'db.runCommand("ping").ok' | mongosh localhost:27017/test --quiet
      interval: 10s
      timeout: 5s
      retries: 5

  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile.dev
    container_name: loyalty-backend
    restart: unless-stopped
    env_file:
      - ./backend/dev.env
    environment:
      - MONGO_URI=mongodb://mongo:27017/myapp
      - NODE_ENV=development
    volumes:
      - ./backend:/usr/src/app
      - /usr/src/app/node_modules
      - ./loyalty-campaigns:/usr/src/loyalty-campaigns
    ports:
      - "3001:3001"
    depends_on:
      mongo:
        condition: service_healthy
    command: ["npm", "run", "dev"]

  panel:
    build:
      context: ./panel
      dockerfile: Dockerfile.dev
    container_name: loyalty-panel
    restart: unless-stopped
    environment:
      - PORT=3002
      - CHOKIDAR_USEPOLLING=true
      - CI=false
      - NODE_ENV=development
    stdin_open: true
    ports:
      - "3002:3002"
    volumes:
      - ./panel:/usr/src/app
      - /usr/src/app/node_modules
    depends_on:
      - backend
    command: ["yarn", "start"]

  pwa:
    build:
      context: ./loyalty-app
      dockerfile: Dockerfile.dev
    container_name: loyalty-pwa
    restart: unless-stopped
    environment:
      - PORT=3000
      - CHOKIDAR_USEPOLLING=true
      - CI=false
      - REACT_APP_API_URL=http://localhost:3001
      - NODE_ENV=development
    stdin_open: true
    ports:
      - "3000:3000"
    volumes:
      - ./loyalty-app:/usr/src/app
      - /usr/src/app/node_modules
    depends_on:
      - backend
    command: ["yarn", "start"]

  mongo-express:
    image: mongo-express:1.0.2-18
    container_name: loyalty-mongo-express
    restart: unless-stopped
    environment:
      - ME_CONFIG_MONGODB_SERVER=mongo
      - ME_CONFIG_BASICAUTH=false
    ports:
      - "8081:8081"
    depends_on:
      - mongo

volumes:
  dbdata:
COMPOSE

echo "[OK] Created docker-compose.dev.yml"

# Step 5: Create simplified Dockerfiles for dev
echo ""
echo "[5/7] Creating development Dockerfiles..."

# Backend Dockerfile.dev
cat > backend/Dockerfile.dev <<'DOCKER'
FROM node:16

WORKDIR /usr/src/app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm install

# Copy the rest of the application
COPY . .

EXPOSE 3001

CMD ["npm", "run", "dev"]
DOCKER

echo "[OK] Created backend/Dockerfile.dev"

# Panel Dockerfile.dev
cat > panel/Dockerfile.dev <<'DOCKER'
FROM node:16

WORKDIR /usr/src/app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN yarn install

# Copy the rest of the application
COPY . .

EXPOSE 3002

CMD ["yarn", "start"]
DOCKER

echo "[OK] Created panel/Dockerfile.dev"

# Loyalty-app Dockerfile.dev
cat > loyalty-app/Dockerfile.dev <<'DOCKER'
FROM node:16

WORKDIR /usr/src/app

# Copy package files
COPY package*.json ./
COPY yarn.lock ./

# Install dependencies
RUN yarn install

# Copy the rest of the application
COPY . .

EXPOSE 3000

CMD ["yarn", "start"]
DOCKER

echo "[OK] Created loyalty-app/Dockerfile.dev"

# Step 6: Install dependencies locally
echo ""
echo "[6/7] Installing dependencies..."

echo "[*] Installing loyalty-campaigns..."
(cd loyalty-campaigns && yarn install)

echo "[*] Installing backend..."
(cd backend && yarn install)

echo "[*] Installing panel..."
(cd panel && yarn install)

echo "[*] Installing loyalty-app..."
(cd loyalty-app && yarn install)

echo "[OK] All dependencies installed"

# Step 7: Build and start Docker services
echo ""
echo "[7/7] Building and starting Docker services..."

docker compose -f docker-compose.dev.yml down -v 2>/dev/null || true
docker compose -f docker-compose.dev.yml up -d --build

echo ""
echo "======================================"
echo "Waiting for services to be ready..."
echo "======================================"

# Wait for backend
echo -n "[*] Waiting for backend (http://localhost:3001) "
for i in {1..60}; do
  if curl -fsS http://localhost:3001/status >/dev/null 2>&1; then
    echo " ✓"
    break
  fi
  echo -n "."
  sleep 2
  if [ $i -eq 60 ]; then
    echo " ✗"
    echo "[WARN] Backend did not respond in time, but it may still be starting..."
  fi
done

echo ""
echo "======================================"
echo "✓ Setup Complete!"
echo "======================================"
echo ""
echo "Services running:"
echo "  • Backend:     http://localhost:3001"
echo "  • Panel:       http://localhost:3002"
echo "  • PWA App:     http://localhost:3000"
echo "  • Mongo Admin: http://localhost:8081"
echo ""
echo "Next steps:"
echo "  1. Wait a minute for all services to fully start"
echo "  2. Run './bootstrap-user.sh' to create the first admin user"
echo "  3. Open http://localhost:3002 and log in"
echo ""
echo "To view logs: docker compose -f docker-compose.dev.yml logs -f [service]"
echo "To stop: docker compose -f docker-compose.dev.yml down"
echo ""

