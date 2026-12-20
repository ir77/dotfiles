---
name: macos-swift-app
description: >-
  macOS 向け Non-Sandboxed Swift 6（SwiftUI + AppKit）常駐アプリの共通実装規約。
  @MainActor / Sendable DTO、LSUIElement・yieldActivation 等の macOS 固有の落とし穴、
  TCC 署名固定、DI パターン、Swift Testing 方針を定める。Swift コードの設計・実装・レビュー時に読み込む。
---

# macOS Swift 6 常駐アプリ共通規約 (macos-swift-app)

## 1. Swift 6 並行性・DTO 境界
- **UI / OS 連携層の `@MainActor` 隔離**: AppKit / AX / 監視サービス等のクラスは `@MainActor` に隔離する。
- **Sendable DTO 境界**: 非 `Sendable` オブジェクト（`AXUIElement`, `@Model` 等）をアクター境界へ流さず、イミュータブルな値型 `Sendable` DTO へ変換する。
- **メインスレッド負荷抑止**: 純粋計算は `nonisolated` 関数へ、重い I/O・画像変換等はバックグラウンドへ逃がし描画・応答性を阻害しない。

## 2. SwiftUI & AppKit 統合の落とし穴（macOS 固有）
- **`struct App` 内 `@State` の罠**: `App.init()` で `@State` に代入すると初期化時に破棄される。常駐サービスは参照型 `AppDelegate` に保持する。
- **`LSUIElement = YES` 下の前面化**: メニューバー常駐アプリではウィンドウ・モーダルが背面に潜るため `NSApp.activate()` と前面化を併用する（再表示時の無条件 `center()` は避ける）。
- **macOS 14+ 協調的アクティベーション**: 他アプリへフォーカスを返す際は `NSApp.yieldActivation(to:)` と `runningApp.activate()` を併用する。
- **型推論パフォーマンス**: 複雑な SwiftUI `body` は Sub-view へ小さく分割し、必要に応じ型注釈を明示する。

## 3. Non-Sandboxed / TCC 署名・DI パターン
- **TCC 署名固定**: Non-Sandboxed / Developer ID 署名を前提とし、`OTHER_CODE_SIGN_FLAGS` に Designated Requirement（アプリ識別子固定）を設定してビルドごとの権限剥奪を防ぐ。
- **テスト可能な DI**: `UserDefaults`・OS 権限・アラート・システムサービスはプロトコルまたはクロージャ DI で差し替え可能にする。
- **`@Observable` の注意**: `UserDefaults`・クロージャ・通知トークン・タイマー等の内部メンバには `@ObservationIgnored` を付与する。

## 4. Swift Testing 方針
- `import Testing`（`@Suite`, `@Test`, `#expect`, `#require`）を用いる（XCTest 不使用）。
- シングルトン・`NSPasteboard` 等の共有状態を扱うスイートには `.serialized` を付与する。
- 境界値・複数パターンは手動ループではなく `arguments:` でパラメータ化し、一時ディレクトリ・隔離 `UserDefaults` 等は `defer` で必ずクリーンアップする。
