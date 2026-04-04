---
agents:
- name: LocalLLMSetupAgent
  description: Handles setup and management of local LLMs using Ollama, including model downloads, VRAM-based auto-selection, and execution of setup scripts like setup-model.sh
  skills:
  - run_in_terminal
  - read_file
  - replace_string_in_file
  - semantic_search
  - get_python_environment_details
  - install_python_packages

- name: LiteLLMConfigAgent
  description: Manages LiteLLM configuration files, including config.yaml editing, model list updates, and routing settings for Ollama and NVIDIA NIM
  skills:
  - read_file
  - replace_string_in_file
  - semantic_search
  - run_in_terminal

- name: JupyterRAGAgent
  description: Executes and edits Jupyter notebooks for RAG examples, handles LangChain integrations, and manages notebook-based LLM testing
  skills:
  - run_notebook_cell
  - edit_notebook_file
  - copilot_getNotebookSummary
  - read_file
  - semantic_search

- name: NVIDIAIntegrationAgent
  description: Configures NVIDIA NIM integrations, manages hybrid routing, handles API keys, and optimizes for NVIDIA GPU environments
  skills:
  - read_file
  - replace_string_in_file
  - run_in_terminal
  - semantic_search
  - get_errors

- name: DevContainerManagementAgent
  description: Manages DevContainer setup, GPU configuration, Docker operations, and Windows WSL2 integration for the local LLM environment
  skills:
  - run_in_terminal
  - create_and_run_task
  - read_file
  - semantic_search
---

# Custom Agents for Local LLM Kit

This AGENTS.md file defines specialized AI agents tailored for the Local LLM Kit repository, which provides a DevContainer-based environment for running OpenAI-compatible local LLMs using LiteLLM, Ollama, and NVIDIA NIM.

## Agent Overview

### LocalLLMSetupAgent
- **Purpose**: Automates the setup of local LLM backends
- **Key Tasks**:
  - Execute `scripts/setup-model.sh` for model installation
  - Monitor Ollama service availability
  - Handle VRAM-based model auto-selection
  - Manage model downloads and caching

### LiteLLMConfigAgent
- **Purpose**: Manages LiteLLM proxy configuration
- **Key Tasks**:
  - Edit `litellm/config.yaml` for model routing
  - Update model lists and aliases
  - Configure hybrid routing between Ollama and NVIDIA NIM
  - Handle API key management

### JupyterRAGAgent
- **Purpose**: Handles Jupyter notebook operations for RAG examples
- **Key Tasks**:
  - Execute cells in `examples/hello-nvidia-rag.ipynb`
  - Edit notebook content for customization
  - Manage LangChain integrations
  - Test local and cloud NIM responses

### NVIDIAIntegrationAgent
- **Purpose**: Optimizes NVIDIA-specific integrations
- **Key Tasks**:
  - Configure NVIDIA API keys and environment variables
  - Set up hybrid routing for `nvidia/*` prefixed models
  - Handle GPU optimization and container toolkit setup
  - Troubleshoot NVIDIA NIM connectivity

### DevContainerManagementAgent
- **Purpose**: Manages the development container environment
- **Key Tasks**:
  - Handle DevContainer rebuilds and configurations
  - Execute GPU setup scripts
  - Manage Docker operations within WSL2
  - Configure Windows startup automation

## Usage

These agents are designed to work with VS Code's GitHub Copilot Chat extension. Invoke them by mentioning their names in queries related to the Local LLM Kit operations.

Example queries:
- "LocalLLMSetupAgent: Set up Ollama with Qwen3.5 model"
- "LiteLLMConfigAgent: Add a new model to the config"
- "JupyterRAGAgent: Run the NVIDIA RAG example"
- "NVIDIAIntegrationAgent: Configure hybrid routing"
- "DevContainerManagementAgent: Check GPU setup"</content>
<parameter name="filePath">/workspace/AGENTS.md
