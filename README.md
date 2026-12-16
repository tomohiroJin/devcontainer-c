# devcontainer-c

`devcontainer-c` は、Visual Studio Code (VS Code) 上で C++ の開発環境を構築するためのリポジトリです。  
このリポジトリには、Dev Container 機能を使用して、CMake、Google Test、Boost などのツールやライブラリが事前に設定されています。

## **特徴**

- **Debian trixie ベース**: OpenSSL 3.x を含むDebian 安定版のパッケージ群で構成。
- **C++20 対応ツールチェーン**: GCC 14 / Clang 19 をプリインストール。
- **CMake のサポート**: ビルドシステムとして CMake (3.20 以上) を使用し、柔軟なビルド構成を提供します。
- **Google Test の統合**: ユニットテストフレームワーク（Debian の libgtest-dev 1.16 系）を組み込み、テスト駆動開発をサポートします。
- **Boost ライブラリの利用**: Boost のヘッダーオンリー機能を libboost-dev で利用できます。Regex / Filesystem などバイナリが必要な機能は、対応する libboost-*-dev の追加が必要です。
- **clang-format / clang-tidy 同梱**: フォーマット・静的解析も標準で実行可能。
- **非 root ユーザー (`vscode`) で起動**: devcontainer のベストプラクティスに準拠。`sudo` は NOPASSWD で利用可能。
- **VS Code 拡張機能のプリインストール**: C/C++ 開発に役立つ拡張機能と Live Share が事前にインストールされています。
- **GitHub CLI と基本ツール**: `gh`、OpenSSH クライアント、curl、jq、less、nano、bash の補完を同梱。
- **macOS / Windows / Linux / Codespaces**: amd64 と arm64（Apple シリコン）のイメージを CI でビルド・テスト・監査しています。

---

## **セットアップ手順**

### **1. リポジトリのクローン**

```bash
git clone https://github.com/tomohiroJin/devcontainer-c.git
cd devcontainer-c
```

### **2. VS Code でリポジトリを開く**

VS Code を起動し、`devcontainer-c` ディレクトリを開きます。

### **3. Dev Container のビルドと起動**

VS Code のコマンドパレット（`Ctrl+Shift+P` または `Cmd+Shift+P`）を開き、「Dev Containers: Reopen in Container」を選択します。  
これにより、定義された開発環境が構築され、コンテナ内でプロジェクトが開かれます。
Dockerfile や devcontainer.json を変更したときは「Dev Containers: Rebuild Container」を実行します。

### **ホストの OS による違い**

