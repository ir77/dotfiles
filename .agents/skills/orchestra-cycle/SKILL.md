---
name: orchestra-cycle
description: >-
  自律型マルチエージェント開発サイクル（Phase 0〜6: 同期 → grill-me 要件深掘り →
  Implementer を 1 タスクずつ順次委譲 → Tier 別並列レビュー最大 3 回 → 最終検証・報告停止 →
  振り返り）の手順とサブエージェント起動プロンプト雛形。実装・レビュー・振り返りを開始するときに読み込む。
---

# 自律型マルチエージェント開発サイクル (orchestra-cycle)

全リポジトリ共通の 6-Phase 開発サイクルと、サブエージェントの運用手順です。
- 開発スタンス・設計原則: **`dev-principles`**
- レビュー Tier・共通観点・判定形式・振り返り形式: [references/review-protocol.md](./references/review-protocol.md)
- リポジトリ固有の検証コマンド・Git 運用・安全制約・固有レビュー観点: 各リポジトリの `AGENTS.md` と `docs/REVIEW_AGENTS.md`（こちらを優先）

## 1. 役割と必ず守るルール

| 役割 | 主な仕事 | ファイル編集 | 動かし方 | 主な禁止事項 |
| :--- | :--- | :--- | :--- | :--- |
| **Orchestrator**（親） | 進行管理・合否判定・人間への報告 | `docs/TASKS.md` 等のみ | 1 名 | コードの直接編集、自己レビュー、承認なしの次タスク進行 |
| **Implementer**（実装） | TDD での実装・テスト・lint 確認 | 可 | 1 タスクずつ順番に | 依頼範囲外の変更 |
| **Reviewers**（検査） | 厳しい目線での欠陥チェック | 不可（読み取り専用） | Tier に応じて並列 | コードの直接修正 |

### 補足・厳守事項

- **Orchestrator の編集境界**: 直接編集できるのは `docs/TASKS.md` の起票・ステータス更新のみ（リポジトリが許可する場合のみ、完了時の `docs/CHANGELOG.md` 定型追記も可）。コード・テスト・設定・その他ドキュメントの編集は、必ず Implementer へ 1 タスクずつ渡す。
- **自己レビュー禁止**: Implementer の完了報告だけで合格にせず、独立した読み取り専用レビュアーの並列レビューで全件 `STATUS: PASS`（最大 **3 ラウンド**）を確認する。
- **完了報告後の即時停止**: 完了報告を出したらすぐ停止し、明示的な承認なく次タスクへ進まない。
- **ルール改定の承認義務**: `AGENTS.md` やルール文書を無断で書き換えない。必ず差分・理由・期待効果を示し、人間の明示的な承認後に反映する。
- **Implementer の進め方**: 同じワークスペースでの競合を防ぐため、1 タスクずつ順番に渡す。`dev-principles` に従い TDD（Red → Green → Refactor）・減算の考え方で実装し、リポジトリ指定のフォーマット・検証（標準: `make format` および `make lint-test`）がすべて通ったことを確認して報告する。
- **タスク単位の新規起動**: 履歴の肥大化と過去バイアスを防ぐため、新しいタスクごとに新規サブエージェントを起動する（同じタスク内の差し戻し修正のみ、既存の Implementer を再利用してよい）。

## 2. 開発サイクル (Phase 0〜6)

```mermaid
flowchart LR
    P0["Phase 0: 同期"] --> P1["Phase 1: 要件深掘り"]
    P1 --> P2["Phase 2: 実装 (1件ずつ)"]
    P2 --> P3["Phase 3: 並列レビュー"]
    P3 --> P4{"Phase 4: 合否判定"}
    P4 -->|"HIGH あり (3回以内)"| P2
    P4 -->|"3回で未解決"| ESC["人間へ相談"]
    P4 -->|"全件 PASS"| P5["Phase 5: 最終検証・報告して停止"]
    P5 --> P6["Phase 6: 振り返り"]
```

