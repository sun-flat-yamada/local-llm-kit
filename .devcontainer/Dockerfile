# ------------------------------------------------------------------------------
# Development Environment Image
# Purpose: Build the actual development environment including the Ollama CLI.
# ------------------------------------------------------------------------------
FROM mcr.microsoft.com/devcontainers/base:ubuntu

# Copy Ollama CLI from the official image (simplifies architecture support)
COPY --from=ollama/ollama:latest /usr/bin/ollama /usr/bin/ollama

# Grant GPU access to the vscode user
RUN groupadd -f video && \
    groupadd -f render && \
    usermod -aG video,render vscode

# Note: Python libraries are now installed via postCreateCommand in devcontainer.json 
# to ensure they are placed in the Feature-provided Python environment.

