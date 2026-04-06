# Local LLM Kit: Local LLM Environment Built with DevContainers

[English](./README.md) | [日本語](./README.ja.md)

[![Buy Me A Coffee](https://img.shields.io/badge/Buy%20Me%20A%20Coffee-FFDD00?style=flat&logo=buy-me-a-coffee&logoColor=black)](https://buymeacoffee.com/sun.flat.yamada)

**With this project, you can start using Local LLMs with just one click: simply open the project in VS Code on Windows and select `Reopen in Container`.**

```mermaid
flowchart TD
    subgraph Layers ["Project Stack"]
        direction TB
        L5("<b>Layer 5: Application Layer</b><br/>VS Code (GitHub Copilot), Jupyter Lab, NeMo Guardrails")
        L4("<b>Layer 4: API Proxy Layer (LiteLLM)</b><br/>OpenAI-compatible Proxy / Model Routing (:11435)")
        L3("<b>Layer 3: Inference Engine / Interface Layer (Ollama)</b><br/>Local Inference (:11434) / Cloud API Integration")
        L2("<b>Layer 2: Container Runtime Layer (Docker CE)</b><br/>NVIDIA Container Toolkit (GPU Passthrough)")
        L1("<b>Layer 1: Infrastructure Layer (WSL2 / Windows 11)</b><br/>Ubuntu 24.04 / NVIDIA GPU Driver / Hardware")
    end

    %% Flows from App Layer
    L5 -. "Wrap as OpenAI-compatible\n(Port: 11435)" .-> L4
    L4 --> L3
    L5 -. "Direct Ollama Access\n(Port: 11434)" .-> L3
    
    L3 --- L2
    L2 --- L1

    style L4 fill:#fff3e0,stroke:#ef6c00,stroke-width:4px
    style L3 fill:#fff3e0,stroke:#ef6c00,stroke-width:4px
    style Layers fill:transparent,stroke-dasharray: 5 5
```

This project aims to provide a portable, ready-to-use environment as a model provider for **GitHub Copilot** or a backend for **NVIDIA NeMo Guardrails (NemoClaw)**.

> [!NOTE]
> Utilizing Local LLMs (offloading) in GitHub Copilot will likely become even easier with the arrival of the Microsoft AI Toolkit (`ms-windows-ai-studio.windows-ai-studio`).
> The advantage of this environment is that it enables a one-click setup for Ollama, allowing you to freely build and manage Local LLMs.

## Prerequisites

| Item                      | Requirement                                                                 |
| :---                      | :---                                                                        |
| OS                        | Windows 11 + WSL2 (Ubuntu 24.04 recommended)                                |
| Docker                    | **Docker CE** (installed automatically within WSL2)                         |
| GPU                       | NVIDIA GPU & Latest Windows Driver                                          |
| NVIDIA Container Toolkit  | [NVIDIA Container Toolkit](.agents/workflows/setup-gpu.md) (within WSL2)    |

Verified on the following environment:

| Item                      | Specification                                                           |
| :---                      | :---                                                                    |
| OS                        | Windows 11 + WSL2 (Ubuntu 24.04)                                        |
| CPU                       | Intel(R) Core(TM) i7-8700K CPU @ 3.70GHz                                |
| RAM                       | 32GB                                                                    |
| GPU                       | NVIDIA GeForce 1080ti (VRAM 11GB)                                       |

VRAM consumption when loading `qwen3.5:latest` was `9.2GiB`, with the following breakdown:

- Model Weights (LLM model weight data): `approx. 5.6 GiB`
- KV Cache (Memory region for 32k Context): `approx. 2.2 GiB`
- Compute Graph (Temporary region for computation): `approx. 0.8 GiB`

```bash
  :
time=2026-04-04T07:23:48.874Z level=INFO source=server.go:1390 msg="llama runner started in 18.16 seconds"
time=2026-04-04T07:23:48.874Z level=DEBUG source=sched.go:573 msg="finished setting up" runner.name=registry.ollama.ai/library/qwen3.5:latest runner.inference="[{ID:GPU-********-****-****-****-************ Library:CUDA}]" runner.size="9.2 GiB" runner.vram="9.2 GiB" runner.parallel=1 runner.pid=67 runner.model=/root/.ollama/models/blobs/sha256-**************************************************************** runner.num_ctx=32768
  :
```

> [!NOTE]
> Please adjust the LLM models and context size according to your environment.
>
> - Define the models you want to use in `llm-config/models.json`.
> - For instructions on how to use with GitHub Copilot, refer to [docs/github-copilot-local-llm.md](docs/github-copilot-local-llm.md).
> - Specify the context size using `num_ctx` in `llm-config/auto-model-alias.json`. The default is `32768 (32k)`.
>   - Global default settings are configured via `OLLAMA_CONTEXT_LENGTH` in `.devcontainer\docker-compose.yml`.
>   - For environment-specific auto-configurations, adjust the context size used in the `create_alias` function within `scripts\setup-model.sh`.
>   - If using via LiteLLM, also configure the context size in `litellm\config.yaml`.

## ✨ Key Features

| Feature                          | Content                                                                                                                         |
| :---                             | :---                                                                                                                            |
| 🚀 Instant Setup                 | Deploy a full-stack local LLM environment in minutes using VS Code DevContainers.                                               |
| 🛡️ NeMo Guardrails Ready         | Pre-configured integration settings for NVIDIA NeMo Guardrails, essential for secure AI agent development.                      |
| 🔄 Hybrid Routing                | Transparently routes requests: lightweight tasks to local **Ollama** and heavy tasks to **NVIDIA NIM** (Cloud API).             |
| 🧪 Jupyter Sandbox               | Includes JupyterLab and LangChain SDK, allowing you to run provided RAG samples immediately.                                    |
| 💻 Windows Optimization          | Optimized for performance on WSL2, including procedures for NVIDIA GPU integration.                                             |

## Architectural Overview & Port Configuration

The system receives requests from clients via **LiteLLM Proxy**, processes custom headers like telemetry appropriately (e.g., stripping), and dynamically routes lightweight tasks to the backend **Ollama** and resource-intensive tasks to **NVIDIA NIM** on the NGC cloud.

By using LiteLLM as a proxy, you can flexibly bridge differences and maintain compatibility even when backend models or tools deviate from the OpenAI standard. Additionally, you can access **Ollama (:11434)** directly for low-latency use or CLI operations without going through the proxy.

```mermaid
flowchart TD
    subgraph Clients ["Clients / Tools"]
        NemoClaw["NVIDIA NemoClaw<br/>NeMo Guardrails"]
        Copilot["GitHub Copilot"]
        Jupyter["Jupyter Lab<br/>examples/*.ipynb"]
    end

    subgraph DevContainer ["Local LLM Kit (DevContainer via Docker)"]
        LiteLLM["LiteLLM Proxy<br/>Port: 11435"]
        Ollama["Ollama Engine<br/>Port: 11434"]
    end
    
    subgraph Cloud ["Cloud API"]
        NIM["NVIDIA API Catalog<br/>NIM Cloud"]
    end

    %% Routing Flow
    NemoClaw -->|"Unified API"| LiteLLM
    Copilot -->|"Proxy Overrides"| LiteLLM
    Jupyter -->|"OpenAI SDK"| LiteLLM
    
    LiteLLM -->|"nvidia/* Prefix"| NIM
    LiteLLM -->|"Local Inference"| Ollama

    %% Direct Access Flow
    Jupyter -.->|"Direct Use"| Ollama
    Copilot -.->|"Direct Use"| Ollama
    
    classDef proxy fill:#f9f,stroke:#333,stroke-width:2px;
    classDef engine fill:#fff3e0,stroke:#ef6c00,stroke-width:2px;
    class LiteLLM proxy;
    class Ollama engine;
```

## NVIDIA Gen AI Integration Usage

| Feature | Details |
| :--- | :--- |
| NIM Hybrid Routing | By setting the `NVIDIA_API_KEY` environment variable before starting the container, routing via the `nvidia/*` prefix is enabled in LiteLLM. This allows state-of-the-art models like "Llama-3.1-70B"—which are too heavy for local hardware—to be processed transparently via the NIM Cloud API through the same port (`11435`). |
| Jupyter & LangChain Samples | JupyterLab and the LangChain SDK are pre-configured so you can immediately test RAG and integrations using `examples/hello-nvidia-rag.ipynb` after starting the DevContainer. |
| NeMo Guardrails Integration (Safer Agentic AI) | Port `11435` is assigned to LiteLLM Proxy, incremented by one from the standard Ollama port (`11434`). This makes it easy to specify as a provider in your NeMo Guardrails `config.yml`, facilitating integration with safety filtering and auditing systems. |

## Usage (Setup)

> [!IMPORTANT]
> **Docker Desktop Usage Restriction**: This project **discourages** the use of Docker Desktop for Windows for better performance, compatibility, and licensing considerations within corporate environments. Please use **Docker CE (Community Edition)** installed directly within WSL2.

1. **GPU Setup**:
   - Refer to [.agents/workflows/setup-gpu.md](.agents/workflows/setup-gpu.md) for details.
2. **Launch**:
   - Run **"Dev Containers: Rebuild and Reopen in Container"** from the Command Palette (`Shift + Ctrl + P`).

> [!IMPORTANT]
>
> - Perform GPU setup within WSL2, not from Windows. Even when using the VS Code Terminal, ensure it is running within the WSL2 Linux environment. If you see a Windows path like `C:\...`, it is incorrect. GPU integration and file access may not function correctly if performed on the Windows side.
> - When using NIM, define `NVIDIA_API_KEY=nvapi-...` in your `.env` file.

## 💡 Automatic Background Execution on Windows Startup

To automatically start the Local LLM environment simultaneously with Windows startup:

1. Press `Win + R`, type `shell:startup`, and hit Enter.
2. Create a shortcut to `scripts/windows/startup-local-llm.ps1` in the opened folder.
3. Right-click the shortcut, select "Properties," and modify the "Target" field as follows:

   ```text
   powershell.exe -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Path\To\Your\Script..."
   ```

## Connection Setting Examples

| Setting Item      | Value                       |
| :---              | :---                        |
| **Base URL**      | `http://localhost:11435/v1` |
| **Dummy API Key** | `sk-local-dummy-key`        |

```bash
# Example environment variables for NemoClaw / NeMo Guardrails
export OPENAI_API_BASE="http://localhost:11435/v1"
export OPENAI_API_KEY="sk-local-dummy-key"
export NEMOCLAW_MODEL="gpt-4o" # LiteLLM will resolve this to the local Qwen3.5 environment
```

## Direct Ollama Usage

1. Open a terminal within the DevContainer (`Ctrl+` ` or VS Code > Terminal > New Terminal).
2. Check the downloaded LLM models:

   ```bash
   ollama list
   ```

3. To run an LLM directly and chat via CLI:

   ```bash
   ollama run qwen3.5:0.8b
   ```

4. You're ready to input when you see `>>>`.

   ```text
   >>> Hello, what can you do today?
   ```

5. Type `Ctrl+D`, `/exit`, or `/bye` to exit.

## Using with GitHub Copilot

Refer to [docs/github-copilot-local-llm.md](docs/github-copilot-local-llm.md).

## 🔍 Detailed Logging (Debug Mode)

### Enabling/Disabling Debug Mode

> [!IMPORTANT]
> Since introducing Local LLM environments can involve various troubleshooting factors, this project enables DEBUG mode by default, which logs detailed information such as prompt content.
> Please disable it once your setup is verified.
> Locations to check: (Delete the respective definitions to disable)

- `.devcontainer/docker-compose.yml`
  - `- OLLAMA_DEBUG=1` in the `environment` section of the `ollama` service.
  - `--debug` in the `command` section of the `litellm_proxy` service.

Rebuild the DevContainer to apply changes.

### Monitoring Logs

| Log Type                                          | Command / Content                                                               |
| :---                                              | :---                                                                            |
| Ollama detailed logs (backend prompt details)     | `wsl docker compose -f .devcontainer/docker-compose.yml logs -f ollama`         |
| LiteLLM detailed logs (flow of OpenAI requests)   | `wsl docker compose -f .devcontainer/docker-compose.yml logs -f litellm_proxy`  |
| Total logs output                                 | `wsl docker logs -f local-llm-kit_devcontainer-ollama-1`                        |

## 📂 Configuration Files

Refer to the following files for detailed environment and routing settings:

| File / Directory                      | Content                                                                 |
| :---                                  | :---                                                                    |
| `scripts/windows/check-local-llm.ps1` | Diagnostic script to verify connection status from the Windows host.    |
| `litellm/config.yaml`                 | The central configuration for LiteLLM model routing and proxy settings. |
| `.devcontainer/`                      | Defines container environment construction steps and dependencies.      |

## 🩺 Connectivity Check (Health Check)

A diagnostic script is provided to verify that the backend is working correctly from the Windows side.

```powershell
.\scripts\windows\check-local-llm.ps1
```

This script verifies connections to Ollama (11434) and LiteLLM Proxy (11435) and displays the list of loaded models.

## ⚡ Performance Tuning and Optimization

A guide to maximizing the performance (response speed and context retention) of your local LLM.

### 1. Adjusting Context Length (`num_ctx`)

The default is limited to 4,096 tokens, but expansion is necessary when handling large source code or long conversations.

| Item                          | Description                                                                   |
| :---                          | :---                                                                          |
| Recommended Value (11GB VRAM) | `32768` (32k)                                                                 |
| Persistent Setting (Priority) | `Modelfile` within `scripts/setup-model.sh` (pre-configured with 32k)         |
| Dynamic Setting               | `options: { num_ctx: 32768 }` in `litellm/config.yaml`                        |
| Note                          | Increasing context length increases VRAM consumption.                         |
|                               | For `Qwen 3.5 7B`, a 32k setting occupies approximately 9-10GB of VRAM.       |

### 2. Processing Speed Optimization (VRAM Management)

Loading multiple models simultaneously or allowing parallel requests may exhaust VRAM, leading to extreme slowness or crashes due to OOM.

| Setting Value                 | Purpose                                                                        |
| :---                          | :---                                                                           |
| `OLLAMA_NUM_PARALLEL=1`       | Limits concurrent requests to one, focusing all resources on a single request. |
| `OLLAMA_MAX_LOADED_MODELS=1`  | Always keeps only one model in VRAM to prevent unnecessary model swapping.     |
| `OLLAMA_CONTEXT_LENGTH=32768` | Forces an increased default context length for the entire container.           |
| `OLLAMA_FLASH_ATTENTION=1`    | Enables Flash Attention to speed up inference with long contexts.              |
| `OLLAMA_KV_CACHE_TYPE=q8_0`   | Uses 8-bit KV-cache quantization to significantly reduce VRAM while keeping precision. |

### 3. Identifying Issues via Logs

If the response is slow or ignoring context, check the container logs:

```bash
wsl docker logs -f local-llm-kit_devcontainer-ollama-1
```

| Log Message | Content / Solution |
| :--- | :--- |
| `truncating input prompt` | The prompt exceeds the context length and is being truncated. Increase `num_ctx`. |
| `kv cache removal unsupported` | Indicates the model or Ollama version does not support context sliding. Setting `num_ctx` large enough minimizes reprocessing frequency. |
| `failed to parse CPU allowed micro secs` | A known Docker environment warning (parsing error); **it does not affect operation and can be safely ignored.** |

## 🔧 Troubleshooting and Known Issues

| Issue | Solution / Verification |
| :--- | :--- |
| GPU not recognized | Verify if NVIDIA Container Toolkit is correctly installed within WSL2 and if latest drivers are installed on the host OS (Windows). |
| Port conflict | This kit uses port `11435`. If already in use, change the mapping in `.devcontainer/docker-compose.yml`. |
| Extremely low performance | Ensure the project is opened via the `\\wsl$\` path in VS Code. Opening via `/mnt/c/` (Windows path) results in extremely slow file system access. |

## 📖 Related Documents

| Document                                                    | Content                                                                             |
| :---                                                        | :---                                                                                |
| [WSL2 Storage Management](./docs/wsl-storage-management.md) | Procedures for moving WSL2 images (.vhdx) to non-C drives to free up system space.  |

## 🤝 Contribution & Support

Contributions are welcome! If you find this extension useful, please consider supporting its development.

[![Buy Me A Coffee](https://img.shields.io/badge/Buy%20Me%20A%20Coffee-FFDD00?style=flat&logo=buy-me-a-coffee&logoColor=black)](https://buymeacoffee.com/sun.flat.yamada)

## 📜 License

MIT
