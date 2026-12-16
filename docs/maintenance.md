# 開発環境の保守

調査日: 2026-11-05 (Asia/Tokyo)。対象: Issue #6、開始時 HEAD `58239e664b19136f31a8eb557b8bdf8db1f22be5`。
再確認日: 2026-11-20 (Asia/Tokyo)。対象: main `786c0e51bde3a6a6f5e0d361294c358bbcd8e83a`。結果は [security-status.md](security-status.md) に記録。
Live Share のホスト構成・GitHub CLI・arm64 対応: 2026-12-17 (Asia/Tokyo)。対象: Issue #14、開始時 main `7efddca`。下記「Codespaces と Live Share のホスト構成」と [security-status.md](security-status.md) に記録。

## 更新方針

| 対象 | 変更前 | 採用 | 理由・公式情報 |
| --- | --- | --- | --- |
| Debian | bookworm | trixie-slim (Debian 13) | 安定版。通常サポート 2028-08-09、LTS 2030-06-30。[release](https://www.debian.org/releases/trixie/) |
| GCC | 12 | 14.2 系 | [trixie gcc](https://packages.debian.org/trixie/gcc) |
| LLVM | 16 | 19 系 | [clang](https://packages.debian.org/trixie/clang) / clang-format / clang-tidy を同じ配布元に統一。未使用の LLDB はレビュー時に除去し、デバッガは GDB に統一 |
| CMake | bookworm版 | 3.31.6 系 | [cmake](https://packages.debian.org/trixie/cmake) |
| GoogleTest | apt + upstream 1.15.2 | Debian 1.16.0-1 | [libgtest-dev](https://packages.debian.org/trixie/libgtest-dev)。upstream 最新 release は調査時 v1.18.0。重複導入を廃止し Debian パッケージの修正提供を利用 |
| Boost | bookworm版の全モジュール | 1.83 系のヘッダー | [libboost-dev](https://packages.debian.org/trixie/libboost-dev) |
| OpenSSL | bookworm版 | 3.5 系 | [libssl-dev](https://packages.debian.org/trixie/libssl-dev) の security 更新を適用 |
| cppcheck | bookworm版 | 2.17.1 系 | [cppcheck](https://packages.debian.org/trixie/cppcheck) |
| Python 補助ツール | system pip、下限制約 | 削除 | 利用設定を外し、clang-tidy/cppcheck に集約。PEP 668 回避と未固定の間接依存を解消 |
| Dev Container Features | common-utils:2 / git:1 | 削除 | ユーザー作成と git を Dockerfile で提供し二重インストールを回避 |
| GitHub CLI | なし | 2.107.0 を公式ソースからビルド（golang.org/x/net を v0.64.0 に） | 公開バイナリに修正版のある HIGH が 2 件あるため（下記）。Debian の `gh` は更新が遅いため使わない |
| Go（gh のビルド用） | なし | golang:1.27.5-trixie（digest 固定） | gh のビルド段だけで使い、完成イメージには含めない。Dependabot の docker 更新（`/.devcontainer`）が digest を追跡する |
| Trivy scanner | v0.76.2 | v0.77.0 | 2026-12-17 時点の最新 release。trivy-action v0.36.0 は最新のまま |

Boost は現行コードがバイナリライブラリを利用していないため libboost-dev に絞り、MPI/Python/OpenSSH 等の不要な依存を外した。バイナリモジュールが必要になったときだけ対応する libboost-*-dev を追加する。

C++20 は学習コードの契約として維持。各ツールの upstream 最新版に無条件で揃えず、Debian stable の互換性とセキュリティバックポートを利用する。見直しのきっかけは、CI の失敗、Dependabot の更新 PR、次の Debian stable 公開。ベースは公式 multi-architecture manifest の digest `sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0` に固定し、Dependabot の docker 更新で digest の変更をレビューする。2026-12-17 に `docker buildx imagetools inspect` で `trixie-slim` タグの現在の digest であること、amd64 と arm64 を含むことを確認した（Dependabot PR #13 と同じ値。2026-11-05 の固定値は `a72b4433…`）。apt はセキュリティ更新を取り込むため可変であり、完全なバイナリ再現を保証するものではない。実行時の依存は CI artifact のイメージID・dpkg一覧から追跡する。

## VS Code

必須は Microsoft の [C/C++](https://marketplace.visualstudio.com/items?itemName=ms-vscode.cpptools) と [CMake Tools](https://marketplace.visualstudio.com/items?itemName=ms-vscode.cmake-tools)、共通整形ルール用の [EditorConfig](https://marketplace.visualstudio.com/items?itemName=EditorConfig.EditorConfig)。Dev Container と extensions.json は同じ推奨一覧。CMake configurationProvider と compile_commands.json を利用し、固定 includePath/アーキテクチャ指定を削除。補完・デバッグ・clang-format・clang-tidy は C/C++ 拡張に集約する。cpptools pack/個別指定の重複、IntelliCode、flylint、別 formatter を外した。clangd と併用しない。

Marketplace の公開・validated フラグと最終更新日も確認済み（C/C++: 2026-11-02、CMake Tools: 2026-10-19）。

Live Share は共同編集のホストに使うため、2026-12-17 に Dev Container と extensions.json の両方へ追加した（次節）。GitLens、日本語パック等の利便性拡張は利用者が任意に導入する。拡張の自動最新版インストールは Dev Containers の標準動作であり、特定バージョンの固定はしていない。

arm64（Apple シリコンの Mac）でも同じ拡張を使う。C/C++ 拡張はプラットフォーム別の VSIX を配布しており、2026-12-17 に GitHub の release（v1.36.0）に `cpptools-linux-arm64.vsix` があることを確認した。CMake Tools・EditorConfig はプラットフォームに依存しない拡張。Live Share の Linux arm64 対応は、検証環境から Marketplace と Microsoft Learn に到達できず確認できていない（未検証）。コンテナ内のツールは Debian の arm64 パッケージと、arm64 の golang イメージでビルドした `gh` で、CI の arm64 ジョブでビルドとテストを確認する。

## Codespaces と Live Share のホスト構成

誰かひとりがホスト（手元の Dev Container または GitHub Codespaces）になり、ほかの人が Live Share のゲストとして参加する使い方を想定した設定（2026-12-17 追加、Issue #14）。[devcontainer-typescript](https://github.com/tomohiroJin/devcontainer-typescript) と [devcontainer-python](https://github.com/tomohiroJin/devcontainer-python) の構成のうち、このリポジトリに当てはまるものを取り込んだ。

| 設定 | 場所 | 内容と理由 |
| --- | --- | --- |
| `ms-vsliveshare.vsliveshare` | `devcontainer.json` の extensions | ホストのコンテナに Live Share を自動導入。ゲストはホスト側の言語サービスを使うため、C/C++・CMake Tools がホストのコンテナに入っていることが前提（導入済み） |
| `liveshare.guestApprovalRequired` | `devcontainer.json` の settings | true。リンクを知っているだけでは参加できず、ホストが参加を承認する。コンテナ固有の既定値で、ローカルの個人設定には影響しない |
| `hostRequirements` | `devcontainer.json` | 2コア / 4GB。Codespaces の最小マシンタイプで GCC / Clang のビルドが動くことを明示 |
| `customizations.codespaces.openFiles` | `devcontainer.json` | Codespace 作成時に README を開く |
| `.vsls.json` | リポジトリ直下 | `.gitignore` の対象（`build` 等）はツリーから隠す。`.env` / `.env.*` は完全に除外（`.env.example` を除く） |
| Live Share のネイティブライブラリ | Dockerfile | OpenSSL（libssl3t64）・Kerberos（libkrb5-3 / libgssapi-krb5-2）・zlib・ICU（libicu76）・libstdc++。slim のベースイメージには ICU と Kerberos がなく、現在はツールチェーン（curl・LLVM など）の依存として入るだけなので、明示して導入し、他のパッケージの依存が変わっても残るようにした。`scripts/verify-tools.sh` が `ldconfig` で確認 |

ゲストによるデバッグ・タスク・コマンド実行の許可（`liveshare.allowGuestDebugControl` / `liveshare.allowGuestTaskControl` / `liveshare.languages.allowGuestCommandControl`）は、ホストのコンテナで任意の処理を実行できる権限になるため既定（無効）のままとし、必要なセッションでホストが個別に有効化する。ターミナルは既定で読み取り専用の共有。

### ローカルのホスト（macOS / Windows）と同梱ツール

| 項目 | 内容と理由 |
| --- | --- |
| GitHub CLI | 2.107.0 を公式のソースからビルドし、`/usr/local/bin/gh` に配置（bash 補完付き）。理由と手順は下の「GitHub CLI をソースからビルドしている理由」 |
| 基本ツール | slim イメージには Git 以外の対話用ツールがないため、openssh-client・less・nano・jq・bash-completion を Debian から追加。curl・tzdata は既存。apt の HTTPS 取得のため、GitHub CLI のリポジトリを追加する前に ca-certificates を導入する |
| `LANG=C.UTF-8` | glibc 同梱のロケールで、locales パッケージなしで日本語の表示ができる。`LESSCHARSET=utf-8` も設定 |
| `/etc/gitconfig` | Debian の git のシステム設定ファイル。github.com の SSH の URL を HTTPS に読み替え、Windows / macOS のホストで SSH エージェントが動いていなくても push できるようにする。日本語ファイル名の表示などの既定値も設定。SSH を使う場合のために読み替えのない `/etc/devcontainer/gitconfig-ssh` も用意 |
| github.com のホスト鍵 | `/etc/ssh/ssh_known_hosts` に登録。初回接続の確認を省き、別の鍵を黙って受け入れない。指紋は CI が[公式の値](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints)と照合 |
| シェルの履歴 | 名前付きボリューム `/commandhistory`（`devcontainer-c-history-${devcontainerId}`）。コンテナを作り直しても残る。ディレクトリは 1777 で作り、ホストに合わせて UID が変わっても書き込める |
| タイムゾーン | ホストの `TZ`、なければ `Asia/Tokyo`（tzdata は Debian から導入） |
| 改行コード | `.gitattributes` で全ファイルを LF に固定。CRLF が必要な `.bat` などは現在ない。Windows でチェックアウトできないファイル名（末尾の空白・ピリオド、`: * ? " < > |`、予約名、大文字小文字だけが違う名前）がないことを 2026-12-17 に確認 |
| arm64 | Apple シリコンの Mac は arm64 のイメージを使うため、CI で amd64 と arm64 の両方をビルドし、両コンパイラのテスト・同梱ツールの確認・Trivy の監査とゲートを実行 |
| ホストの OS | ツールチェーンの差が大きいため、ホストでのビルドは CI の対象外。Linux / Windows / macOS で LF でのチェックアウトだけを確認 |

### GitHub CLI をソースからビルドしている理由

gh の最新リリース 2.107.0（2026-12-10）の公開バイナリは golang.org/x/net v0.63.0 を含み、Trivy が HIGH 2 件（CVE-2026-97044、CVE-2026-97047。v0.64.0 で修正）を検出する。CI のゲートは修正版のある HIGH/CRITICAL を失敗にし、除外設定は使わない方針のため、Dockerfile の `gh-build` 段で次のようにビルドしている（2026-12-17 決定）。

- `git clone --branch v2.107.0 https://github.com/cli/cli` の結果がコミット `402901daf95f1035868ff9b3ca73ed4e5a9c9e5c` であることを照合する（`git ls-remote` で確認した tag の値）。
- `go get golang.org/x/net@v0.64.0` と `go mod tidy` を実行し、変更が `go.mod` / `go.sum` だけであることを確認する。モジュールは `go.sum` と Go のチェックサムデータベースで検証される。
- ビルドしたバイナリの `go version -m` で x/net が v0.64.0 であることを確認する。完成イメージには gh のバイナリと bash 補完だけをコピーする。
- Go は公式 `golang:1.27.5-trixie`（multi-architecture manifest の digest に固定、amd64 / arm64 を含む）。Dependabot の docker 更新（`/.devcontainer`）は Dockerfile のすべての `FROM` を対象にするため、この digest も追跡される。
- ビルドには github.com と Go のモジュールプロキシへの接続が必要。ビルド proxy の CA は既存の apt 段と同じく `proxy_ca` secret で渡す。

gh の trunk はすでに x/net v0.64.0 を使っている。**x/net ≥ v0.64.0 を含む gh がリリースされたら、この段を削除し、GitHub の署名付き apt リポジトリ（`https://cli.github.com/packages`）からの導入に戻す**。戻すときは devcontainer-typescript の `.devcontainer/apt/`（署名鍵、SHA-256 `6084d5d7bd8e288441e0e94fc6275570895da18e6751f70f057485dc2d1a811b`）と Dockerfile の手順を使い、CI でも鍵の SHA-256 を照合する。slim のベースには CA 証明書がないため、HTTPS の apt リポジトリを追加する前に ca-certificates を入れる。それまでは gh の新しいリリースが出ても自動では更新されないため、`GH_VERSION` / `GH_COMMIT` を手動で更新する。

devcontainer-python の `make doctor`（環境の診断）とコミット前フックは取り込んでいない。Dev Container Features（`ghcr.io/devcontainers/features/github-cli` など）も使わず、Dockerfile だけでイメージが決まる構成を維持した。

資料: [Live Share のセキュリティ](https://learn.microsoft.com/visualstudio/liveshare/reference/security)、[Live Share の Linux 前提条件](https://learn.microsoft.com/visualstudio/liveshare/reference/linux)、[GitHub CLI の Linux へのインストール](https://github.com/cli/cli/blob/trunk/docs/install_linux.md)、[Codespaces の dev container 設定](https://docs.github.com/codespaces/setting-up-your-project-for-codespaces/adding-a-dev-container-configuration/introduction-to-dev-containers)、[devcontainer.json リファレンス](https://containers.dev/implementors/json_reference/)。

### 未検証の項目

- Docker Desktop（macOS / Windows）上での Dev Container の起動、Codespaces の作成、Live Share のセッション開始・ゲスト参加・ゲスト側の補完と保存時整形は、実機で確認していない。
- Live Share 拡張の Linux arm64 対応と拡張の設定定義（`liveshare.guestApprovalRequired`）は、検証環境から Marketplace に到達できず照合していない。
- 手元の検証環境からは Debian のミラーに到達できないため、イメージ全体のビルドと両コンパイラのテストは CI（amd64 / arm64）でのみ確認した。`gh-build` 段は手元（amd64）でもビルドし、`go.mod` / `go.sum` だけの差分、x/net v0.64.0、Trivy 0.77.0 でバイナリの HIGH/CRITICAL 0 件を確認した。

手動確認の手順:

1. VS Code で「Dev Containers: Rebuild and Reopen in Container」を実行し、`bash scripts/verify-tools.sh` が成功することを確認する。
2. ターミナルでコマンドを実行してからコンテナを再ビルドし、履歴が残っていることを確認する。
3. GitHub でこのリポジトリの Codespace を作成し、Live Share 拡張が導入済みであることを確認する。
4. **Live Share: Start Collaboration Session** で共有を開始し、別アカウントのゲストが参加時に承認を求められること、補完・定義ジャンプが動くこと、`.env` が見えないことを確認する。

## 再現と監査

VS Code の Dev Containers: Rebuild and Reopen in Container を実行。postCreateCommand は `bash scripts/show-versions.sh` で版を表示する。GCC と Clang の configure/build/CTest は `bash scripts/verify-env.sh` を手動または CI で実行する。学習中の意図的なテスト失敗でコンテナ作成を妨げない。手動確認では CMake configure 後の補完・定義ジャンプ、ブレークポイント、保存時整形（.clang-format）、clang-tidy 診断を確認する。Issue #6 の検証項目（補完・デバッグ・保存時整形・静的解析）は、2026-11-20 (Asia/Tokyo) に maintainer から VS Code での確認完了の報告を受けた。

CI は main への push・PR・手動実行のときに、amd64（`ubuntu-latest`）と arm64（`ubuntu-24.04-arm`）のそれぞれでイメージをクリーンビルドし、両コンパイラのテスト、devcontainer.json から起動したコンテナでの同梱ツールの確認（`devcontainers/ci` で `scripts/verify-tools.sh`、履歴ボリューム、`TZ`）、Trivy の OS/言語パッケージ監査を実行する。証拠の artifact は `security-evidence-amd64` / `security-evidence-arm64`。別ジョブで Linux / Windows / macOS のチェックアウトがすべて LF であることを確認する。全深刻度の JSON、イメージ情報、dpkg一覧を artifact 保存し、未修正を含む深刻度別件数・修正版あり HIGH/CRITICAL 件数・JSON の SHA256・イメージID をログと Job Summary に表示する。同一 ref の旧実行はキャンセルし、実行上限は30分。修正版のある HIGH/CRITICAL は失敗にし、修正未提供も全件レポートに残す。修正版のない残件の一覧と影響評価は security-status.md に記録する。テスト用のローカルコンテナで頻繁に更新しないため、定期実行はしない。修正版の公開には次の CI 実行で気付けばよいとする。ゲート成功は修正版あり HIGH/CRITICAL が0件であることを示し、未修正を含む脆弱性ゼロを意味しない。

ローカル例:

```sh
docker build --pull -t devcontainer-c:audit .devcontainer
docker run --rm -v "$PWD:/workspace" -w /workspace devcontainer-c:audit bash scripts/verify-env.sh
trivy image --image-src docker --scanners vuln --format json --output trivy.json devcontainer-c:audit
trivy image --image-src docker --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 devcontainer-c:audit
```

ビルド proxy のカスタム CA が必要な環境では `--secret id=proxy_ca,src=/path/to/combined-ca.pem` を渡す。証明書はイメージに保存しない。apt の取得処理は非特権ユーザーで動くため、secret は `mode=0444` でその RUN の間だけマウントする。

CI Actions は公式 release の commit SHA に固定: [checkout v7.0.1](https://github.com/actions/checkout/releases/tag/v7.0.1)、[upload-artifact v7.0.2](https://github.com/actions/upload-artifact/releases/tag/v7.0.2)、[trivy-action v0.36.0](https://github.com/aquasecurity/trivy-action/releases/tag/v0.36.0)、[devcontainers/ci v0.3.1900000450](https://github.com/devcontainers/ci/releases/tag/v0.3.1900000450)。Trivy scanner は v0.77.0 を明示指定し、scanner の更新は保守作業の際に手動で行う。新規導入時に GitHub API の release/tag で確認した。2026-12-17 に `git ls-remote` で各リポジトリのタグを確認し、checkout・upload-artifact・trivy-action・devcontainers/ci は最新、Trivy は v0.76.2 → v0.77.0 に更新した（release の Linux 64bit / ARM64 の配布物があることも確認）。GoogleTest の upstream 比較元は [latest release](https://github.com/google/googletest/releases/latest)。

言語パッケージのマニフェストやロックファイルはリポジトリにないため、言語依存について OSV-Scanner で検査する対象は現時点でない。C/C++ の依存は Debian パッケージとして Trivy で検査する。npm・pip・Conan・vcpkg などを導入した時点で OSV-Scanner を CI に追加し、Dependabot にも該当エコシステムを加える。

実行済み検証・最終イメージの監査結果・残件は [security-status.md](security-status.md) に記録。

BuildKit frontend の `docker/dockerfile:1` は公式の安定 major チャネルを維持する。syntax directive の digest を Dependabot が更新することは未確認のため、更新されない固定値は追加していない。ベースイメージの digest 更新とは別に、frontend の解決 digest をビルドログで確認し、保守作業の際にこの方針も見直す。ビルドコンテキストは CI・Dev Containers とも `.devcontainer/` のため、参照されないルートの `.dockerignore` は削除した。