0. **Phase 0（同期）**: 追跡ブランチがあれば `git pull --ff-only` で最新にし、`docs/TASKS.md` で現状と残タスクを確認する。
1. **Phase 1（要件深掘り）**: 明らかな小修正を除き、**`grill-me`** で設計分岐・境界条件・受け入れ条件・レビュー Tier（1〜3）を人間と合意し、タスク管理文書を更新する。リポジトリ固有の事前検証（例: 実機での動作確認）があればここで行う。
2. **Phase 2（実装の委譲）**: Implementer へ 1 タスクずつ渡す。TDD・減算の考え方・`dev-principles` に沿って最小限の実装を行い、検証コマンドがすべて通ることを確認させる。
3. **Phase 3（並列レビュー）**: [references/review-protocol.md](./references/review-protocol.md) とリポジトリ固有の `docs/REVIEW_AGENTS.md` に従い、Tier に応じた読み取り専用レビュアーを並列起動する。
4. **Phase 4（合否判定）**:
   - 全件 `STATUS: PASS`（`[HIGH]` 0 件）なら Phase 5 へ進む。
   - `[HIGH]` が 1 件以上（`STATUS: ACTION REQUIRED`）なら Implementer へ差し戻す（最大 **3 ラウンド**。収まらない場合はトレードオフを整理して人間へ相談する）。
   - `[MEDIUM]` / `[LOW]` は Orchestrator が妥当性・コスト・範囲で採否を判断し、見送った場合は理由を完了報告に添える。
5. **Phase 5（最終検証・更新・報告して停止）**: リポジトリの `AGENTS.md` で指定された最終検証（テスト・カバレッジ・実機起動など）と Git 運用に従って、タスク管理文書を更新・コミットし、以下の **4 項目**を報告して**すぐ停止**する。
   1. 変更の要約（共通化・削除した箇所の明示を含む）
   2. 動作確認チェックリスト（コード変更時）
   3. レビューのラウンド数・結果（見送った `[MEDIUM]` / `[LOW]` の理由を含む）
   4. 当初方針からの変更点（あれば）
6. **Phase 6（振り返り）**: タスク完了後、および人間確認で指摘・手戻り・新しい知見が出たときに行う。改善案があれば [references/review-protocol.md](./references/review-protocol.md) §4 の形式で提示し、明示的な承認を得てから反映する。なければ完了報告に「振り返り結果：ルール・設計上の改善提案なし」と添える。

## 3. サブエージェント起動プロンプト雛形

### 3.1 Implementer（書き込み可・1 タスクずつ順番に委譲）

```text
あなたは本プロジェクトの implementer です（現在のリポジトリルートで作業すること）。

【今回のタスク】
<要件・受け入れ条件、またはレビュー指摘一覧を貼る>

【遵守事項】
1. 最初に `AGENTS.md`、`docs/TASKS.md`、およびリポジトリの技術規律書を確認する。
2. 共通スキル `dev-principles` に従い、TDD（Red → Green → Refactor）・不要コードの削減・範囲厳守で実装する。
3. 完了前にリポジトリ指定のフォーマット・検証（標準: `make format` および `make lint-test`）がすべて通ることを確認し、変更ファイル一覧・削除/共通化した内容・検証結果を報告する。
```

### 3.2 Reviewer（読み取り専用・並列起動）

選んだ `<reviewer-name>`（`code-security-reviewer` / `spec-ux-docs-reviewer` / `security-reviewer`）ごとに並列起動する。

```text
あなたは本プロジェクトの <reviewer-name>（厳しい目線のレビュアー、読み取り専用）です。

【レビュー対象】
<対象ファイル、git diff の範囲、受け入れ条件>

【観点・出力形式】
共通スキル `orchestra-cycle` の `references/review-protocol.md` に加え、リポジトリの `AGENTS.md` と `docs/REVIEW_AGENTS.md` にある `<reviewer-name>` の固有観点・判定フォーマット（`STATUS: PASS | ACTION REQUIRED`、`[HIGH]` / `[MEDIUM]` / `[LOW]`）に従って出力すること。
```

> ツール読み替え補足: ユーザー確認は各環境の質問ツール（またはテキスト質問）、サブエージェント起動は各環境の委譲機能（`invoke_subagent` / Task / サブエージェント機能など）を使う。
