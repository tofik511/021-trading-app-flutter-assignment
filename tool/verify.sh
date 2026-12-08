#!/usr/bin/env bash
# Runs the submission checks and saves the output to verify.log.
cd "$(dirname "$0")/.." || exit 1
FLUTTER="${FLUTTER:-flutter}"

step() {
  echo "=== flutter $* ==="
  "$FLUTTER" "$@"
  echo "=== exit code $? : flutter $* ==="
}

{
  step --version
  step clean
  step pub get
  step analyze
  step test
  step build apk --release
  if [ "$(uname)" = "Darwin" ]; then
    step build ios --release --no-codesign
  else
    echo "iOS build skipped: it needs macOS."
  fi
} 2>&1 | tee verify.log
