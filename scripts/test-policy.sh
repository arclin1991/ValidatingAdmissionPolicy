#!/usr/bin/env bash
# Run version-specific test suite (default: detect from kubectl minor version)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

VERSION="${1:-}"

if [ -z "$VERSION" ]; then
  MINOR="$(kubectl version --output=json 2>/dev/null | sed -n 's/.*"minor": "\([^"]*\)".*/\1/p' | head -1)"
  if [ -n "$MINOR" ] && [ "$MINOR" -ge 35 ] 2>/dev/null; then
    VERSION="1.35"
  else
    VERSION="1.32"
  fi
  echo "Detected Kubernetes minor=$MINOR, using test-policy-$VERSION.sh"
fi

case "$VERSION" in
  1.32|le-1.32|1.32-*)
    exec "$ROOT/scripts/test-policy-1.32.sh"
    ;;
  1.35|ge-1.35|1.35-*)
    exec "$ROOT/scripts/test-policy-1.35.sh"
    ;;
  *)
    echo "Usage: $0 [1.32|1.35]"
    echo "  1.32  — examples for Kubernetes 1.32 and below"
    echo "  1.35  — examples for Kubernetes 1.35 and above"
    exit 1
    ;;
esac
