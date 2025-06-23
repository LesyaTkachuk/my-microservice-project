#!/bin/bash
set -e  # Exit on error

# Ensure script is run with bash
if [ -z "$BASH_VERSION" ]; then
  echo "❌ This script must be run with bash, not sh."
  exit 1
fi

# Do NOT run this script with sudo
if [ "$EUID" -eq 0 ]; then
  echo "❌ Please do NOT run this script as root or with sudo."
  exit 1
fi

# Full path to virtual environment
VENV_DIR="/home/ubuntu/devtools_venv"
ACTIVATE_PATH="$VENV_DIR/bin/activate"

# Helper: check if a command is available
is_installed() {
  command -v "$1" >/dev/null 2>&1
}

echo "🔍 Updating package list..."
sudo apt update

# -----------------------
# Docker
# -----------------------
if is_installed docker; then
  echo "✅ Docker is already installed."
else
  echo "🔧 Installing Docker..."
  sudo apt install -y ca-certificates curl gnupg lsb-release
  sudo mkdir -p /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
  sudo apt update
  sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  echo "✅ Docker installed successfully."
fi

# -----------------------
# Docker Compose (via docker compose CLI)
# -----------------------
if docker compose version >/dev/null 2>&1; then
  echo "✅ Docker Compose is available via Docker CLI."
else
  echo "⚠️ Docker Compose not found. Check Docker installation."
fi

# -----------------------
# Python 3.9+
# -----------------------
if is_installed python3 && python3 --version | grep -qE "3\.[9-9]|[1-9][0-9]"; then
  echo "✅ Python 3.9+ is already installed."
else
  echo "🔧 Installing Python 3.9..."
  sudo apt install -y python3.9 python3.9-dev
  sudo update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.9 1
fi

# -----------------------
# pip3
# -----------------------
if is_installed pip3; then
  echo "✅ pip3 is already installed."
else
  echo "🔧 Installing pip3..."
  sudo apt install -y python3-pip
fi

# -----------------------
# venv and ensurepip
# -----------------------
PY_VERSION=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
VENV_PACKAGE="python${PY_VERSION}-venv"

if ! dpkg -s "$VENV_PACKAGE" >/dev/null 2>&1; then
  echo "🔧 Installing $VENV_PACKAGE..."
  sudo apt install -y "$VENV_PACKAGE"
fi

echo "📦 Checking ensurepip..."
if ! python3 -m ensurepip --version >/dev/null 2>&1; then
  echo "🔧 Installing python3-full to enable ensurepip..."
  sudo apt install -y python3-full
fi

# -----------------------
# Create virtual environment
# -----------------------
if [ ! -d "$VENV_DIR" ]; then
  echo "🔧 Creating virtual environment in $VENV_DIR..."
  if ! python3 -m venv "$VENV_DIR"; then
    echo "❌ Failed to create virtual environment. Trying to fix..."
    sudo apt install -y python3-full "$VENV_PACKAGE"
    python3 -m venv "$VENV_DIR" || {
      echo "❌ Still failed to create virtual environment. Aborting."
      exit 1
    }
  fi
else
  echo "✅ Virtual environment already exists."
fi

# -----------------------
# Activate and install Django
# -----------------------
echo "📦 Activating virtual environment..."

if [ -f "$ACTIVATE_PATH" ]; then
  . "$ACTIVATE_PATH"
else
  echo "❌ Activation script not found at $ACTIVATE_PATH"
  exit 1
fi

if pip show django >/dev/null 2>&1; then
  echo "✅ Django is already installed in the virtual environment."
else
  echo "🔧 Installing Django..."
  pip install --upgrade pip
  pip install django
  echo "✅ Django installed successfully."
fi

deactivate

echo "✅ All development tools installed successfully."
echo "📌 To activate the virtual environment, run: source $ACTIVATE_PATH"
