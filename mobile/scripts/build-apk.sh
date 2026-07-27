#!/usr/bin/env bash
# Build release APK for sharing. Backend must be reachable at API_BASE_URL from the phone.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="${HOME}/flutter/bin:${PATH}"
if [[ -x "${HOME}/.local/jdk-17/Contents/Home/bin/java" ]]; then
  export JAVA_HOME="${HOME}/.local/jdk-17/Contents/Home"
  export PATH="${JAVA_HOME}/bin:${PATH}"
fi
if [[ -d "${HOME}/Library/Android/sdk" ]]; then
  export ANDROID_HOME="${HOME}/Library/Android/sdk"
  export PATH="${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${PATH}"
fi

if [[ -n "${API_BASE_URL:-}" ]]; then
  API="${API_BASE_URL}"
else
  LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true)"
  if [[ -z "$LAN_IP" ]]; then
    echo "Set API_BASE_URL=http://YOUR_IP:4000 (phone must reach backend on same Wi‑Fi or use a public HTTPS URL)."
    exit 1
  fi
  API="http://${LAN_IP}:4000"
fi

echo "Building APK with API_BASE_URL=$API"
echo "Ensure backend runs on :4000 and the phone can reach this host."

cat > "$ROOT/.env" <<EOF
API_BASE_URL=$API
DEV_AUTH_BYPASS=1
DEV_FIREBASE_UID=dev_firebase_user_1
EOF

cd "$ROOT"
flutter pub get
flutter build apk --release

OUT="$ROOT/build/app/outputs/flutter-apk/app-release.apk"
if [[ -f "$OUT" ]]; then
  rm -f "$ROOT/build/"*.apk "$ROOT/build/couple-"*.apk 2>/dev/null || true
  cp -f "$OUT" "$ROOT/build/couple-sync-release.apk"
  echo ""
  echo "APK ready:"
  echo "  $OUT"
  echo "  $ROOT/build/couple-sync-release.apk"
  echo "Share this file — install: allow unknown sources, open APK."
fi
