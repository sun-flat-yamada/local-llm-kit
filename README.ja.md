# Local LLM Kit: DevContainer で構築するローカル LLM 環境

[English](./README.md) | [日本語](./README.ja.md)

[![Buy Me A Coffee](https://img.shields.io/badge/Buy%20Me%20A%20Coffee-FFDD00?style=flat&logo=buy-me-a-coffee&logoColor=black)](https://buymeacoffee.com/sun.flat.yamada)

**このプロジェクトを使うと、Windows上のVSCodeでこのプロジェクトを開き `Reopen in Container` を実行するというワンクリックだけで、Local LLMが使えるようになります。**

```mermaid
flowchart TD
    subgraph Layers ["本プロジェクトの構成スタック"]
        direction TB
        L5("<b>Layer 5: アプリケーション層</b><br/>VS Code (GitHub Copilot), Jupyter Lab, NeMo Guardrails")
        L4("<b>Layer 4: API プロキシ層 (LiteLLM)</b><br/>OpenAI 互換プロキシ / モデルルーティング (:11435)")
        L3("<b>Layer 3: 推論エンジン層 / インターフェース層 (Ollama)</b><br/>ローカル推論実行 (:11434) / クラウド API 連携")
        L2("<b>Layer 2: コンテナ・ランタイム層 (Docker CE)</b><br/>NVIDIA Container Toolkit (GPU 透過アクセス)")
        L1("<b>Layer 1: インフラ層 (WSL2 / Windows 11)</b><br/>Ubuntu 24.04 / NVIDIA GPU Driver / Hardware")
    end

    %% Flows from App Layer
    L5 -. "OpenAI互換にWrapしたい場合\n(Port: 11435)" .-> L4
    L4 --> L3
    L5 -. "Ollamaに直接アクセスする場合\n(Port: 11434)" .-> L3
    
    L3 --- L2
    L2 --- L1

    style L4 fill:#fff3e0,stroke:#ef6c00,stroke-width:4px
    style L3 fill:#fff3e0,stroke:#ef6c00,stroke-width:4px
    style Layers fill:transparent,stroke-dasharray: 5 5
```

**GitHub Copilot** のモデルプロバイダーや **NVIDIA NeMo Guardrails (NemoClaw)** のバックエンドとして、ポータブルかつ即時利用可能な環境を構築することを目的としています。

> [!NOTE]
> GitHub Copilot での Local LLM の利用 (オフロード) は、Microsoft AI Toolkit (`
ms-windows-ai-studio.windows-ai-studio`) の登場により、近いうちに簡単に実行できる環境が整ってくるでしょう。
> この環境は、 Local LLM を自由に構築できる Ollama をワンクリックで使える状態にできることがアドバンテージです。

## 前提条件

| 項目                      | 条件                                                                    |
| :---                      | :---                                                                    |
| OS                        | Windows 11 + WSL2 (Ubuntu 24.04 推奨)                                   |
| Docker                    | **Docker CE** (WSL2 内部に自動インストールされます)                     |
| GPU                       | NVIDIA GPU & Windows 側最新ドライバ                                     |
| NVIDIA Container Toolkit  | [NVIDIA Container Toolkit](.agents/workflows/setup-gpu.md) (WSL2 内)    |

動作確認は以下で行っています。

| 項目                      | 条件                                                                    |
| :---                      | :---                                                                    |
| OS                        | Windows 11 + WSL2 (Ubuntu 24.04)                                        |
| CPU                       | Intel(R) Core(TM) i7-8700K CPU @ 3.70GHz                                |
| RAM                       | 32GB                                                                    |
| GPU                       | NVIDIA GeForce 1080ti (VRAM 11GB)                                       |

`qwen3.5:latest` をロードした際のVRAMメモリ消費は `9.2GiB` でした。大まかには以下のような内訳です。

- Model Weight (LLMモデルの重みデータ本体分) : `約 5.6 GiB`
- KV Cache (Context 32k分のメモリ領域分) : `約 2.2 GiB`
- Compute Graph (計算用の一時領域分) : `約 0.8 GiB`

```bash
  :
time=2026-04-04T07:23:48.874Z level=INFO source=server.go:1390 msg="llama runner started in 18.16 seconds"
time=2026-04-04T07:23:48.874Z level=DEBUG source=sched.go:573 msg="finished setting up" runner.name=registry.ollama.ai/library/qwen3.5:latest runner.inference="[{ID:GPU-********-****-****-****-************ Library:CUDA}]" runner.size="9.2 GiB" runner.vram="9.2 GiB" runner.parallel=1 runner.pid=67 runner.model=/root/.ollama/models/blobs/sha256-**************************************************************** runner.num_ctx=32768
  :
```

> [!NOTE]
> 利用環境に合わせて使用する LLM モデルや Context サイズを調整してください。
>
> - LLMモデルは `llm-config/models.json` に利用するものを定義します。
> - GitHub Copilot から使用する場合の設定方法は [docs/github-copilot-local-llm.md](docs/github-copilot-local-llm.md) を参照してください。
> - Context サイズは、`llm-config/auto-model-alias.json` の `num_ctx` で指定します。デフォルトは `32768 (32k)` です。
>   - 全体のデフォルト設定は `.devcontainer\docker-compose.yml` の `OLLAMA_CONTEXT_LENGTH` で設定します。
>   - 環境に合わせた自動設定の場合は `scripts\setup-model.sh` 内の `create_alias` 関数で使用している Context サイズを調整してください。
>   - Lite LLM 経由で使用する場合は `litellm\config.yaml` の Context サイズも設定してください。

## ✨ 主な機能

| 機能                            | 内容                                                                                                                           |
| :---                            | :---                                                                                                                           |
| 🚀 即時セットアップ             | VS Code DevContainer を利用して、フルスタックのローカル LLM 環境を数分で立ち上げ可能です。                                     |
| 🛡️ NeMo Guardrails 対応         | 安全な AI エージェント開発に不可欠な NVIDIA NeMo Guardrails ととの連携設定がプリセットされています。                           |
| 🔄 ハイブリッド・ルーティング   | 軽量なタスクはローカルの **Ollama** へ、重いタスクは **NVIDIA NIM** (Cloud API) へと、リクエストを透過的に振り分けます。       |
| 🧪 Jupyter サンドボックス       | JupyterLab、LangChain SDK が同梱されており、提供されている RAG のサンプルをすぐに実行できます。                                |
| 💻 Windows 最適化               | WSL2 でのパフォーマンスを最大限に引き出すための設定と、NVIDIA GPU 連携の手順が含まれています。                                 |

## アーキテクチャの概要とポート構成

本システムは、クライアントからのリクエストを **LiteLLM Proxy** で受け、テレメトリ等の独自ヘッダを適切に処理（ストリップ等）したのちに、軽量タスクはバックエンドの **Ollama** へ、計算資源を必要とするタスクは NGC クラウドの **NVIDIA NIM** へ動的にルーティングする構成です。

LiteLLM をプロキシとして介在させることで、バックエンドのモデルやツールの仕様が OpenAI 互換から逸脱している場合でも、柔軟に差異を吸収して互換性を維持できます。また、必要に応じて **Ollama (:11434)** へ直接アクセスし、プロキシを介さない低遅延な利用や CLI 操作を行うこともできます。

```mermaid
flowchart TD
    subgraph Clients ["クライアント / ツール"]
        NemoClaw["NVIDIA NemoClaw<br/>NeMo Guardrails"]
        Copilot["GitHub Copilot"]
        Jupyter["Jupyter Lab<br/>examples/*.ipynb"]
    end

    subgraph DevContainer ["本キット (DevConteiner via Docker)"]
        LiteLLM["LiteLLM Proxy<br/>Port: 11435"]
        Ollama["Ollama Engine<br/>Port: 11434"]
    end
    
    subgraph Cloud ["クラウド API"]
        NIM["NVIDIA API Catalog<br/>NIM Cloud"]
    end

    %% Routing Flow
    NemoClaw -->|"Unified API"| LiteLLM
    Copilot -->|"Proxy Overrides"| LiteLLM
    Jupyter -->|"OpenAI SDK"| LiteLLM
    
    LiteLLM -->|"nvidia/* Prefix"| NIM
    LiteLLM -->|"Local Inference"| Ollama

    %% Direct Access Flow
    Jupyter -.->|"直接利用"| Ollama
    Copilot -.->|"直接利用"| Ollama
    
    classDef proxy fill:#f9f,stroke:#333,stroke-width:2px;
    classDef engine fill:#fff3e0,stroke:#ef6c00,stroke-width:2px;
    class LiteLLM proxy;
    class Ollama engine;
```

## NVIDIA Gen AI 連携の使用方法

| 機能 | 詳細 |
| :--- | :--- |
| NIM Hybrid Routing | 環境変数 `NVIDIA_API_KEY` を設定してコンテナを起動すると、LiteLLM 上で `nvidia/*` プレフィックスによるルーティングが有効化されます。これにより、「Llama-3.1-70B」などのローカルで動かすには重すぎる最先端モデルを、同一のポート (`11435`) から透過的に NIM Cloud API で処理させることができます。 |
| Jupyter & LangChain サンプル同梱 | DevContainer 起動後、すぐに RAG や連携のテストができるように、JupyterLab と LangChain SDK が構成されており、`examples/hello-nvidia-rag.ipynb` をすぐに試用できます。 |
| NeMo Guardrails での活用 (Safer Agentic AI) | 本キットのポート `11435` は、標準的な Ollama のポート (`11434`) から 1 つインクリメントした番号を LiteLLM Proxy 用に割り当てています。これにより、NeMo Guardrails の `config.yml` においてプロバイダーとして直接指定でき、フィルタリングや監査システムとの連携が容易です。 |

## 利用方法（セットアップ）

> [!IMPORTANT]
> **Docker Desktop の使用制限**: 本プロジェクトでは、パフォーマンスと互換性、および企業内で利用する際のライセンス形態の観点から Docker Desktop for Windows の使用を**非推奨**としています。WSL2 内部に直接インストールした **Docker CE (Community Edition)** を使用してください。

1. GPU セットアップ:
   - 詳細は [.agents/workflows/setup-gpu.md](.agents/workflows/setup-gpu.md) を参照してください。
2. 起動:
   - `Shift + Ctrl + P` で開くコマンドパレットから **"Dev Containers: Rebuild and Reopen in Container"** を実行します。

> [!IMPORTANT]
>
> - GPUのセットアップを行う際は Windows からではなく、WSL2内で作業します。VSCode の Terminal から開いている場合でも、Terminal が実行されている場所が WSL2 内の Linux になっていることを確認してください。`C:\...` のようなWindows環境のパスが表示されている場合、誤っています。Windows側で実施すると、GPU 連携やファイルアクセスが正常に動作しない場合があります。
> - NIM を利用する場合は `.env` ファイルに `NVIDIA_API_KEY=nvapi-...` を定義してください。

## 💡 Windows 起動時の自動バックグラウンド実行

Windows 起動と同時に自動で Local LLM を起動しておくようにしたい場合の設定方法です。

1. `Win + R` キーを押してダイアログを開き `shell:startup` を実行します。
2. 開いたフォルダに `scripts/windows/startup-local-llm.ps1` のショートカットを作成します。
3. ショートカットを右クリックし、「プロパティ」の「リンク先」を以下のように修正します。

   ```text
   powershell.exe -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Path\To\Your\Script..."
   ```

## システム接続時の設定例

| 設定項目          | 値                          |
| :---              | :---                        |
| **Base URL**      | `http://localhost:11435/v1` |
| **Dummy API Key** | `sk-local-dummy-key`        |

```bash
# NemoClaw / NeMo Guardrails向け環境変数 例
export OPENAI_API_BASE="http://localhost:11435/v1"
export OPENAI_API_KEY="sk-local-dummy-key"
export NEMOCLAW_MODEL="gpt-4o" # LiteLLMによりローカルのQwen3.5環境へフォールバック解決されます
```

## Ollama の直接利用

1. DevContainer 内でターミナルを開く (`Ctrl+` ` または VS Code > ターミナル > 新しいターミナル)。
2. ダウンロードされているLLMモデルを確認します。

   ```bash
   ollama list
   ```

3. CLI で LLM を実行して直接チャットするには以下のように実行します。

   ```bash
   ollama run qwen3.5:0.8b
   ```

4. `>>>` が表示されれば、入力準備が出来ています。

   ```text
   >>> こんにちは、今日はどんなことができますか？
   ```

5. 終了時は `Ctrl+D` または `/exit` や `/bye` と入力します。

## GitHub Copilot での使用方法

[docs/github-copilot-local-llm.md](docs/github-copilot-local-llm.md) を参照。

## 🔍 詳細なログの確認 (デバッグモード)

### デバッグモードの設定/解除方法

> [!IMPORTANT]
> Local LLM環境の導入では様々なトラブル要因があるため、前述のように、本プロジェクトはデフォルトでプロンプトの内容などの詳細なログを行うDEBUGモードを有効にしています。
> 確認が完了したら無効にしてください。
> 該当箇所は以下です。いずれも該当の定義を消せば解除されます。

- `.devcontainer/docker-compose.yml`
  - `ollama` サービスの `environment` の `- OLLAMA_DEBUG=1`
  - `litellm_proxy` サービスの `command` の `--debug`

反映には DevContainer をリビルドしてください。

### ログの監視

| ログの種類                                        | コマンド / 内容                                                                 |
| :---                                              | :---                                                                            |
| Ollama の詳細ログ (プロンプト内容など)            | `wsl docker compose -f .devcontainer/docker-compose.yml logs -f ollama`         |
| LiteLLM の詳細ログ (OpenAI互換リクエストのフロー) | `wsl docker compose -f .devcontainer/docker-compose.yml logs -f litellm_proxy`  |
| 動作ログ全出力                                    | `wsl docker logs -f local-llm-kit_devcontainer-ollama-1`                        |

## 📂 設定ファイル

環境やルーティングの詳細設定は以下のファイルを参照してください。

| ファイル / ディレクトリ               | 内容                                                  |
| :---                                  | :---                                                  |
| `scripts/windows/check-local-llm.ps1` | Windows 側から接続状態を確認する診断スクリプト        |
| `litellm/config.yaml`                 | LiteLLM のモデルルーティングとプロキシ設定の中心です。|
| `.devcontainer/`                      | コンテナ環境の構築手順と依存関係が定義されています。  |

## 🩺 接続状態の確認（ヘルスチェック）

バックエンドが正常に動作しているか、Windows 側から確認するためのスクリプトを用意しています。

```powershell
.\scripts\windows\check-local-llm.ps1
```

このスクリプトは、Ollama (11434) および LiteLLM Proxy (11435) への接続を確認し、ロードされているモデルの一覧を表示します。

## ⚡ パフォーマンス・チューニングと最適化

ローカル LLM の実行性能（回答速度やコンテキスト保持能力）を最大限に引き出すためのガイドです。

### 1. コンテキスト長 (`num_ctx`) の調整

デフォルトでは 4,096 トークンに制限されていますが、大規模なソースコードや長い対話を扱う場合は拡張が必要です。

| 項目                      | 内容                                                              |
| :---                      | :---                                                              |
| 推奨値 (11GB VRAM 搭載機) | `32768` (32k)                                                     |
| 永続設定 (優先)           | `scripts/setup-model.sh` 内の `Modelfile` (32k 焼き込み済)        |
| 動的設定                  | `litellm/config.yaml` の `options: { num_ctx: 32768 }`            |
| 注意点                    | コンテキスト長を増やすと VRAM 消費量が増加します。                |
|                           | `Qwen 3.5 7B` の場合、32k 設定で約 9-10GB の VRAM を占有します。  |

### 2. 処理速度の最適化 (VRAM 管理)

複数のモデルを同時にロードしたり、並列リクエストを許可したりすると VRAM が不足し、動作が極端に遅くなる（または OOM でクラッシュする）場合があります。

| 設定値                        | 内容                                                                            |
| :---                          | :---                                                                            |
| `OLLAMA_NUM_PARALLEL=1`       | 同時実行リクエストを 1 つに制限し、単一のリクエストに全リソースを集中させます。 |
| `OLLAMA_MAX_LOADED_MODELS=1`  | 常に 1 つのモデルのみを VRAM に保持し、不要なモデルスワップを防止します。       |
| `OLLAMA_CONTEXT_LENGTH=32768` | コンテナ全体のデフォルトコンテキスト長を強制的に引き上げます。                  |
| `OLLAMA_FLASH_ATTENTION=1`    | Flash Attention を有効化し、長いコンテキストでの推論を高速化します。            |
| `OLLAMA_KV_CACHE_TYPE=q8_0`   | KV-Cache を 8-bit 量子化し、精度を維持しつつ VRAM 消費を大幅に抑制します。     |

### 3. ログによる問題の特定

動作が遅い、または回答が文脈を無視している場合は、コンテナのログを確認してください。

```bash
wsl docker logs -f local-llm-kit_devcontainer-ollama-1
```

| ログメッセージ | 内容 / 解決策 |
| :--- | :--- |
| `truncating input prompt` | プロンプトがコンテキスト長を超えて切り捨てられています。`num_ctx` を増やしてください。 |
| `kv cache removal unsupported` | モデルまたは Ollama のバージョンが文脈のスライドに未対応であることを示します。`num_ctx` を十分に大きく設定することで、再処理の頻度を抑えられます。 |
| `failed to parse CPU allowed micro secs` | Docker 環境特有の警告（パースエラー）ですが、**動作には影響ありません。無視して問題ありません。** |

## 🔧 トラブルシューティングと既知の問題

| 事象 | 解決策 / 確認事項 |
| :--- | :--- |
| GPU が認識されない | WSL2 内で NVIDIA Container Toolkit が正しくインストールされているか、ホスト OS (Windows) に最新のドライバが導入されているかを確認してください。 |
| ポートの競合 | 本キットはポート `11435` を使用します。既に使用されている場合は、`.devcontainer/docker-compose.yml` でポートマッピングを変更してください。 |
| パフォーマンスが著しく低い | VS Code でプロジェクトを開く際、`\\wsl$\` パス経由で開いていることを確認してください。`/mnt/c/` (Windows 側のパス) 経由で開くと、ファイルシステムへのアクセスが極端に遅くなります。 |

## 📖 関連ドキュメント

| ドキュメント                                            | 内容                                                                     |
| :---                                                    | :---                                                                     |
| [WSL2 ストレージ管理](./docs/wsl-storage-management.md) | WSL2 イメージ（.vhdx）を C ドライブ以外に移動し、容量を確保する手順。    |

## 🤝 Contribution & Support

Contributions are welcome! If you find this extension useful, please consider supporting its development.

[![Buy Me A Coffee](https://img.shields.io/badge/Buy%20Me%20A%20Coffee-FFDD00?style=flat&logo=buy-me-a-coffee&logoColor=black)](https://buymeacoffee.com/sun.flat.yamada)

## 📜 License

MIT
