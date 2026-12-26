# Homebrew Cask template (latest Homebrew DSL)
# Replace: <APP_SLUG>, <APP_VER>, <DMG_SHA256>, <OWNER>, <APP_NAME>, <DESC_MAX_80_CHARS>, <MIN_MACOS>, <BUNDLE_ID>
cask "<APP_SLUG>" do
  version "<APP_VER>"
  sha256 "<DMG_SHA256>"

  url "https://github.com/<OWNER>/homebrew-<APP_SLUG>/releases/download/v#{version}/<APP_NAME>-v#{version}.dmg"
  name "<APP_NAME>"
  desc "<DESC_MAX_80_CHARS>"
  homepage "https://github.com/<OWNER>/homebrew-<APP_SLUG>"

  depends_on macos: :<MIN_MACOS>

  app "<APP_NAME>.app"

  # For unnotarized apps only. Remove this block once Developer ID signing + notarization is enabled.
  # If you prefer letting users remove quarantine manually, replace this with a `caveats` block instead.
  postflight_steps do
    run "/usr/bin/xattr",
        args:         ["-dr", "com.apple.quarantine", "{{appdir}}/<APP_NAME>.app"],
        must_succeed: false
  end

  uninstall quit: "<BUNDLE_ID>"

  zap trash: [
    "~/Library/Preferences/<BUNDLE_ID>.plist",
  ]
end
