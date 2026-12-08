#!/usr/bin/env bash
# Runs the checks for the current phase and saves the output to verify.log.
cd "$(dirname "$0")/.." || exit 1
FLUTTER="${FLUTTER:-flutter}"
{
  "$FLUTTER" --version
  if "$FLUTTER" pub get; then
    "$FLUTTER" analyze
    echo "analyze exit code: $?"
    "$FLUTTER" test
    echo "test exit code: $?"
  else
    echo "pub get failed"
  fi
} 2>&1 | tee verify.log
