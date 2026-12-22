---
name: macos-swift-app
description: >-
  macOS 向け Non-Sandboxed Swift 6（SwiftUI + AppKit）常駐アプリの共通実装規約。
  @MainActor / Sendable DTO、LSUIElement・yieldActivation など macOS 固有の落とし穴、
  TCC 署名固定、DI パターン、Swift Testing 方針を定める。Swift コードの設計・実装・レビュー時に読み込む。
---

# macOS Swift 6 常駐アプリ共通規約 (macos-swift-app)

## 1. Swift 6 の並行処理と DTO 境界

```mermaid
flowchart LR
    Main["@MainActor: UI / AppKit / AX / 監視"]
    DTO["Sendable な値型 DTO (書き換え不可)"]
    BG["nonisolated / バックグラウンド: 純粋計算 / 重い I/O / 画像変換"]

    Main -->|"非 Sendable を変換して渡す"| DTO --> BG
    BG -->|"結果を返す"| Main
```

- **UI / OS 連携層の `@MainActor` 隔離**: AppKit / AX / 監視サービスなどのクラスは `@MainActor` に隔離する。
- **`Sendable` DTO 境界**: 非 `Sendable` なオブジェクト（`AXUIElement`, `@Model` など）をアクター境界の外へそのまま渡さず、書き換え不可の値型 `Sendable` DTO に変換する。
- **メインスレッドを止めない**: 純粋計算は `nonisolated` 関数へ、重い I/O や画像変換はバックグラウンドへ逃がし、画面の描画や応答性を落とさない。

## 2. SwiftUI と AppKit 統合の落とし穴（macOS 固有）

| 落とし穴 | 起きる問題 | 正しいやり方 |
| :--- | :--- | :--- |
| `struct App` の `init()` で `@State` に代入 | 初期化時に値が破棄される | 常駐サービスは参照型の `AppDelegate` に持つ |
| `LSUIElement = YES` でウィンドウを表示 | メニューバー常駐アプリでは、ウィンドウやモーダルが他アプリの裏に隠れる | `NSApp.activate()` と前面化を併用する（再表示時の無条件 `center()` は避ける） |
| macOS 14+ で他アプリへフォーカスを返す | フォーカスがうまく戻らない | `NSApp.yieldActivation(to:)` と `runningApp.activate()` を併用する |
| 複雑な SwiftUI `body` を 1 つに書く | コンパイル時の型推論が遅くなる | Sub-view に小さく分割し、必要なら型注釈を明示する |
| 新規の状態クラスに `ObservableObject` / `@Published` を使う | 不要な再描画が増え、`@Observable` と混在する | 新規コードは `@Observable` と `@State`（共有時は `@Environment`）を使う |
| `onAppear` 内で手動 `Task { ... }` を起動する | View 破棄時にキャンセルされず、リークや意図しない更新が起きる | View のライフサイクルに連動する `.task` 修飾子を使う |

## 3. Non-Sandboxed / TCC 署名と DI パターン

- **TCC 署名固定**: Non-Sandboxed / Developer ID 署名を前提とし、`OTHER_CODE_SIGN_FLAGS` に Designated Requirement（アプリ識別子の固定）を設定して、ビルドのたびに権限が外れるのを防ぐ。
- **テストしやすい DI**: `UserDefaults`・OS 権限・アラート・システムサービスは、プロトコルまたはクロージャ DI で差し替え可能にする。
- **`@Observable` の注意**: `UserDefaults`・クロージャ・通知トークン・タイマーなどの内部メンバには `@ObservationIgnored` を付ける。

## 4. Swift Testing 方針

- `import Testing`（`@Suite`, `@Test`, `#expect`, `#require`）を使う（XCTest は使わない）。
- シングルトンや `NSPasteboard` など共有状態を扱うスイートには `.serialized` を付ける。
- 境界値や複数パターンは手動ループではなく `arguments:` でパラメータ化する。
- 一時ディレクトリや分離した `UserDefaults` などは、`defer` で必ず後片付けする。