- **macOS**: Apple シリコンでは arm64、Intel では amd64 のイメージがビルドされます。どちらも CI でビルドと GCC / Clang の全テスト、Trivy の監査を実行しています。
- **Windows**: Docker Desktop の WSL 2 バックエンドを使います。リポジトリは WSL 側（例: `~/src`）にクローンして `code .` で開くか、「Dev Containers: Clone Repository in Container Volume」を使うと、ファイル操作とビルドが速くなります。Windows 側（`C:\`）に置いたままでも動作しますが、遅くなります。
- **改行コード**: `.gitattributes` で全ファイルを LF に固定しています。`core.autocrlf` の設定に関係なく、Windows でも LF でチェックアウトされます（CI で確認）。
- **ホストでのビルド**: ホストの OS ごとにコンパイラや GoogleTest / Boost の版が異なるため、ビルドとテストはコンテナ内で行う前提です。ホストでのビルドは CI で確認していません。

---

## **Live Share で共同編集する**

コンテナには **Live Share**（`ms-vsliveshare.vsliveshare`）を導入済みです。誰かひとりがホストになり、ほかの人はゲストとして参加します。ホストは、手元の Dev Container（macOS / Windows / Linux）でも、GitHub Codespaces でも構いません。

ホストの手順:

1. 上の手順で Dev Container を開きます。Codespaces の場合は、GitHub のリポジトリページで **Code → Codespaces → Create codespace** を実行します（2コア / 4GB 以上）。
2. コマンドパレットから **Live Share: Start Collaboration Session** を実行し、GitHub か Microsoft のアカウントでサインインします。
3. 表示された招待リンクをゲストに共有します。
4. ゲストの参加時にはホストの承認が必要です（`liveshare.guestApprovalRequired`）。

ゲスト側に必要なのは Live Share 拡張を入れた VS Code（またはブラウザー）だけで、Docker やコンパイラは不要です。ゲストの OS も問いません。補完・定義ジャンプ・診断は、ホストのコンテナの C/C++ 拡張（CMake の `compile_commands.json`）から提供されます。

- `.vsls.json` により、`.env` 系のファイルはゲストに公開されません。`build` など `.gitignore` の対象はツリーに表示されません。
- ゲストにデバッグやタスクの操作を許可する設定は、既定で無効です。ターミナルは読み取り専用で共有されます。
- ビルド・テスト・コミット・push はホストが行います。Git と GitHub への認証はホストのコンテナのものが使われます（[Git と GitHub CLI](#git-と-github-cli)）。
- 保存時の整形（clang-format）は、ゲストの保存では動かない可能性があります（未確認）。コミット前にホストが整形を確認してください。

設定の理由と未検証項目は [docs/maintenance.md](docs/maintenance.md#codespaces-と-live-share-のホスト構成) を参照してください。

## **Git と GitHub CLI**

コンテナには Git、OpenSSH クライアント、**GitHub CLI（`gh`）**、curl、jq、less、nano、bash の補完が入っています。`gh` 以外は Debian から導入しています。`gh` は公式の 2.107.0 のソースから、組み込みのライブラリ golang.org/x/net だけを修正版（v0.64.0）に上げてビルドしています（公開バイナリの版に修正版のある脆弱性があるため。理由と、公式の apt リポジトリに戻す条件は [docs/maintenance.md](docs/maintenance.md#github-cli-をソースからビルドしている理由)）。

- **名前とメールアドレス**: VS Code がホストの `~/.gitconfig` をコンテナにコピーします。ホストで未設定の場合（Windows で設定が WSL と Windows の片側にしかない場合を含む）は、コンテナで `git config --global user.name` / `user.email` を設定してください。コンテナを作り直すと消えるので、ホスト側にも設定しておくと確実です。
- **HTTPS の認証**: VS Code がホストの認証情報をコンテナに中継します。うまくいかないときは、コンテナで `gh auth login` を実行し、続けて `gh auth setup-git` を実行すると、Git が `gh` の認証を使います。Codespaces では認証情報が最初から用意されています。
- **SSH でクローンした場合**: `/etc/gitconfig` で、`git@github.com:` の URL を HTTPS に読み替えています。ホストに SSH エージェントがなくても、上の HTTPS の認証で push できます。`.git/config` の URL は書き換えないので、ホスト側は SSH のままです。コンテナでも SSH を使う場合は、ホストで SSH エージェントに鍵を登録したうえで、`export GIT_CONFIG_SYSTEM=/etc/devcontainer/gitconfig-ssh` を設定します。github.com のホスト鍵は `/etc/ssh/ssh_known_hosts` に登録済みです。
- **既定値**: 日本語のファイル名をそのまま表示（`core.quotepath=false`）、`init.defaultBranch=main`、`diff.algorithm=histogram` など。ホストからコピーされた `~/.gitconfig` とリポジトリの設定が優先されます。
- **シェルの履歴**: 名前付きボリューム（`/commandhistory`）に保存するので、コンテナを作り直しても残ります。エイリアスは `gs`（`git status --short --branch`）、`gd`（`git diff`）、`gl`（`git log` の1行グラフ表示）です。
- **タイムゾーン**: ホストに環境変数 `TZ` があればその値、なければ `Asia/Tokyo` です。

---

## **使用方法**

### **🔹 ビルド**

以下のコマンドでプロジェクトをビルドできます。

```bash
make build
```

### **🔹 並列ビルド（高速化）**

```bash
make -j4 build  # CPU に応じて `-j4` を `-j$(nproc)` に変更可能
```

### **🔹 クリーンビルド**

以前のビルド成果物を削除し、再ビルドする場合は以下を実行してください。

```bash
make clean
make build
```

### **🔹 全テストの実行**

```bash
make test
```

### **🔹 特定のテストのみ実行**

特定のテストを実行したい場合は、以下のように `TEST` 変数を指定します。

```bash
make test TEST=FizzBuzzTest  # FizzBuzz のテストのみ実行
make test TEST='Factory.*PatternTest'   # Factory のテストのみ実行
```

---

## **依存関係**

このプロジェクトは、以下のツールやライブラリに依存しています。

- [CMake](https://cmake.org/) 3.20 以上: ビルドシステム
- [Google Test](https://github.com/google/googletest) Debian 1.16 系: ユニットテストフレームワーク
- [Boost](https://www.boost.org/): ヘッダーオンリー機能（libboost-dev）
- GCC 14 / Clang 19 (C++20 対応)
- clang-format / clang-tidy / cppcheck（解析系ツール）

これらは、Dev Container 内で自動的にインストールされます。

---

## **ライセンス**

このプロジェクトは、MIT ライセンスの下で公開されています。詳細は、`LICENSE` ファイルをご覧ください。

## 保守と検証

更新理由・調査元・監査手順は [docs/maintenance.md](docs/maintenance.md) を参照してください。
コンテナ作成時は `bash scripts/show-versions.sh` でツールの版だけを確認します。
`bash scripts/verify-env.sh` で GCC / Clang の両方をビルド・テストします（手動・CI用）。意図的に失敗する学習用テストがあってもコンテナ作成は妨げません。
`bash scripts/verify-tools.sh` で、`gh` などの同梱ツール、Git の既定設定、github.com のホスト鍵、履歴の保存先、Live Share が使うライブラリを確認します（手動・CI用）。
