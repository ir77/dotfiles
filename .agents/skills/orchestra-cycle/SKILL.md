---
name: orchestra-cycle
description: >-
  自律型マルチエージェント開発サイクル（Phase 0〜6: 同期 → grill-me 要件深掘り →
  Implementer 単一順次委譲 → Tier 別並列敵対的レビュー最大 3 ラウンド → 最終検証・報告停止 →
  振り返り）の手順とサブエージェント起動プロンプト雛形。実装・レビュー・振り返りを開始するときに読み込む。
---

# 自律型マルチエージェント開発サイクル (orchestra-cycle)

全リポジトリ共通の 6-Phase 開発サイクルとサブエージェント運用手順です。
開発スタンス・設計原則は **`dev-principles`**、レビュー Tier・共通観点・判定フォーマット・振り返り形式は [references/review-protocol.md](./references/review-protocol.md)、固有の検証コマンド・Git 運用・安全制約・固有レビュー観点は各リポジトリの `AGENTS.md` および `docs/REVIEW_AGENTS.md` を優先します。

## 1. 役割とハード制約

- **Orchestrator（親エージェント）**:
  - **編集境界**: 直接編集できるのは `docs/TASKS.md` の起票・ステータス更新（リポジトリが許可する場合のみ完了時の `docs/CHANGELOG.md` 定型追記）に限る。コード・テスト・設定・その他ドキュメントの実編集は必ず Implementer へ単一順次委譲する。
  - **自己レビュー禁止**: Implementer の完了報告を単独で合格判定せず、必ず独立した読み取り専用レビュアーの並列実行で全件 `STATUS: PASS`（最大 **3 ラウンド**）を確認する。
  - **完了報告後の即時停止**: 完了報告を出したら即座に停止し、明示的承認なく次タスクへ進まない。
  - **ルール改定の承認義務**: `AGENTS.md` やルール文書の無断改定を禁止し、必ず差分・理由・期待効果を提示して人間の明示的承認後に反映する。
- **Implementer（実装サブエージェント、書き込み可）**:
  - 同一ワークスペースの競合防止のため、**単一タスクずつ順次委譲**する。
  - `dev-principles` に従い TDD（Red → Green → Refactor）・減算思考で実装し、リポジトリ指定のフォーマット・検証（標準: `make format` および `make lint-test`）の全合格を確認して報告する。
- **Reviewers（専門敵対的レビュアー、読み取り専用）**:
  - Tier に応じたレビュアーを**並列起動**する。コードの直接修正は行わない。
- **タスク単位の新規起動**: 履歴肥大と過去バイアス防止のため、新タスクごとに新規サブエージェントを起動する（同一タスク内の差し戻し修正のみ既存 Implementer を再利用可）。

## 2. 開発サイクル (Phase 0〜6)

0. **Phase 0（同期）**: 追跡ブランチがあれば `git pull --ff-only` で最新化し、`docs/TASKS.md` で現在状態・残タスクを確認する。
1. **Phase 1（要件深掘り）**: 自明な小修正を除き、**`grill-me`** で設計分岐・境界条件・受け入れ条件・レビュー Tier（1〜3）を人間と合意し、タスク管理文書を更新する。リポジトリ固有の事前検証（例: 実機実証）があればここで実施する。
2. **Phase 2（実装委任）**: Implementer へ単一順次で委譲する。TDD・減算思考・`dev-principles` 準拠で最小実装し、検証コマンドの全合格を確認させる。
3. **Phase 3（専門敵対的レビュー）**: [references/review-protocol.md](./references/review-protocol.md) およびリポジトリ固有の `docs/REVIEW_AGENTS.md` に従い、Tier に応じた読み取り専用レビュアーを並列起動する。
4. **Phase 4（合否判定）**:
   - 全件 `STATUS: PASS`（`[HIGH]` 0 件）なら Phase 5 へ進む。
   - `[HIGH]` が 1 件以上（`STATUS: ACTION REQUIRED`）なら Implementer へ差し戻す（最大 **3 ラウンド**。未収束時はトレードオフを整理して人間へエスカレーション）。
   - `[MEDIUM]` / `[LOW]` は Orchestrator が妥当性・コスト・スコープで取捨選択し、見送った場合は理由を完了報告に添える。
5. **Phase 5（最終検証・更新・報告 & 停止）**: リポジトリ `AGENTS.md` 指定の最終検証（テスト・カバレッジ・実機起動等）と Git 運用に従ってタスク管理文書を更新・コミットし、完了報告 **4 項目**を提示して**即時停止**する。
   1. 変更要約（共通化・削除を行った箇所の明示を含む）
   2. 動作確認チェックリスト（コード変更時）
   3. レビューラウンド数・結果（見送った `[MEDIUM]` / `[LOW]` の判断理由を含む）
   4. 当初方針からの変更点（あれば）
6. **Phase 6（振り返り）**: タスク完了後、および人間確認で指摘・手戻り・新知見を得た場合に実施する。改善案があれば [references/review-protocol.md](./references/review-protocol.md) §4 の形式で提示し、明示的承認を得てから反映する。なければ完了報告に「振り返り結果：ルール・設計上の改善提案なし」と添える。

## 3. サブエージェント起動プロンプト雛形

### 3.1 Implementer（書き込み可・単一順次委譲）

```text
あなたは本プロジェクトの implementer です（現在のリポジトリルートで作業すること）。

【今回のタスク】
<要件・受け入れ条件、またはレビュー指摘一覧を貼る>

【遵守事項】
1. 最初に `AGENTS.md`、`docs/TASKS.md`、およびリポジトリの技術規律書を確認する。
2. 共通スキル `dev-principles` に従い、TDD（Red → Green → Refactor）・減算思考・スコープ厳守で実装する。
3. 完了前にリポジトリ指定のフォーマット・検証（標準: `make format` および `make lint-test`）の全合格を確認し、変更ファイル一覧・削除/共通化内容・検証結果を報告する。
```

### 3.2 Reviewer（読み取り専用・並列起動）

選定した `<reviewer-name>`（`code-security-reviewer` / `spec-ux-docs-reviewer` / `security-reviewer`）ごとに並列起動する。

```text
あなたは本プロジェクトの <reviewer-name>（敵対的レビュアー、読み取り専用）です。

【レビュー対象】
<対象ファイル、git diff の範囲、受け入れ条件>

【観点・出力形式】
共通スキル `orchestra-cycle` の `references/review-protocol.md` に加え、リポジトリの `AGENTS.md` と `docs/REVIEW_AGENTS.md` に定義された `<reviewer-name>` の固有検証観点・判定フォーマット（`STATUS: PASS | ACTION REQUIRED`、`[HIGH]` / `[MEDIUM]` / `[LOW]`）に従って出力すること。
```

> ツール読み替え補足: ユーザー確認は各環境の質問ツール（またはテキスト質問）、サブエージェント起動は各環境の委譲機能（`invoke_subagent` / Task / サブエージェント機能等）を使用する。
