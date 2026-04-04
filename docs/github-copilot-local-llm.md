# GitHub Copilot で Local LLM を使用する方法 - 2026年4月版

ローカルで動作する LLM (Ollama, LiteLLM 等) を GitHub Copilot から使用する方法を説明します。

> [!NOTE]
> 2026年4月現在、GitHub Copilot Chat では外部の LLM プロバイダーを統合する「Bring Your Own Key (BYOK)」機能がサポートされています。

---

## 1. 前提条件

| 項目                | 要求仕様                                                                            |
| :---                | :---                                                                                |
| VS Code             | バージョン 1.113 以上 (Stable / Insiders)                                           |
| GitHub Copilot Chat | バージョン 0.41.0 以上                                                              |
| GitHub プラン       | 有効な Copilot サブスクリプション (Individual, Business, Enterprise)                |
| ローカル LLM        | 本リポジトリの Ollama (Port 11434) または LiteLLM (Port 11435) が稼働していること   |

> [!NOTE]
> 2026-04-04 時点の情報です。
>
> - [GitHub 公式 Copilot 設定リファレンス](https://code.visualstudio.com/docs/copilot/reference/copilot-settings)

---

## 2. セットアップ方法

### A: 公式ネイティブ機能 `BYOK: Bring Your Own Key` を使用する (推奨)

2026年3月のアップデートにより、拡張機能なしでローカルで実行するLLMの Ollama に直接接続できるようになりました。

> [!NOTE]
> この手順は DevContainer 内ではなく、実行元の Windows 上のリポジトリを開いている VSCode で行います。

1. `Ctrl + Shift + P` でコマンドパレットを開き、`prefer...` とタイプして行くと表示されてくる `Preferences: Open User Settings (JSON)` を選択し、`settings.json` を開きます。
2. Local LLM の ollama 接続先の設定を追加します。

    ```json
    {
        :
      "github.copilot.chat.byok.ollamaEndpoint" : "http://localhost:11434"
        :
    }
    ```

    > [!NOTE]
    > このリポジトリの設定は Ollama デフォルト ポートの 11434 を使っています。
    > もし変更されている場合は、自分の環境に合わせて設定してください。
    >
    > この設定の出典はソースコード内の以下です。
    >
    > VSCode の GitHub Copilot Chat 実装の OllamaProviderについてのコメント
    > <https://github.com/microsoft/vscode-copilot-chat/blob/338afcb2d1fd76aced7facaf9c1858eda3387e0e/src/extension/byok/vscode-node/ollamaProvider.ts#L129>
    >
    > ```ts
    >           :
    > 124 |  } catch (e) {
    > 125 |    // Check if this is our version check error and preserve it
    > 126 |    if (e instanceof Error && e.message.includes('Ollama server version')) {
    > 127 |      throw e;
    > 128 |    }
    > 129 |    throw new Error('Failed to fetch models from Ollama. Please ensure Ollama is running. If ollama is on another host, please configure the `"github.copilot.chat.byok.ollamaEndpoint"` setting.');
    > 130 |  }
    >           :
    > ```

3. VSCode を再起動します。
4. VSCode の GitHub Copilot Chat View 下部のモデル選択ドロップダウンから `Manage Models...` を選択し、 `Language Models` ビューを開きます。

    > [!NOTE]
    > GitHub Copilot 関係はUI変更も頻繁に行われていますから、あなたがこれを見た時には違うUIになっている可能性があります。
    > また、Copilot Chat ウインドウの表示幅が狭い場合は `Manage Modelse...` というメニューは表示されず、代わりに歯車マークのアイコンになって表示される場合もあります。
    > 2026年現在の UI では、モデルの管理画面が「Language Models」という独立したビューになっています。

5. `Language Models` ビューの右上にある ``Add Models...` ボタンをクリックし、リストから `Ollama` プロバイダーを選択します。
6. `手順 2` で設定したエンドポイントを介して、ローカルのモデルリストが自動的に読み込まれます。`Language Models` ビューの `Ollama` のカテゴリに Local LLM で実行しているモデルが表示されることを確認します。

    > [!NOTE]
    > Local LLM の Ollama が起動済みであることを確認してください。
    > このリポジトリに確認用のスクリプトを用意してあります。
    >
    > - `.\scripts\windows\check-local-llm.ps1`
    > - `.\scripts\windows\verify-copilot-local-llm.ps1`
    >
    > また、読み込みと認識にもしばらく時間がかかるようなので、少し待ってみてください。

7. `Language Models` ビューの `Ollama` のカテゴリに表示されたモデルの「目 (Unhide)」アイコンをクリックして有効化することで、GitHub Copilot Chat ウィンドウで選択できるようになります。

---

### 方法 B: ブリッジ拡張機能を使用する (LiteLLM 経由)

モデルのマッピングや詳細なルーティング（LiteLLM Port 11435）を利用したい場合に有効な方法です。

1. VS Code Marketplace から、2026年現在も活発にメンテナンスされている以下の拡張機能をインストールします。
   - 名称: [OAI Compatible Provider for Copilot](https://marketplace.visualstudio.com/items?itemName=johnny-zhao.oai-compatible-copilot)
   - ID: `johnny-zhao.oai-compatible-copilot`
2. 前述の `方法A` と同じように `Manage Models...` を開いて、インストールした拡張機能により追加される `OpenAI Compatible` を選択します。
3. エンドポイント情報を登録します。
   - Base URL: `http://localhost:11435/v1` (本リポジトリの場合の LiteLLM Proxy)
   - API Key: `sk-local-dummy-key` (本リポジトリの場合の LiteLLM API Key)
4. 利用したいモデルの「目 (Unhide)」アイコンをクリックして有効化します。

---

## 4. 動作確認と設定

### 手順通りの確認

1. モデル Picker で追加したローカルモデルを選択。
2. チャットで問いかけを行い、LiteLLM / Ollama のログにリクエストが到達しているか確認。

### 自動検証スクリプト

本リポジトリの検証スクリプトを実行して、接続と設定をチェックしてください。

```powershell
.\scripts\windows\verify-copilot-local-llm.ps1
```

> [!IMPORTANT]
> **プライバシー設定**
> ローカルモデルを使用している場合でも、Copilot 拡張機能自体の通信は発生します。[GitHub 設定](https://github.com/settings/copilot)で「Allow GitHub to use my data for AI model training」が **オフ** であることを必ず確認してください。
