#!/usr/bin/env bash

# ------------------------------------------------------------------------------
# Purpose:
#   Automate NVIDIA Container Toolkit setup for Docker CE in WSL2.
#
# Role:
#   Configures the NVIDIA repository, installs the toolkit, and sets up
#   the Docker runtime.
#
# Usage:
#   sudo bash fix-gpu-setup.sh
# ------------------------------------------------------------------------------

set -euo pipefail

# Support for WSL2 NVIDIA driver path
export PATH=$PATH:/usr/lib/wsl/lib

# --- Utility Functions ---

log() {
    echo "[GPU Setup] $*"
}

error() {
    echo "[GPU Setup] ERROR: $*" >&2
    exit 1
}

check_dependencies() {
    log "Checking dependencies..."
    for cmd in nvidia-smi curl gpg sudo sed tee systemctl; do
        if ! command -v "$cmd" &> /dev/null; then
            error "Required command '$cmd' not found. Please install it."
        fi
    done
}

configure_repository() {
    log "Step 1: Configuring NVIDIA repository..."
    local keyring="/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg"
    local list_file="/etc/apt/sources.list.d/nvidia-container-toolkit.list"

    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
        sudo gpg --dearmor -o "$keyring" --yes

    curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
        sed "s#deb https://#deb [signed-by=$keyring] https://#g" | \
        sudo tee "$list_file" > /dev/null
}

install_toolkit() {
    log "Step 2: Installing nvidia-container-toolkit..."
    sudo apt-get update
    sudo apt-get install -y nvidia-container-toolkit
}

configure_docker() {
    log "Step 3: Configuring Docker runtime..."
    sudo nvidia-ctk runtime configure --runtime=docker
}

restart_docker() {
    log "Step 4: Restarting Docker service..."
    sudo systemctl restart docker
}

# --- Main Execution ---

main() {
    log "Starting NVIDIA Container Toolkit setup for Docker CE in WSL2..."

    if ! command -v nvidia-smi &> /dev/null; then
        error "nvidia-smi not found. Ensure NVIDIA drivers are installed on Windows and WSL2 is updated."
    fi

    check_dependencies
    configure_repository
    install_toolkit
    configure_docker
    restart_docker

    log "Setup complete! Please verify with: docker run --rm --gpus all ubuntu nvidia-smi"
}

main "$@"
