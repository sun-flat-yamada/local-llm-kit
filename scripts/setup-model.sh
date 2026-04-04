#!/usr/bin/env bash

# ------------------------------------------------------------------------------
# Purpose:
#   Automate model setup and dynamic model selection after DevContainer startup.
#
# Role:
#   Detect optimal models based on GPU VRAM, download models, and create
#   aliases for LiteLLM routing.
#
# Implementation:
#   Calculates VRAM via nvidia-smi, determines models using jq thresholds,
#   and manages models via Ollama API.
# ------------------------------------------------------------------------------

set -euo pipefail

# --- Configuration ---
CONFIG_DIR="/workspace/llm-config"
MODELS_FILE="$CONFIG_DIR/models.json"
THRESHOLDS_FILE="$CONFIG_DIR/auto-thresholds.json"
ALIAS_FILE="$CONFIG_DIR/auto-model-alias.json"
OLLAMA_HOST="http://ollama:11434"

# --- Utility Functions ---

log() {
    echo "[Model Setup] $*"
}

error() {
    echo "[Model Setup] ERROR: $*" >&2
    exit 1
}

check_dependencies() {
    for cmd in jq curl nvidia-smi; do
        if ! command -v "$cmd" &> /dev/null; then
            if [ "$cmd" != "nvidia-smi" ]; then
                error "Required command '$cmd' not found. Please install it."
            fi
        fi
    done
}

wait_for_ollama() {
    log "Waiting for Ollama service at $OLLAMA_HOST..."
    local max_retries=30
    local retry_count=0
    until curl -s "$OLLAMA_HOST/api/tags" > /dev/null; do
        sleep 2
        retry_count=$((retry_count + 1))
        if [ "$retry_count" -ge "$max_retries" ]; then
            error "Ollama service timed out."
        fi
    done
    log "Ollama service is up."
}

get_vram_gb() {
    local vram_gb=0
    if command -v nvidia-smi &> /dev/null; then
        local vram_mb_sum
        vram_mb_sum=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | awk '{sum+=$1} END {print sum}')
        if [ -n "$vram_mb_sum" ]; then
            vram_gb=$((vram_mb_sum / 1024))
        fi
    fi
    echo "$vram_gb"
}

resolve_auto_model() {
    local vram_gb
    vram_gb=$(get_vram_gb)
    log "Detected Total GPU VRAM: ${vram_gb}GB"

    local model=""
    if [ -f "$THRESHOLDS_FILE" ]; then
        if [ "$vram_gb" -gt 0 ]; then
            model=$(jq -r "[.thresholds[] | select(.min_vram_gb <= $vram_gb)] | sort_by(.min_vram_gb) | reverse | .[0].model // empty" "$THRESHOLDS_FILE")
        else
            model=$(jq -r '.cpu_fallback // empty' "$THRESHOLDS_FILE")
        fi
    fi

    if [ -z "$model" ] || [ "$model" = "null" ]; then
        model="qwen3.5:1.5b"
        log "Warning: Threshold parsing failed or no match. Using safe fallback: $model"
    fi

    echo "$model"
}

pull_model() {
    local model_name="$1"
    log "Pulling model: $model_name..."
    local response
    # stream: false allows for cleaner JSON status check on completion
    response=$(curl -s -X POST "$OLLAMA_HOST/api/pull" -d "{\"name\": \"$model_name\", \"stream\": false}")
    
    # Strict success verification based on status field
    if ! echo "$response" | jq -e '.status == "success"' > /dev/null; then
        local err_msg
        err_msg=$(echo "$response" | jq -r '.error // "Unknown error during pull"')
        error "Failed to pull model $model_name. Ollama Error: $err_msg"
    fi

    # Verification with Retry Loop (Handles occasional indexing delays)
    local max_verify_retries=5
    local verify_count=0
    local verified=false
    while [ "$verify_count" -lt "$max_verify_retries" ]; do
        if curl -s "$OLLAMA_HOST/api/tags" | jq -e ".models[] | select(.name == \"$model_name\" or .name == \"$model_name:latest\")" > /dev/null; then
            verified=true
            break
        fi
        log "Verification pending for $model_name... ($((verify_count + 1))/$max_verify_retries)"
        sleep 1
        verify_count=$((verify_count + 1))
    done

    if [ "$verified" = false ]; then
        error "Model $model_name reported success but timed out during tag verification."
    fi

    log "Model $model_name pulled and verified successfully."
}

create_alias() {
    local alias_name="$1"
    local target_model="$2"
    local num_ctx="32768"

    if [ -z "$target_model" ]; then
        log "Skipping alias '$alias_name' creation as no target model was resolved."
        return 0
    fi

    log "Creating alias (Modelfile) '$target_model' -> '$alias_name' with num_ctx=$num_ctx..."
    # Using a physical temporary file for Modelfile to ensure Olama CLI correctly reads it
    local tmp_modelfile="/tmp/Modelfile.$alias_name"
    printf "FROM %s\nPARAMETER num_ctx %s\n" "$target_model" "$num_ctx" > "$tmp_modelfile"
    
    if ollama create "$alias_name" -f "$tmp_modelfile"; then
        log "Alias '$alias_name' (32k context) created successfully."
        rm "$tmp_modelfile"
    else
        rm -f "$tmp_modelfile"
        error "Failed to create model alias '$alias_name' via ollama create."
    fi
}

# --- Main Execution ---

main() {
    log "======================================"
    log " Starting Local LLM Backend Setup...  "
    log "======================================"

    check_dependencies
    wait_for_ollama

    # Load models to process
    local models=()
    if [ -f "$MODELS_FILE" ]; then
        mapfile -t models < <(jq -r '.[]' "$MODELS_FILE")
    else
        log "Warning: $MODELS_FILE not found. Utilizing default fallback."
        models=("auto")
    fi

    local default_model_target=""

    for model in "${models[@]}"; do
        local target_pull=""
        if [ "$model" = "auto" ]; then
            local auto_resolution=""
            if [ -f "$ALIAS_FILE" ]; then
                auto_resolution=$(jq -r '.auto_alias // empty' "$ALIAS_FILE" 2>/dev/null || true)
            fi

            if [ -z "$auto_resolution" ] || [ "$auto_resolution" = "null" ]; then
                auto_resolution=$(resolve_auto_model)
                log "Resolving 'auto' alias to: $auto_resolution"
                cat <<EOF > "$ALIAS_FILE"
{
  "auto_alias": "$auto_resolution",
  "resolved_at": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
}
EOF
            else
                log "Found existing valid state. Using cached alias: $auto_resolution"
            fi
            target_pull="$auto_resolution"
        else
            log "Static target: $model"
            target_pull="$model"
        fi

        pull_model "$target_pull"
        # Prioritize 'auto' resolution as the default-model target, 
        # otherwise use the first element from models.json.
        if [ "$model" = "auto" ] || [ -z "$default_model_target" ]; then
            default_model_target="$target_pull"
        fi
    done

    # Optional: Embedding model
    local embed_model="mxbai-embed-large"
    log "Checking for embedding model: $embed_model..."
    if ! curl -s "$OLLAMA_HOST/api/tags" | jq -e ".models[] | select(.name | contains(\"$embed_model\"))" > /dev/null; then
        pull_model "$embed_model"
    fi

    create_alias "default-model" "$default_model_target"

    log "======================================"
    log " Setup Complete!                      "
    log "======================================"
    log "Proxy Base URL: http://localhost:11435/v1"
    log "======================================"
}

main "$@"
