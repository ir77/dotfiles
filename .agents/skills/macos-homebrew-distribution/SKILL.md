---
name: macos-homebrew-distribution
description: >-
  private リポジトリで開発する macOS アプリを、配布専用の Public リポジトリ（GitHub Releases + Homebrew Tap 兼用）へ
  安全に自動配信する共通手順とテンプレート。配布設計・release.yml 作成・Homebrew Cask 更新・
  未公証アプリ（Gatekeeper）の扱い方を決めるときに読み込む。
---

# macOS アプリ Homebrew 配布共通手順 (macos-homebrew-distribution)

private な開発リポジトリのソースコード・コミット履歴・個人情報を非公開のまま保ちつつ、他の Mac ユーザーへ安全にバイナリを配信・更新するための共通設計です。

## 1. 全体構成（1 リポジトリ兼用）

```mermaid
flowchart LR
    Priv["private リポジトリ<br/>&lt;owner&gt;/&lt;AppName&gt;"]
    CI["GitHub Actions<br/>(permissions: contents: read)"]
    Pub["Public 配布リポジトリ<br/>&lt;owner&gt;/homebrew-&lt;app&gt;"]
    Rel["GitHub Releases<br/>(不変タグ vX.Y.Z)"]
    Cask["Casks/&lt;app&gt;.rb<br/>(自動更新)"]
    User["利用者 Mac<br/>(brew tap / trust / install)"]

    Priv --> CI
    CI -->|"HOMEBREW_TAP_TOKEN"| Rel
    CI -->|"一時 extraheader push"| Cask
    Rel --> Pub
    Cask --> Pub
    Pub --> User
```

- **なぜ 1 リポジトリで兼ねるか**: 配布用リポジトリに Releases と `Casks/<app>.rb` の両方を置けば、Homebrew 利用者も DMG 手動ダウンロード利用者も 1 つの URL に集約でき、管理が最小で済みます。

---

## 2. 標準デフォルト方針（特記がない限りこれを適用）

別アプリでも同じ運用で揃えるため、プロンプトに個別指定がない限り以下を既定値として進め、再確認の質問を最小限にします。

| 項目 | 標準デフォルト |
| :--- | :--- |
| **配布先 & private 側の扱い** | `<owner>/homebrew-<app>`（Public）へ一本化。private 側にはリリースを作らず、`permissions` は `contents: read` のみにする。 |
| **署名・公証 / Gatekeeper** | 未公証のまま、`Casks/<app>.rb` に `postflight_steps` で `com.apple.quarantine` を自動解除する（※公証導入後は `postflight_steps` を外し、手動解除にしたい場合のみ `caveats` に差し替える）。 |
| **Actions Secret 名** | `HOMEBREW_TAP_TOKEN`（Fine-grained PAT、対象リポのみ `Contents: Read and write`）。 |
| **既存 CI 設定の維持** | 既存の `.github/workflows/release.yml` にあるビルド・テスト設定（ランナー・タイムアウト・SHA ピン留め・テストフラグ等）を維持する。 |
| **初回プッシュ先** | 配布リポジトリと `HOMEBREW_TAP_TOKEN` が未設定の間は `main` ではなく作業ブランチへ `commit` & `push` して停止し、セットアップ手順を案内する。 |

### 既存リポジトリから自動で読み取る項目

ユーザーに尋ねる前に、エージェントがリポジトリを調べて埋めます。

- **Bundle ID / 最小 macOS**: `*.xcodeproj/project.pbxproj` の `PRODUCT_BUNDLE_IDENTIFIER` と `MACOSX_DEPLOYMENT_TARGET`（例: `14.0` → `:sonoma`）
- **`zap trash:` 対象**: `UserDefaults`（`~/Library/Preferences/<bundle-id>.plist`）に加え、`Application Support` / SwiftData DB / メディア保存先をソースコードから検索して漏れなく含める
- **`desc`**: 80 文字以内・プラットフォーム名（`"macOS"` 等）を含めない簡潔な英語説明

---

## 3. 最新 Homebrew & セキュリティの鉄則（落とし穴）

