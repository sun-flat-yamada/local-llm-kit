#!/usr/bin/env bash

# ------------------------------------------------------------------------------
# Purpose:
#   Pre-verify the host (WSL2) GPU environment before creating the DevContainer.
#
# Role:
#   Check for NVIDIA Container Toolkit and execute an automated repair
#   script if the environment is not set up.
#
# Implementation:
#   Checks for the nvidia-ctk command and invokes the project's internal
#   fix-gpu-setup.sh script.
# ------------------------------------------------------------------------------

set -euo pipefail

# Support for WSL2 NVIDIA driver path
export PATH=$PATH:/usr/lib/wsl/lib

# --- Utility Functions ---

log() {
    echo "[GPU Check] $*"
}

error() {
    echo "[GPU Check] ERROR: $*" >&2
    exit 1
}

# --- Main Execution ---

main() {
    log "Checking GPU environment..."

    if command -v nvidia-ctk &> /dev/null; then
        log "nvidia-ctk found. GPU setup is correct."
        exit 0
    else
        log "WARNING: NVIDIA Container Toolkit not found in WSL2."
        log "Attempting automatic setup..."

        # Use the existing setup script.
        # Robust path calculation relative to this script
        local script_dir
        script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
        local setup_script="$script_dir/../../.agents/scripts/fix-gpu-setup.sh"

        if [ -f "$setup_script" ]; then
            log "Executing setup script: $setup_script"
            sudo bash "$setup_script"
        else
            error "Setup script not found at $setup_script"
        fi
    fi
}

main "$@"
