#!/usr/bin/env bash
set -euo pipefail

# Builds Maeve.app and signs it with the stable "Maeve Dev" identity, so macOS
# TCC keeps the Accessibility, Input Monitoring, and Microphone grants across
# rebuilds. Use this instead of a bare `npm run app:build` whenever you are going
# to launch the built app. See SPIKES.md, S2.

identity="Maeve Dev"

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
bundle="$repo_root/target/aarch64-apple-darwin/release/bundle/macos/Maeve.app"

if ! security find-identity -v -p codesigning | grep -q "\"$identity\""; then
  echo "error: no codesigning identity named \"$identity\"" >&2
  echo "run scripts/setup-signing.sh first" >&2
  exit 1
fi

cd "$repo_root"
npm run app:build

if [[ ! -d "$bundle" ]]; then
  echo "error: expected bundle at $bundle" >&2
  exit 1
fi

# --identifier is not optional: without it the signature keeps the linker's
# generated identifier (maeve-<hash>) and the designated requirement names that
# instead of the real bundle ID.
#
# Hardened runtime (--options runtime) is deliberately off. Tauri's WKWebView
# needs entitlements such as com.apple.security.cs.allow-jit to keep working
# under it, and none are supplied here. Revisit at task 7.1.
codesign --force --deep --sign "$identity" \
  --identifier "com.jaylark.maeve" --timestamp=none "$bundle"

echo
echo "signed. designated requirement:"
codesign -d -r- "$bundle" 2>/dev/null
