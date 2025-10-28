#!/usr/bin/env bash
set -euo pipefail

echo "======================================"
echo "Project Aurora - Environment Setup"
echo "======================================"

PROJECT_DIR="/Users/pradeepvallat/Desktop/Project Aurora"
cd "$PROJECT_DIR"

# Detect OS
OS_NAME="$(uname -s)"
echo "[*] Detected OS: $OS_NAME"

if [[ "$OS_NAME" == "Darwin" ]]; then
  # macOS Setup
  echo "[*] Setting up macOS environment..."
  
  # Install Homebrew if not present
  if ! command -v brew >/dev/null 2>&1; then
    echo "[*] Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  else
    echo "[OK] Homebrew already installed"
  fi
  
  # Install Docker Desktop
  if ! command -v docker >/dev/null 2>&1; then
    echo "[*] Installing Docker Desktop..."
    brew install --cask docker
    echo "[*] Please start Docker Desktop from Applications and wait for it to be ready"
    echo "[*] After Docker is ready, re-run this script"
    exit 0
  else
    echo "[OK] Docker already installed"
  fi
  
  # Install nvm if not present
  if [ ! -d "$HOME/.nvm" ]; then
    echo "[*] Installing nvm..."
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
  else
    echo "[OK] nvm already installed"
  fi
  
  # Install jq, curl, wget
  brew install jq curl wget 2>/dev/null || echo "[OK] Tools already installed"
  
elif [[ "$OS_NAME" == "Linux" ]]; then
  # Linux Setup
  echo "[*] Setting up Linux environment..."
  
  if command -v apt >/dev/null 2>&1; then
    sudo apt update
    sudo apt install -y ca-certificates curl gnupg lsb-release jq git wget
    
    # Install Docker Engine
    if ! command -v docker >/dev/null 2>&1; then
      echo "[*] Installing Docker Engine..."
      sudo install -m 0755 -d /etc/apt/keyrings
      curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
      echo \
        "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
        $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
        sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
      sudo apt update
      sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
      sudo usermod -aG docker "$USER"
    else
      echo "[OK] Docker already installed"
    fi
  fi
  
  # Install nvm if not present
  if [ ! -d "$HOME/.nvm" ]; then
    echo "[*] Installing nvm..."
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
  else
    echo "[OK] nvm already installed"
  fi
fi

# Setup Node via nvm
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
  echo "[*] Installing Node.js 16..."
  nvm install 16
  nvm alias default 16
  nvm use 16
  echo "[OK] Node $(node --version) installed"
else
  echo "[WARN] nvm not loaded, please restart your shell and re-run this script"
  exit 1
fi

# Install Yarn globally
if ! command -v yarn >/dev/null 2>&1; then
  echo "[*] Installing Yarn..."
  npm install -g yarn
else
  echo "[OK] Yarn already installed"
fi

# Wait for Docker to be ready on macOS
if [[ "$OS_NAME" == "Darwin" ]]; then
  echo "[*] Checking if Docker is running..."
  ATTEMPTS=0
  until docker info >/dev/null 2>&1; do
    if [ $ATTEMPTS -eq 0 ]; then
      echo "[*] Docker is not running. Please start Docker Desktop from Applications."
      read -p "Press Enter once Docker Desktop is running..." -r
    fi
    sleep 2
    ATTEMPTS=$((ATTEMPTS+1))
    if [ $ATTEMPTS -gt 60 ]; then
      echo "[ERR] Docker is not responding. Please start Docker Desktop manually."
      exit 1
    fi
  done
  echo "[OK] Docker is running"
fi

echo ""
echo "======================================"
echo "✓ Prerequisites installed successfully!"
echo "======================================"

