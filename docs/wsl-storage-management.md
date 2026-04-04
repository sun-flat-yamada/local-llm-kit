# WSL2 イメージを C ドライブ以外に移動する方法

WSL2 の仮想ハードディスク（`ext4.vhdx`）は、デフォルトではシステムドライブ（Cドライブ）に格納されており、大規模な LLM モデルなどを扱うとすぐに数GB〜数十GB単位で容量を圧迫します。

本ドキュメントでは、WSL2 イメージを別のドライブ（Dドライブなど）へ移動し、Cドライブの空き容量を確保する手順を解説します。

---

## 1. 現状の確認（格納場所の特定）

WSL2 のイメージは通常、以下の場所に格納されています。

### Microsoft Store からインストールした場合

> `%USERPROFILE%\AppData\Local\Packages\<ディストリビューション名>\LocalState\ext4.vhdx`

> [!TIP]
> `%USERPROFILE%` は `C:\Users\<ユーザー名>` といったディレクトリのショートカット表現です。

### Docker Desktop を使用している場合

> `%USERPROFILE%\AppData\Local\Docker\wsl\data\ext4.vhdx`

### 正確な場所を調べるコマンド（PowerShell）

以下のコマンドを PowerShell で実行すると、各ディストリビューションの正確なパスを確認できます。

```powershell
# レジストリから各ディストリビューションの BasePath を取得する
Get-ChildItem "HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss" | 
    ForEach-Object { 
        $name = $_.GetValue("DistributionName"); 
        $path = $_.GetValue("BasePath"); 
        Write-Host "$name : $path" 
    }
```

---

## 2. 移動手順（エクスポート＆インポート）

WSL2 には「直接ファイルを移動する機能」がないため、**「一度エクスポート（バックアップ）して、別の場所を指定してインポート（復元）する」**という手順を踏みます。

> [!WARNING]
> この作業では既存の環境の登録を一度解除するため、必ずバックアップ（手順2）が成功したことを確認してから先に進んでください。既存のWSL2で動作していたイメージが壊れるリスクがあります。

### ステップ 1：WSL の停止

安全に作業するために、WSL を完全に停止させます。

```powershell
wsl --shutdown
```

`wsl --list --verbose` で `STATE` が `Stopped` になっていることを確認してください。

### ステップ 2：エクスポート（バックアップ）

現在の環境を `.tar` ファイルとして書き出します。
例として `Ubuntu` を `d:\wsl\_backup\ubuntu.tar` に保存する場合：

```powershell
# 保存用フォルダを作成
mkdir d:\wsl\_backup

# エクスポート実行（サイズにより数分かかります）
wsl --export Ubuntu d:\wsl\_backup\ubuntu.tar
```

### ステップ 3：旧イメージの登録解除（Cドライブから削除）

Cドライブ側の実体ファイルを削除し、名前の登録を解除します。

```powershell
wsl --unregister Ubuntu
```

### ステップ 4：新しい場所へのインポート

エクスポートしたファイルを、新しいドライブの任意のフォルダに展開します。

例：`D:\WSL\images` へ展開する場合

```powershell
# インストール先フォルダを作成
mkdir d:\wsl\images

# インポート実行
# wsl --import [名前] [新しいインストール先] [バックアップファイルパス]
wsl --import Ubuntu d:\wsl\images d:\wsl\_backup\ubuntu.tar
```

これで、`d:\wsl\images` 配下に新しい `ext4.vhdx` が作成され、Dドライブで運用されるようになります。

---

## 3. 【重要】デフォルトユーザーの設定

`--import` で作成した環境は、デフォルトのログインユーザーが **`root`** にリセットされてしまいます。元のユーザーに戻すには、以下のコマンドを実行します。

```powershell
# Ubuntuの部分は各自の名前、usernameの部分は自分のユーザー名に置き換えてください
wsl Ubuntu config --default-user username
```

もし上記コマンドが効かない場合は、レジストリから変更可能です。

1. `regedit` を開く
2. `HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Lxss` を開く
3. 移動したディストリビューションの項目（GUID）を探す
4. `DefaultUid` を `1000`（10進数）に書き換える

---

## 4. 運用のベストプラクティス

### もし Docker Desktop を利用している場合

> [!IMPORTANT]
> Docker for Desktop の商用利用にはライセンス購入が必要です。
> 一般的な企業では確認が必要になることが多いですから、WSL2上のDockerの利用を推奨します。

Docker 経由で LLM を動かしている場合、一番容量を食うのは Docker のイメージです。これは Docker Desktop の設定画面から簡単に移動できます。

* **手順:** `Settings` > `Resources` > `Disk image location`
* ここを D ドライブ等に変更するだけで、重たい LLM イメージだけを別ドライブに逃がすことができます。

### シンボリックリンクの活用

OS 自体は高速な C ドライブ（NVMe SSD等）に置き、モデルデータなどの巨大なファイルだけを D ドライブに置きたい場合は、WSL 内でシンボリックリンクを貼るのが有効です。

```bash
# WSL2内での例：モデルディレクトリをDドライブ（Windowsマウント先）へリンク
ln -s /mnt/d/LLM_Models/ ~/models
```

---

## 注意事項

* **直接編集は厳禁:** エクスプローラーから `ext4.vhdx` を直接開いたり上書きしたりすると、Linux 環境が壊れる可能性が高いです。
* **ディスクの圧縮:** WSL2 內でファイルを消しても `ext4.vhdx` のサイズは自動で小さくなりません。巨大になりすぎた場合は `diskpart` コマンドによる圧縮が必要になる場合があります。
