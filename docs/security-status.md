# 検証結果と残存脆弱性

最終再確認日: 2026-12-23 (Asia/Tokyo)。対象: main `c02a05c` と同じ Dockerfile のイメージ（amd64 / arm64）。その前: 2026-12-17（作業は 2026-12-16 16:00〜17:00 UTC、Issue [#14](https://github.com/tomohiroJin/devcontainer-c/issues/14) の PR の CI）、2026-11-20（対象コミット `786c0e51bde3a6a6f5e0d361294c358bbcd8e83a`、Issue [#6](https://github.com/tomohiroJin/devcontainer-c/issues/6)）。

## 2026-12-23 の再評価: 2026-12-22 に変わった未修正の検出

2026-12-22 の CI で変わった HIGH/CRITICAL の検出（加わった 15 個、外れた 16 個）を評価し、「残件の扱い」の一覧と影響評価を更新した。Dockerfile・ゲート・スクリプトは変更していない。

### 根拠

PR #17 の CI [run 51205429733](https://github.com/tomohiroJin/devcontainer-c/actions/runs/51205429733)（2026-12-23 00:12〜00:14 UTC、Trivy 0.77.0、Debian 13.8）の amd64 / arm64 のコンテナジョブのログ。main の CI [run 51066818594](https://github.com/tomohiroJin/devcontainer-c/actions/runs/51066818594)（コミット `c02a05c`、2026-12-22 13:17〜13:18 UTC）と一覧・件数が同じ。

| 深刻度（package 単位） | 12-17 amd64 | 12-17 arm64 | 12-23 amd64 | 12-23 arm64 |
| --- | ---: | ---: | ---: | ---: |
| CRITICAL | 4 | 4 | 3 | 3 |
| HIGH | 144 | 144 | 153 | 153 |
| MEDIUM | 706 | 700 | 698 | 692 |
| LOW | 1043 | 1042 | 1034 | 1033 |
| UNKNOWN | 76 | 76 | 23 | 23 |
| 合計 | 1973 | 1966 | 1911 | 1904 |
| ユニーク ID | 872 | 872 | 810 | 810 |
| 修正版あり HIGH/CRITICAL | 0 | 0 | 0 | 0 |

- HIGH/CRITICAL は **79 個の ID**（CRITICAL 3、HIGH 76）に集約される。ID・深刻度・状態・パッケージは amd64 と arm64 で一致した。状態は `affected` 78 個、`fix_deferred` 1 個（perl の CVE-2026-9538）で、修正版のあるものは 0 個。2026-12-17 から続く 64 個の深刻度とパッケージは変わっていない。
- 導入版は CI のビルドログで確認した（libsqlite3-0 はベースイメージの版で、ビルド時の `apt-get upgrade` の対象になっていない）。CVE の内容と Debian の修正版は、Trivy DB（`mirror.gcr.io/aquasec/trivy-db:2`、UpdatedAt `2026-12-22T19:13:42Z`、層の digest `sha256:4169d708a7e5f1ea0f3373bd0c46323a1c7790a1296237be7c804698e19bbbab`）を手元に取得して読んだ。
- この CI は、Trivy DB を新しく取得せず 2026-12-22 の CI のキャッシュを使った（ジョブのログで確認）。そこで、上記の新しい DB（2026-12-22 19:13 UTC）でも確認した。CI のログとベースイメージから導入パッケージの版の一覧を作り、DB の Debian 13 の情報と amd64 について突き合わせると（`gh` は Debian のパッケージではないため除く）、同じ 79 個になり、修正版のあるものは 0 個だった（Trivy 本体での再スキャンではない）。
- パッケージの中身は、手元で `debian:trixie-slim`（Dockerfile と同じ digest）と `buildpack-deps:trixie`（`sha256:9ee2912b56201d736f585ef31f2ded84cd003b072c500d771d754d02c7f66dcc`、amd64）を使って調べた。後者は下の対象パッケージが CI の導入版と同じ版。このリポジトリのイメージそのものは、Debian のミラーに到達できないため手元ではビルドしていない。

### 外れた 16 個

どちらも、導入している版に Debian の修正が入っていることを上記の Trivy DB で確認した。

| package | ID | 理由 |
| --- | --- | --- |
| linux-libc-dev 6.12.122-1（15） | CRITICAL: CVE-2026-145924。HIGH: CVE-2026-98364、CVE-2026-143188、CVE-2026-143230、CVE-2026-143240、CVE-2026-143286、CVE-2026-143470、CVE-2026-143471、CVE-2026-143483、CVE-2026-143506、CVE-2026-143579、CVE-2026-143633、CVE-2026-143661、CVE-2026-143763、CVE-2026-145925 | 導入版は 2026-12-17 から変わっていない。現在の DB では修正版が `6.12.122-1`（DSA-6716-1）で、導入版は修正済み。2026-12-17 に検出されたのは、当時の DB にこの修正版が登録されていなかったためとみられる（当時の DB は確認していない） |
| sudo（1） | HIGH: CVE-2026-150135 | 導入版が 1.9.16p2-3+deb13u5 から 1.9.16p2-3+deb13u8 に上がった。修正版は `1.9.16p2-3+deb13u8`（DSA-6727-1） |

### 加わった 15 個の評価

すべて HIGH、Debian の状態は `affected`、修正版なし。パッケージの版の変更で加わったものはない。

| ID | package（導入版） | 内容 | このイメージでの到達経路と扱い |
| --- | --- | --- | --- |
| CVE-2026-146838 | libc6、libc6-dev、libc-bin、libc-dev-bin（2.41-12+deb13u6） | CP1255（と CP1258）の文字セットで `MB_CUR_MAX` が誤って 1 になり、`wcrtomb` / `wcsrtombs` の出力先をその大きさで確保するとバッファオーバーフローになる。CP1255 を使うロケールは `yi_US` だけ、CP1258 を使うロケールはない | glibc は全プロセスとビルドした C/C++ プログラムが使い、削除できない。イメージのロケールは `C`・`C.utf8`・`POSIX` だけで、`LANG=C.UTF-8`、`locales` パッケージは入れていないため、既定の設定ではこの文字セットのロケールは選ばれない。利用者が `yi_US` などを追加してそのロケールでプログラムを動かすと該当し得る。静的リンクしたプログラムにはこの版の glibc が入る。該当のロケールを追加せず、`wcrtomb` の出力先は `MB_LEN_MAX` で確保する |
| CVE-2026-154739 | libsqlite3-0（3.46.1-7+deb13u2） | FTS5 の NEAR 検索のヒープバッファオーバーフロー（ページサイズ 65536 の FTS5 の表）。SQL を実行できる攻撃者が対象 | ベースイメージの liblastlog2-2 と、gdb の依存で入る Python の `sqlite3` モジュールが使う。Debian のライブラリは FTS5 が有効（`ENABLE_FTS5`）で、Python から到達できる。`sqlite3` コマンドと開発用ヘッダーは入れていない。信頼できない SQL を実行しない |
| CVE-2026-154740 | libsqlite3-0（同上） | 細工した FTS5 の索引に対する前方一致検索のヒープバッファオーバーフロー。悪意のある DB ファイルでも成立する | 経路は上と同じ。信頼できない DB ファイルを Python などで開かない |
| CVE-2026-137717 | libkrb5-3、libgssapi-krb5-2、libk5crypto3、libkrb5support0（1.21.3-5+deb13u2） | 多数の padata を含む AS-REQ で、認証なしに KDC のスタックを使い切って停止させる | 影響を受けるのは KDC（Kerberos のサーバー）で、`krb5-kdc` は入れていない。検出は同じソースパッケージのライブラリに付いたもの。ライブラリ側の共通コードへの影響は確認していない。このコンテナで KDC を動かさない |
| CVE-2026-144713 | 同上の 4 パッケージ（同上） | ローカルの realm とつながった別の realm を管理する攻撃者のチケットが、`auth_to_local` のルールに誤って一致する | Kerberos 認証を受け付ける側が principal をローカルのアカウントに対応付けるときの問題。処理は libkrb5-3 に含まれる（`krb5_aname_to_localname`）が、`ssh` と libcurl はこの関数も、それを使う GSSAPI の関数も参照しない。`sshd` などの受け付ける側のサービスは入れておらず、`/etc/krb5.conf` もない。Live Share のエージェントの使い方は確認していない。利用者がこのライブラリでサーバーを作る場合は該当し得る |
| linux-libc-dev の 10 個（下の表） | linux-libc-dev（6.12.122-1） | カーネル本体の不具合 | 下記 |

Kerberos のライブラリは Live Share のエージェントのために明示的に入れており、curl / libcurl（git の HTTPS を含む）と ssh もリンクするため、外しても依存として残る。HTTPS や SSH のサーバーが GSSAPI 認証を提示するとライブラリに到達し得るので、「Kerberos を設定していない」ことだけを無影響の根拠にはしない。信頼できるホストにだけ接続する。

linux-libc-dev の 10 個（内容は Trivy DB の title と description による）:

| ID | 対象 | 内容 |
| --- | --- | --- |
| CVE-2026-145989 | smb: client | SMB クライアントの書き戻しのエラー処理の不備によるデータの消失 |
| CVE-2026-146023 | ipv6 | IPv6 の経路キャッシュの GC のロック競合による DoS |
| CVE-2026-146025 | scsi: target: iscsi | iSCSI ターゲットのタイムアウト処理のロックの不備による DoS |
| CVE-2026-146101 | netfilter: conntrack | conntrack の master の連鎖の深さに上限がないことによる DoS |
| CVE-2026-146115 | xfrm | xfrm（IPsec）のデバイスの状態を消すときの競合による DoS |
| CVE-2026-146151 | xfrm | xfrm の状態の移行を取り消すときの解放済みメモリの使用 |
| CVE-2026-146163 | mptcp | Multipath TCP の subflow の解放済みメモリの使用 |
| CVE-2026-146167 | inet | timewait のソケットの整理での検証の不備による DoS |
| CVE-2026-146212 | nvmet | NVMe ターゲットへの過大な zone append による DoS |
| CVE-2026-146214 | nvmet-fc | NVMe-oFC ターゲットの hostport の検証の不備による DoS |

linux-libc-dev は build-essential → libc6-dev の依存で入る、コンパイル用のカーネルヘッダー。パッケージの中身はヘッダーと文書だけで、カーネル本体もモジュールも含まない。10 個の説明に出てくるカーネルの関数のうち 11 個（各 ID につき少なくとも 1 個。`ip6_dst_gc`、`nf_ct_expect_alloc`、`mptcp_subflow_delegate` など）を検索し、ヘッダーに現れないことを確認した。このため、ヘッダーを使ってビルドしたプログラムにこれらの不具合が入る経路は見つかっていない（修正の差分そのものは確認していない）。一方、コンテナはホストのカーネルを共有するので、ホストのカーネルに同じ不具合があれば、コンテナ内の処理や通信からも影響を受け得る。対策はホスト側（Docker Desktop / WSL、Linux ホスト）のカーネル更新で、イメージの再ビルドでは直らない。ホストのカーネルが影響を受けるかは確認していない。

### 確認していないこと

- Debian security tracker（security-tracker.debian.org）には作業環境から到達できず、加わった 15 個を直接は照合していない。Debian の状態と修正版は Trivy DB の値。
- CI の artifact（生の JSON、dpkg 一覧）は取得できず、CI のログに出る一覧と集計を使った。
- 悪用の再現はしていない。新しい DB との突き合わせと、パッケージの中身の調査は amd64 だけで行った。arm64 は CI の検出の一致だけを確認した。

## 2026-12-22 の変更: GitHub CLI を公式 apt リポジトリに戻した

gh 2.108.0（2026-12-16）が golang.org/x/net v0.64.0 を使うようになったため、`gh-build` 段（2.107.0 のソースビルド）を削除し、GitHub の署名付き apt リポジトリから最新版を導入する方式に戻した（[maintenance.md](maintenance.md#github-cli-の導入方法の経緯)）。`gh` のバイナリは `/usr/local/bin/gh` から `/usr/bin/gh` に変わる。Trivy のゲートと集計は変更していない。

PR #16 の CI（2026-12-22、Trivy 0.77.0、amd64 / arm64）の結果:

- 両アーキテクチャで公式 apt リポジトリから `gh` 2.108.0（2026-12-16）が導入され、`scripts/verify-tools.sh`（2.108.0 以上、bash 補完の読み込み、署名鍵の SHA-256）が成功した。
- 失敗ゲート（修正版のある HIGH/CRITICAL）は両アーキテクチャで成功。`usr/bin/gh`（gobinary）の HIGH/CRITICAL は 0 件で、CVE-2026-97044 / CVE-2026-97047 は検出されない。
- 全深刻度: amd64 は CRITICAL 3 / HIGH 153 / MEDIUM 698 / LOW 1034 / UNKNOWN 23（計 1911、ユニーク ID 810）、arm64 は CRITICAL 3 / HIGH 153 / MEDIUM 692 / LOW 1033 / UNKNOWN 23（計 1904、ユニーク ID 810）。修正版ありの HIGH/CRITICAL は 0 件。
- HIGH/CRITICAL は 79 個の ID（両アーキテクチャで同じ、すべて修正版なし）。2026-12-17 の一覧（80 個）との差は、Debian パッケージの検出の増減によるもので、今回の変更とは関係しない（加わった 15 個: linux-libc-dev 10、Kerberos 2、libsqlite3-0 2、glibc 1。外れた 16 個: linux-libc-dev 15、sudo 1）。この差分は 2026-12-23 に評価し、一覧を更新した（上記「2026-12-23 の再評価」）。

## 2026-12-17 の再確認（Issue #14）

GitHub CLI・OpenSSH クライアントなどの追加（[maintenance.md](maintenance.md#codespaces-と-live-share-のホスト構成)）に合わせて再監査した。手元の検証環境からは Debian のミラー・cli.github.com・security-tracker.debian.org に到達できず、CI の artifact も取得できないため、すべて PR の CI のログ（amd64 / arm64）で確認した。CI の Job Summary に HIGH/CRITICAL の ID 一覧を出すようにし（`scripts/summarize-vulnerabilities.py`）、2026-12-17 の一覧（80 個）はそこから作成した（現在の一覧は「残件の扱い」）。

### ビルドとテスト

- ベースを `debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0`（Dependabot PR #13 と同じ、`trixie-slim` タグの現在の digest）に更新し、amd64 と arm64 の両方でクリーンビルドに成功した。OS は Debian 13.8。
- apt upgrade と security 更新で、Kerberos（`1.21.3-5+deb13u2`）と OpenSSL（3.5.10）が更新された。
- GCC 14.2.0 / Clang 19.1.7 の configure/build/CTest は、amd64・arm64 とも各 50/50 成功（`scripts/verify-env.sh`）。
- devcontainer.json から起動したコンテナ（`devcontainers/ci`）で `scripts/verify-tools.sh` が成功した。`gh` 2.107.0（2026-12-10、調査時の最新 release。ソースからビルド）、OpenSSH 10.0p2、git 2.47.3、github.com のホスト鍵の指紋3件、`/etc/gitconfig`、履歴ボリューム、`TZ`、Live Share のライブラリを確認。

### Trivy 監査

Trivy 0.77.0、2026-12-16 16:46 UTC 頃に DB を取得。

最終イメージ（gh をソースからビルドした版）の値。括弧内は公式 apt の gh を入れた最初の CI の値。

| 深刻度 | 11-20（package 単位） | 12-17 amd64 | 12-17 arm64 |
| --- | ---: | ---: | ---: |
| CRITICAL | 1 | 4 | 4 |
| HIGH | 173 | 144（146） | 144（146） |
| MEDIUM | 587 | 706 | 700 |
| LOW | 975 | 1043 | 1042 |
| UNKNOWN | 53 | 76 | 76 |
| 合計 | 1789 | 1973（1975） | 1966（1968） |
| ユニーク ID | 650 | 872（874） | 872（874） |
| 修正版あり HIGH/CRITICAL | 0 | 0（2） | 0（2） |

- HIGH/CRITICAL は 80 個の ID に集約される（amd64 と arm64 で同じ一覧、すべて修正版なし）。前回の 66 個から 18 個が外れ、32 個が加わった。CI の失敗ゲートは両アーキテクチャで成功した。
- 外れた 18 個: Kerberos（libkrb5 系）14 個は security 更新 `1.21.3-5+deb13u2` で修正された。ほかに linux-libc-dev の CVE-2024-21963 / CVE-2026-99272、libxml2 の CVE-2026-86139、sudo の CVE-2026-96512 が検出されなくなった。
- 加わった 32 個のうち、今回追加したパッケージによるものは openssh-client の 6 個（公式 apt の gh を入れた最初の CI では、これに `gh` の Go モジュールの 2 個が加わっていた）。残り 26 個は既存パッケージへの新しい登録（linux-libc-dev 22、libsqlite3-0・libexpat1・sudo・dpkg 各 1）。
- 最終イメージの ID は amd64 `sha256:8a9923a1ebe07a1b74e2ccd4056aa678034c08672818e1b17a9f29d03a73aa06`、arm64 `sha256:89ad22e7348424f7f681cc1a8ffd42e61ede51600ca8eb536ef9335ea429481d`。生 JSON の SHA256 は amd64 `b10dfdd3ca9f3d2ec701ccdc9ccf4a26ba308e68a2d9442ef182d47538f8b87c`、arm64 `522cf17c9c086826fea16f0c51e705e143476dcd951bfeb47520ff72010e5138`。CI の値はビルドごとに変わる。
- 新しく加わった 32 個は Debian security tracker と照合していない（到達できないため）。

### 修正版のある HIGH: `gh` の golang.org/x/net（ソースからのビルドで解消）

最初の CI（公式 apt リポジトリの gh を導入した版）では、`/usr/bin/gh`（2.107.0）に組み込まれた golang.org/x/net v0.63.0 に、修正版 0.64.0 のある HIGH が 2 件ある（[CVE-2026-97044](https://nvd.nist.gov/vuln/detail/CVE-2026-97044): Unicode のホスト名を ASCII に変換するときの長さの制限がない、[CVE-2026-97047](https://nvd.nist.gov/vuln/detail/CVE-2026-97047): 悪意のあるサーバーが大量の trailer を返すとリソースを消費する）。CI の失敗ゲートはこの 2 件で失敗する。

- 2.107.0 は調査時点の最新 release で、`gh` を更新して直すことはできない。上流の trunk の `go.mod` は golang.org/x/net v0.64.0 に更新済み。
- 対応: 公式の 2.107.0 のソースから x/net だけを v0.64.0 に上げてビルドする方式に変えた（[maintenance.md](maintenance.md#github-cli-をソースからビルドしている理由)）。`.trivyignore` などでの除外はしていない。ゲートと集計は変更していない。
- 手元で `gh-build` 段をビルドしたバイナリは、Trivy 0.77.0 で HIGH/CRITICAL が 0 件だった。CI でもイメージ全体で修正版ありの HIGH/CRITICAL が 0 件になり、ゲートは amd64 / arm64 とも成功した。
- x/net ≥ v0.64.0 を含む gh がリリースされたら、公式の apt リポジトリからの導入に戻す（2026-12-22 に実施。上記「2026-12-22 の変更」）。

### 今回追加したパッケージの未修正の検出

| package | 検出 | 内容と扱い |
| --- | --- | --- |
| openssh-client | CRITICAL 1（CVE-2026-60002）、HIGH 5（CVE-2026-59999、-60000、-106553、-106555、-106583） | Issue #14 で OpenSSH クライアントを求めているため追加し、この 6 件を受け入れる（2026-12-17 決定）。2026-11-05 の除去は、Boost の全モジュールに引きずられて入っていた未使用の依存の整理であり、SSH の利用を禁止したものではない。CVE-2026-60002 は、サーバーが鍵の再交換の途中でホスト鍵を変えるとクライアントで解放済みのメモリを使う問題で、悪意のあるサーバーに接続した場合に該当する。github.com のホスト鍵をイメージに登録しており、別のサーバーが github.com になりすますことはできない。CVE-2026-106583 は ssh のコマンドラインのユーザー名に `$` や `\` がある場合の問題で、Git のリモートは決まったユーザー名 `git` を使う。残り 4 件は `sshd` の問題で、`sshd` は入れていない（`scripts/verify-tools.sh` が確認）。同じ 6 件は [devcontainer-python](https://github.com/tomohiroJin/devcontainer-python) が 2026-11-21 に openssh-client を追加したときに受け入れたものと同じで、そこでは trixie で open・no-dsa（Minor issue）と照合されている。このリポジトリでは Debian security tracker との照合はしていない |
| gh、less、nano、jq、bash-completion、libicu76 | HIGH/CRITICAL の未修正なし | `gh` の修正版ありの 2 件はソースからのビルドで解消（上記） |

既定の Git の設定は github.com を HTTPS で使うため、SSH は利用者が `GIT_CONFIG_SYSTEM` で選んだときだけ使われる。

### 言語依存の監査

`gh` は Go のバイナリで、Trivy が組み込まれた Go モジュールを検査する（言語固有ファイル 1、`usr/local/bin/gh`）。リポジトリ自体には引き続き言語パッケージのマニフェストやロックファイルはない。

## 2026-11-20 の再確認

PR #7 マージ後の main で再確認した。手元の再ビルドと、同時刻の main CI（[run 44555632184](https://github.com/tomohiroJin/devcontainer-c/actions/runs/44555632184)）の両方で検査した。CI ログに出る集計値（深刻度別件数、合計、ユニーク ID 数、修正版あり件数）は一致した。CI の生 JSON はこの環境から取得できず、CVE 単位の突き合わせはしていない。

### ビルドとテスト

- ベース `debian:trixie-slim@sha256:a72b4433de1cf7d6bae0c4cee74d0547f58601a643b3375f070c51600d63b6b2` からクリーンビルドに成功した。
- `trixie-slim` タグの digest は変わっていない。同時刻の Dependabot の docker 更新ジョブも「No update needed for debian trixie-slim」と判定した。
- apt upgrade でベースの `zlib1g` が Debian security 更新 `1:1.3.dfsg+really1.3.1-1+deb13u1` に更新された。この更新は CVE-2026-27171（MEDIUM）と CVE-2026-85091（HIGH）を修正する。
- GCC 14.2.0 / Clang 19.1.7 の configure/build/CTest は各 50/50 成功（`scripts/verify-env.sh`）。

無改変の Dockerfile によるクリーンビルドは CI で成功している。手元ビルドは、セッションのネットワーク制約のため Dockerfile のコピーを 2 か所だけ変えて実行した。apt の取得先を https にし、proxy CA secret を `mode=0444` で渡した。導入パッケージの指定は同一で、package 数も CI と同じ 234。このとき見つかった「secret の既定権限では apt が CA を読めない」問題は、Dockerfile の secret マウントを `mode=0444` にして修正した。修正後は https 化だけで手元ビルドが通ることを確認した。

```sh
docker pull mirror.gcr.io/library/debian@sha256:a72b4433de1cf7d6bae0c4cee74d0547f58601a643b3375f070c51600d63b6b2
docker tag mirror.gcr.io/library/debian@sha256:a72b4433de1cf7d6bae0c4cee74d0547f58601a643b3375f070c51600d63b6b2 debian:trixie-slim
docker build --network host --build-arg https_proxy="$HTTPS_PROXY" --secret id=proxy_ca,src=/path/to/ca.pem -f Dockerfile.https -t devcontainer-c:audit .devcontainer
docker run --rm -v "$PWD:/workspace" -w /workspace devcontainer-c:audit bash scripts/verify-env.sh
```

### VS Code

Issue #6 の検証項目である補完・デバッグ・保存時整形・静的解析について、2026-11-20 (Asia/Tokyo) に maintainer から VS Code での確認完了の報告を受けた。確認したコミットは報告に含まれていない。

### Trivy 監査

Trivy 0.76.2、DB UpdatedAt `2026-11-19T13:02:29.533007734Z`。

```sh
trivy image --image-src docker --scanners vuln --format json --output trivy.json devcontainer-c:audit
python3 scripts/summarize-vulnerabilities.py trivy.json
```

| 深刻度 | 11-05（package 単位） | 11-20（package 単位） |
| --- | ---: | ---: |
| CRITICAL | 1 | 1 |
| HIGH | 112 | 173 |
| MEDIUM | 506 | 587 |
| LOW | 950 | 975 |
| UNKNOWN | 12 | 53 |
| 合計 | 1581 | 1789 |
| ユニーク ID | 615 | 650 |
| 修正版あり HIGH/CRITICAL | 0 | 0 |

- OS は Debian 13.7、234 package。イメージ内の言語固有ファイルは 0。
- HIGH/CRITICAL は 66 個の CVE に集約される。前回の 50 個から 7 個が外れ、23 個が加わった。
- 修正版のある HIGH/CRITICAL は 0 件で、CI の失敗ゲートも成功した。未修正はゼロではない。
- 「修正版未提供」は Debian security tracker でも確認した（下記「Debian security tracker との照合」）。
- 手元の生 JSON の SHA256 は `608bd1ecf5ab7f58ae2806b390a9a77b0e6cbc0de3a1112eec89ed8f10d437fe`、ローカル image ID は `sha256:89ae52cde3e72c7721052e41bce07a09976f9e7999ed79aa95e0a2a8687c1642`。CI の値はビルドごとに変わる。

前回から外れた CVE:

| CVE | package | 理由 |
| --- | --- | --- |
| [CVE-2026-76844](https://security-tracker.debian.org/tracker/CVE-2026-76844) | zlib1g | 現行 DB では検出なし。Debian tracker の判定は NOT-FOR-US で、実体は webpack-dev-middleware（Node.js）の脆弱性。zlib1g とは無関係で、以前の DB での誤った紐付けが訂正されたとみられる |
| [CVE-2026-98466](https://security-tracker.debian.org/tracker/CVE-2026-98466)、[CVE-2026-98715](https://security-tracker.debian.org/tracker/CVE-2026-98715)、[CVE-2026-98853](https://security-tracker.debian.org/tracker/CVE-2026-98853)、[CVE-2026-99109](https://security-tracker.debian.org/tracker/CVE-2026-99109) | linux-libc-dev | 現行 DB では検出なし |
| [CVE-2025-40025](https://security-tracker.debian.org/tracker/CVE-2025-40025) | linux-libc-dev | 深刻度が LOW に再評価 |
| [CVE-2026-98999](https://security-tracker.debian.org/tracker/CVE-2026-98999) | linux-libc-dev | 深刻度が MEDIUM に再評価 |

新たに加わった 23 個の内訳は Kerberos ライブラリ（libkrb5 系）14、linux-libc-dev 3、git 3、libsqlite3-0 2、libexpat1 1。いずれも監査時点で修正版は未提供。

### Debian security tracker との照合

2026-11-20 (Asia/Tokyo) に security-tracker.debian.org の JSON データ（`/tracker/data/json`）を取得し、66 件の trixie での状態を照合した。

- 66 件すべてが trixie で open（修正版なし）で、Trivy の判定と一致した。
- うち 22 件は Debian Security Team が no-dsa と判定している。個別のセキュリティ更新（DSA）を出さず、ポイントリリースなどで修正する扱い。
  - 20 件は「Minor issue」。CRITICAL の libxml2（CVE-2026-6653）も含む。
  - perl の CVE-2026-9538 は「Minor issue; wait for regressions upstream sorted out」（postponed）。Trivy の fix_deferred と一致する。
  - acl の CVE-2026-54369 は「Will be fixed first in unstable, then point release update」。
- 残り 44 件は open で、Debian の対応方針はまだ記載されていない。

no-dsa の CVE は、security 更新ではなく Debian のポイントリリースで直る見込み。

### 言語依存の監査

リポジトリには npm・pip・Go・Cargo・Conan・vcpkg などの言語パッケージのマニフェストやロックファイルがない。CMake の FetchContent や ExternalProject も使っていない。C/C++ の依存はすべて Debian パッケージとして導入され、Trivy が Debian のセキュリティ情報で検査している。このため、言語依存について OSV-Scanner で検査する対象は現時点でない。OSV-Scanner はこの環境では実行していない（api.osv.dev に到達できない）。言語パッケージマネージャーを導入した時点で OSV-Scanner を CI に追加する。

### 静的解析

初回に記録した cppcheck の既存警告 4 件（`duplInheritedMember` 1、`returnByReference` 3）は学習用コードの API に関わるため、環境更新の範囲外として記録のみとしている。CI の失敗条件には加えていない。

## 残件の扱い

以下は 2026-12-23 時点の HIGH/CRITICAL の一覧（79 個: CRITICAL 3・HIGH 76。amd64 / arm64 共通、すべて修正版なし）。2026-12-17 の一覧（80 個）との差は「2026-12-23 の再評価」に記録した。個別の追跡 Issue や確認期限は設けない。CI の Trivy ゲートは修正版のある HIGH/CRITICAL が出ると失敗するため、CI が失敗したときに再ビルドして対応する。恒久的な除外設定はしていない。

暫定運用: 開発専用・非 root のコンテナで利用し、ホストの秘密情報や本番資格情報をマウントしない。SSH・Git・curl では信頼できるホストにだけ接続する。深刻度は検知元の判定であり、全件がこのサンプルコードから到達可能だと断定しない。

### パッケージ別の影響評価

コンテナ内の依存関係から見た利用経路の評価（2026-11-20 の `apt-cache rdepends --installed` に、2026-12-17 と 2026-12-23 の追加分を加えたもの）。各 CVE の詳細な到達性までは確認していない。

| package（CVE 数） | 利用経路 | 影響と回避策 |
| --- | --- | --- |
| linux-libc-dev（CRITICAL 1・HIGH 32） | build-essential → libc6-dev 経由のカーネルのユーザー空間ヘッダー | イメージ内にカーネル本体はなく、コンテナはホスト（Docker Desktop / WSL の VM、Codespaces、CI ランナー）のカーネルで動く。ホストのカーネルに同じ不具合があれば影響を受け得るため、無影響とは扱わない。対策はホスト側のカーネル更新で、コンテナの再ビルドでは直らない |
| libxml2（CRITICAL 1・HIGH 6） | libllvm19、clang-tools-19、libarchive | 通常の C++ コンパイルでは XML を解析しない。信頼できない XML やアーカイブをこれらのツールに入力しない |
| openssh-client（CRITICAL 1・HIGH 5） | ssh、Git の SSH 接続（利用者が選んだ場合） | 上記「今回追加したパッケージの未修正の検出」。信頼できないホストに SSH で接続しない |
| python3.13（5） | gdb の組み込み Python | 信頼できない Python スクリプトや gdb 拡張を読み込まない |
| libexpat1（5） | cmake、gdb、git、Python の XML 解析 | 信頼できない XML を処理しない |
| util-linux 系（4） | ローカルの基本コマンド | 非 root のコンテナ内で外部入力を受けない |
| libsqlite3-0（6） | Python 標準ライブラリの `sqlite3`（gdb の依存で入る）、liblastlog2-2（ベースイメージ） | 信頼できない DB ファイルを開かない。信頼できない SQL を実行しない |
| Kerberos（libkrb5-3、libgssapi-krb5-2、libk5crypto3、libkrb5support0）（2） | Live Share のエージェント用に明示的に導入。curl / libcurl、git の HTTPS、ssh もリンクする | KDC も Kerberos 認証を受け付けるサービスも入れていない。信頼できるホストにだけ接続する。このコンテナで KDC や Kerberos 認証のサーバーを動かさない |
| glibc（libc6、libc6-dev、libc-bin、libc-dev-bin）（1） | すべてのプロセスと、ビルドした C/C++ プログラム | 該当の文字セット（CP1255 / CP1258）のロケールはイメージにない。これらのロケールを追加して使わない |
| git（3） | ソース管理 | 信頼できないリポジトリを clone・操作しない |
| curl / libcurl（2） | curl、cmake、git | 信頼できないサーバーからの取得を避ける |
| dpkg（1） | パッケージ管理、dpkg-dev（build-essential の依存） | 信頼できない .deb を扱わない |
| perl（1）、ncurses（1）、libsystemd0/libudev1（1）、libacl1（1） | 基本ライブラリ。perl の 1 件は Debian が修正を延期（fix_deferred） | 外部入力を直接受けない |

前回比は 2026-12-17 の一覧との比較。Debian の列は 2026-11-20 の security tracker との照合結果で、それより後に加わった ID は照合していない（未照合）。

| CVE | 深刻度 | package | 状態 | 前回比 | Debian（trixie） |
| --- | --- | --- | --- | --- | --- |
| [CVE-2026-143060](https://security-tracker.debian.org/tracker/CVE-2026-143060) | CRITICAL | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-60002](https://security-tracker.debian.org/tracker/CVE-2026-60002) | CRITICAL | openssh-client | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-6653](https://security-tracker.debian.org/tracker/CVE-2026-6653) | CRITICAL | libxml2 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2013-7445](https://security-tracker.debian.org/tracker/CVE-2013-7445) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2019-19449](https://security-tracker.debian.org/tracker/CVE-2019-19449) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2019-19814](https://security-tracker.debian.org/tracker/CVE-2019-19814) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2021-3847](https://security-tracker.debian.org/tracker/CVE-2021-3847) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2021-3864](https://security-tracker.debian.org/tracker/CVE-2021-3864) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2024-21803](https://security-tracker.debian.org/tracker/CVE-2024-21803) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2024-58015](https://security-tracker.debian.org/tracker/CVE-2024-58015) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2025-69720](https://security-tracker.debian.org/tracker/CVE-2025-69720) | HIGH | libncursesw6, libtinfo6, ncurses-base, ncurses-bin | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-0004](https://security-tracker.debian.org/tracker/CVE-2026-0004) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-105437](https://security-tracker.debian.org/tracker/CVE-2026-105437) | HIGH | git, git-man | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-106553](https://security-tracker.debian.org/tracker/CVE-2026-106553) | HIGH | openssh-client | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-106555](https://security-tracker.debian.org/tracker/CVE-2026-106555) | HIGH | openssh-client | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-106583](https://security-tracker.debian.org/tracker/CVE-2026-106583) | HIGH | openssh-client | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-111760](https://security-tracker.debian.org/tracker/CVE-2026-111760) | HIGH | git, git-man | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-113351](https://security-tracker.debian.org/tracker/CVE-2026-113351) | HIGH | libexpat1 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-114466](https://security-tracker.debian.org/tracker/CVE-2026-114466) | HIGH | git, git-man | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-115506](https://security-tracker.debian.org/tracker/CVE-2026-115506) | HIGH | libexpat1 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-117610](https://security-tracker.debian.org/tracker/CVE-2026-117610) | HIGH | libexpat1 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-118370](https://security-tracker.debian.org/tracker/CVE-2026-118370) | HIGH | libexpat1 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-119373](https://security-tracker.debian.org/tracker/CVE-2026-119373) | HIGH | libsqlite3-0 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-119374](https://security-tracker.debian.org/tracker/CVE-2026-119374) | HIGH | libsqlite3-0 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-119379](https://security-tracker.debian.org/tracker/CVE-2026-119379) | HIGH | libsqlite3-0 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-119586](https://security-tracker.debian.org/tracker/CVE-2026-119586) | HIGH | libsqlite3-0 | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-12064](https://security-tracker.debian.org/tracker/CVE-2026-12064) | HIGH | curl, libcurl3t64-gnutls, libcurl4t64 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-137717](https://security-tracker.debian.org/tracker/CVE-2026-137717) | HIGH | libgssapi-krb5-2, libk5crypto3, libkrb5-3, libkrb5support0 | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-137992](https://security-tracker.debian.org/tracker/CVE-2026-137992) | HIGH | libexpat1 | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-139082](https://security-tracker.debian.org/tracker/CVE-2026-139082) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-139120](https://security-tracker.debian.org/tracker/CVE-2026-139120) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-139706](https://security-tracker.debian.org/tracker/CVE-2026-139706) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-139738](https://security-tracker.debian.org/tracker/CVE-2026-139738) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-139795](https://security-tracker.debian.org/tracker/CVE-2026-139795) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-142930](https://security-tracker.debian.org/tracker/CVE-2026-142930) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-143400](https://security-tracker.debian.org/tracker/CVE-2026-143400) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-144713](https://security-tracker.debian.org/tracker/CVE-2026-144713) | HIGH | libgssapi-krb5-2, libk5crypto3, libkrb5-3, libkrb5support0 | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-145989](https://security-tracker.debian.org/tracker/CVE-2026-145989) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146023](https://security-tracker.debian.org/tracker/CVE-2026-146023) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146025](https://security-tracker.debian.org/tracker/CVE-2026-146025) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146101](https://security-tracker.debian.org/tracker/CVE-2026-146101) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146115](https://security-tracker.debian.org/tracker/CVE-2026-146115) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146151](https://security-tracker.debian.org/tracker/CVE-2026-146151) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146163](https://security-tracker.debian.org/tracker/CVE-2026-146163) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146167](https://security-tracker.debian.org/tracker/CVE-2026-146167) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146212](https://security-tracker.debian.org/tracker/CVE-2026-146212) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146214](https://security-tracker.debian.org/tracker/CVE-2026-146214) | HIGH | linux-libc-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-146838](https://security-tracker.debian.org/tracker/CVE-2026-146838) | HIGH | libc-bin, libc-dev-bin, libc6, libc6-dev | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-15308](https://security-tracker.debian.org/tracker/CVE-2026-15308) | HIGH | libpython3.13, libpython3.13-minimal, libpython3.13-stdlib, python3.13, python3.13-minimal | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-154739](https://security-tracker.debian.org/tracker/CVE-2026-154739) | HIGH | libsqlite3-0 | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-154740](https://security-tracker.debian.org/tracker/CVE-2026-154740) | HIGH | libsqlite3-0 | 修正版未提供 | 新規 | 未照合 |
| [CVE-2026-16742](https://security-tracker.debian.org/tracker/CVE-2026-16742) | HIGH | libsystemd0, libudev1 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-19445](https://security-tracker.debian.org/tracker/CVE-2026-19445) | HIGH | libpython3.13, libpython3.13-minimal, libpython3.13-stdlib, python3.13, python3.13-minimal | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-19553](https://security-tracker.debian.org/tracker/CVE-2026-19553) | HIGH | libpython3.13, libpython3.13-minimal, libpython3.13-stdlib, python3.13, python3.13-minimal | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-23102](https://security-tracker.debian.org/tracker/CVE-2026-23102) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-31568](https://security-tracker.debian.org/tracker/CVE-2026-31568) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-46279](https://security-tracker.debian.org/tracker/CVE-2026-46279) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-54369](https://security-tracker.debian.org/tracker/CVE-2026-54369) | HIGH | libacl1 | 修正版未提供 | 継続 | open（no-dsa: point release で修正予定）（11-20 照合） |
| [CVE-2026-59999](https://security-tracker.debian.org/tracker/CVE-2026-59999) | HIGH | openssh-client | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-60000](https://security-tracker.debian.org/tracker/CVE-2026-60000) | HIGH | openssh-client | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-72042](https://security-tracker.debian.org/tracker/CVE-2026-72042) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-7210](https://security-tracker.debian.org/tracker/CVE-2026-7210) | HIGH | libpython3.13, libpython3.13-minimal, libpython3.13-stdlib, python3.13, python3.13-minimal | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-74860](https://security-tracker.debian.org/tracker/CVE-2026-74860) | HIGH | libxml2 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-76642](https://security-tracker.debian.org/tracker/CVE-2026-76642) | HIGH | bsdutils, libblkid1, liblastlog2-2, libmount1, libsmartcols1, libuuid1, login, mount, util-linux | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-78408](https://security-tracker.debian.org/tracker/CVE-2026-78408) | HIGH | bsdutils, libblkid1, liblastlog2-2, libmount1, libsmartcols1, libuuid1, login, mount, util-linux | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-78409](https://security-tracker.debian.org/tracker/CVE-2026-78409) | HIGH | bsdutils, libblkid1, liblastlog2-2, libmount1, libsmartcols1, libuuid1, login, mount, util-linux | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-78410](https://security-tracker.debian.org/tracker/CVE-2026-78410) | HIGH | bsdutils, libblkid1, liblastlog2-2, libmount1, libsmartcols1, libuuid1, login, mount, util-linux | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-82049](https://security-tracker.debian.org/tracker/CVE-2026-82049) | HIGH | libpython3.13, libpython3.13-minimal, libpython3.13-stdlib, python3.13, python3.13-minimal | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-8458](https://security-tracker.debian.org/tracker/CVE-2026-8458) | HIGH | curl, libcurl3t64-gnutls, libcurl4t64 | 修正版未提供 | 継続 | open（no-dsa: minor）（11-20 照合） |
| [CVE-2026-86138](https://security-tracker.debian.org/tracker/CVE-2026-86138) | HIGH | libxml2 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-86140](https://security-tracker.debian.org/tracker/CVE-2026-86140) | HIGH | libxml2 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-86142](https://security-tracker.debian.org/tracker/CVE-2026-86142) | HIGH | libxml2 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-86143](https://security-tracker.debian.org/tracker/CVE-2026-86143) | HIGH | libxml2 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-86144](https://security-tracker.debian.org/tracker/CVE-2026-86144) | HIGH | libxml2 | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-89675](https://security-tracker.debian.org/tracker/CVE-2026-89675) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-90315](https://security-tracker.debian.org/tracker/CVE-2026-90315) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |
| [CVE-2026-91094](https://security-tracker.debian.org/tracker/CVE-2026-91094) | HIGH | dpkg, dpkg-dev, libdpkg-perl | 修正版未提供 | 継続 | 未照合 |
| [CVE-2026-9538](https://security-tracker.debian.org/tracker/CVE-2026-9538) | HIGH | libperl5.40, perl, perl-base, perl-modules-5.40 | Debian が修正を延期 (fix_deferred) | 継続 | open（no-dsa: postponed）（11-20 照合） |
| [CVE-2026-98118](https://security-tracker.debian.org/tracker/CVE-2026-98118) | HIGH | linux-libc-dev | 修正版未提供 | 継続 | open（11-20 照合） |

## 初回監査の記録（2026-11-05）

調査日: 2026-11-05 (Asia/Tokyo)。

### 実行結果

- クリーンビルド成功。最終ローカル image ID: `sha256:7644ba54e40ac298cd16a77b7b346a0826b60955477cafe2ed7d64309fb604b0`。未公開のローカルイメージのため registry digest はない。
- GCC 14.2.0 / Clang 19.1.7 の configure/build/CTest は各 50/50 成功。C++20 を維持。
- CMake 3.31.6、cppcheck 2.17.1、GoogleTest Debian package 1.16.0-1、Boost 1.83、OpenSSL 3.5.7 系。
- JSON/bash/YAML 構文、推奨拡張一覧の一致、actionlint、git diff --check を確認。レビュー修正後も両コンパイラ各50件と README の FizzBuzz / Factory 選択各4件が成功し、0件マッチ時の CTest 失敗を確認。
- `cppcheck --enable=warning,performance,portability --error-exitcode=1 --std=c++20 --suppress=missingIncludeSystem -Isrc src` は exit 1。既存の学習コードに `duplInheritedMember` 1件（ProfessorEH::setAge）、`returnByReference` 3件（getName/getSchool/getSubject）。

### Trivy 監査

Trivy 0.76.2、DB UpdatedAt `2026-11-05T13:09:41.435406326Z`。`trivy image --image-src docker --scanners vuln --skip-db-update --cache-dir /tmp/c-trivy-cache --format json --output /tmp/c-review-trivy.json devcontainer-c:review7` を実行。OS Debian 13.7、234 package、言語固有ファイル 0。生 JSON の SHA256 `879904c0846827d7fc7b8831b7365f905d583c3512c45d3190783bb08abd3955`。

初回の全 Boost モジュールからヘッダー package への変更時は HIGH 134 → 113、CRITICAL 2 → 1 となり、不要な OpenSSH client の CVE-2026-60002 を除去した。レビューで未使用の LLDB を外した最終像は 234 package（239 → 234）、HIGH 112、CRITICAL 1。GDB が libpython3.13 に依存するため、LLDB 除去で Python 関連 CVE 全件を除去できるわけではない。残存 CRITICAL の libxml2 は LLVM 系依存に含まれ、調査時の Debian/Trivy に修正版がない。