| 分野 | 落とし穴 | 正しいやり方 |
| :--- | :--- | :--- |
| **Homebrew Tap 信頼** | サードパーティ Tap からの初回 `brew install --cask` が `untrusted tap` で拒否される | 案内手順に `brew trust <owner>/<app>`（単体なら `brew trust --cask <owner>/<app>/<cask>`）を必ず入れる |
| **Homebrew OS 指定** | `depends_on macos: ">= :sonoma"` は非推奨警告が出る | `depends_on macos: :sonoma` のようにシンボル単独で書く |
| **Homebrew 後処理** | `postflight do ... end` は非推奨警告が出る | `postflight_steps do run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/<App>.app"], must_succeed: false end` を使う |
| **既存アプリの移行** | 手動配置や `make run` 済みの `/Applications/<App>.app` があると `Error: It seems there is already an App` で止まる | 移行時は `brew install --cask --force <cask>` を案内する |
| **不変タグ** | 同一バージョンを再公開すると旧 Cask と SHA-256 不一致や 404 になる | `gh release view` で既存リリースがあれば上書きせず fail-closed で停止し、`release not found` / `HTTP 404` 以外のエラーも停止する |
| **PAT 権限・永続化** | `actions/checkout` はデフォルトでトークンを `.git/config` に保存する | private 側の `permissions` は `contents: read` に縮小し、全 `actions/checkout` で `persist-credentials: false` を設定。`git push` 時だけ `GIT_CONFIG_COUNT=1` / `extraheader` で一時的に渡す（多層防御として base64 値に `::add-mask::` を足してもよい） |
| **ブランチ / プレリリース** | 作業ブランチの `workflow_dispatch` や `v1.0.0-beta.1` が本番 Cask を上書きする | 公開・Cask 更新は `refs/heads/main` と `refs/tags/v*` に限定。`-` を含むバージョンは `--prerelease` にして Cask 更新をスキップする |
| **private 情報の漏洩** | `--generate-notes` や `github.repository` / コミット履歴をそのまま公開ノートに入れると非公開情報が漏れる | `--generate-notes` は使わず、`${RUNNER_TEMP}/release_notes.md` に公開用の固定書式（バージョン・要件・Homebrew 手順・DMG 手動注記・権限案内）を書き出す |
| **式インジェクション** | `${{ ... }}` の `run:` 直展開や未検証のバージョン文字列の埋め込み | 必ず `env:` 経由で渡し、`APP_VER` と `DMG_SHA256` を `$GITHUB_OUTPUT` 書き込み前・公開前・Cask 生成前で正規表現検証する |
| **空リポジトリ初期状態** | 0 コミットのリポジトリでは `checkout` と `git push` が失敗する | 配布リポジトリ作成時に必ず「Add a README file」をチェックする |

---

## 4. ユーザー側セットアップ手順（初回のみ）

1. **配布用 Public リポジトリを作成**
   - リポジトリ名: `<owner>/homebrew-<app>`（**Public**）
   - **「Add a README file」にチェック**を入れて作成する。
2. **Fine-grained PAT を発行**
   - GitHub → Settings → Developer settings → Personal access tokens → Fine-grained tokens
   - Token name 例: `<app>-homebrew-tap-release`
   - Repository access: `Only select repositories` → `<owner>/homebrew-<app>` のみ選択
   - Permissions: Repository permissions の `Contents` を **Read and write** に設定
3. **Actions Secret に登録**
   - **private リポジトリ** → Settings → Secrets and variables → Actions → **Repository secrets**（Environment secrets ではない）
   - Name: `HOMEBREW_TAP_TOKEN` / Secret: 2 で発行した PAT
4. **マージして初回リリース & 実機確認**
   - 変更を `main` へマージして GitHub Actions 完了を確認後、Mac で以下を実行する：
     ```bash
     brew tap <owner>/<app>
     brew trust <owner>/<app>
     brew install --cask <app>
     # 既に手動配置の .app がある場合のみ --force を追加
     ```

---

## 5. 配布用リポジトリのミニマル `README.md` 構成

配布用リポジトリ（`<owner>/homebrew-<app>`）の `README.md` は、以下の 3 要素だけに絞ります（要望がない限り他のセクションは足しません）。

1. **概要**（1〜2 文 + 本リポジトリが Releases / Homebrew Tap 専用である旨）
2. **主な特徴**（3〜4 行の箇条書き）
3. **インストール & アップデート**（`brew tap` → `brew trust` → `brew install --cask` / `brew upgrade --cask`、および既存 `.app` がある場合の `--force` 置き換え注記 1 行）

---

## 6. テンプレート（`references/`）

新規アプリへ導入するときは、以下のテンプレートをベースに `<OWNER>` / `<APP_NAME>` / `<APP_SLUG>` / `<BUNDLE_ID>` / `<MIN_MACOS>` を置き換えて使います。

- GitHub Actions ワークフロー雛形: [release-workflow-template.yml](references/release-workflow-template.yml)
- Homebrew Cask 単体雛形: [cask-template.rb](references/cask-template.rb)
