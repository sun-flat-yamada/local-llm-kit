# Rule: No Docker Desktop

## Description

This project strictly prohibits the use of "Docker Desktop" on Windows. All container operations must be performed using **Docker CE (Community Edition)** installed directly within a WSL2 (Windows Subsystem for Linux) distribution (e.g., Ubuntu).

## Reasoning

1. **Licensing**: Docker Desktop has licensing restrictions for professional use in certain organizations.
2. **Performance**: Running Docker CE directly in WSL2 often provides better performance and deeper integration with the Linux kernel features required for GPU passthrough.
3. **Consistency**: Enforcing a single environment setup (WSL2 + Docker CE) ensures that all developers and CI/CD pipelines use the same configuration.

## Enforcement for AI Agents

- **NEVER** recommend or assume the presence of "Docker Desktop".
- **ALWAYS** provide setup instructions based on `apt-get install docker-ce` within WSL2.
- **NEVER** suggest using the "WSL2 Integration" feature of Docker Desktop.
- If a user reports an issue that seems related to Docker Desktop, first verify their environment and guide them to migrate to Docker CE in WSL2 if necessary.

## Verification

- Run `docker info` and check the `Operating System` and `Server Version` fields.
- It should NOT mention "Docker Desktop" or "Windows".
- It SHOULD mention a Linux distribution (e.g., "Ubuntu 24.04.3 LTS").
