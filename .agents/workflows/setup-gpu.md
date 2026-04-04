---
description: How to setup GPU support (NVIDIA Container Toolkit) in WSL2 Docker CE
---

# Workflow: Setup GPU Support for Docker CE (WSL2)

Follow these steps to enable NVIDIA GPU access within Docker containers running on WSL2.

> [!IMPORTANT]
> **Strict Environment Policy**: Do NOT use Docker Desktop. If Docker Desktop is installed, disable its WSL2 integration or uninstall it to avoid conflicts with Docker CE.

## Step 1: Install NVIDIA Container Toolkit

Run the following commands in your WSL2 (e.g., Ubuntu) terminal.

1.  **Setup GPG keys and repository**:

```bash
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
```

2.  **Install the package**:

```bash
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
```

## Step 2: Configure Docker Runtime

Inform Docker about the new `nvidia` runtime.

1.  **Apply configuration**:

```bash
sudo nvidia-ctk runtime configure --runtime=docker
```

2.  **Restart Docker service**:

```bash
sudo systemctl restart docker
```

## Step 3: Verify GPU Access

Run a test container to confirm the GPU is reachable.

```bash
docker run --rm --gpus all ubuntu nvidia-smi
```

Expected output: `nvidia-smi` log showing your GPU (e.g., GTX 1080 Ti).

---

## Troubleshooting

- **`could not select device driver "nvidia"`**:
  - Ensure the toolkit was installed AND the `nvidia-ctk runtime configure` command was executed.
  - Restart the Docker service: `sudo systemctl restart docker`.
- **`Permission denied`**:
  - Run with `sudo` or add your user to the `docker` group: `sudo usermod -aG docker $USER` (requires logout/login).
Syncing with rule: [.agents/rules/no-docker-desktop.md](.agents/rules/no-docker-desktop.md)
