#!/bin/bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_PATH="$ROOT_DIR/MarkwiseApp/Markwise/Markwise.xcodeproj"
SCHEME="Markwise"
CONFIGURATION="Debug"
PLATFORM="${1:-}"

usage() {
  cat <<'USAGE'
Usage:
  scripts/build-and-verify-app.sh macos
  scripts/build-and-verify-app.sh ios-simulator

Optional environment:
  MARKWISE_ARTIFACTS_DIR  Output root (default: <repo>/build/local-app-artifacts)
USAGE
}

case "$PLATFORM" in
  macos)
    DESTINATION="platform=macOS"
    PRODUCTS_CONFIGURATION="$CONFIGURATION"
    ;;
  ios-simulator)
    DESTINATION="generic/platform=iOS Simulator"
    PRODUCTS_CONFIGURATION="$CONFIGURATION-iphonesimulator"
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac

for command_name in xcodebuild ditto diff shasum; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Required command not found: %s\n' "$command_name" >&2
    exit 127
  fi
done

if [[ ! -d "$PROJECT_PATH" ]]; then
  printf 'Xcode project not found: %s\n' "$PROJECT_PATH" >&2
  exit 1
fi

SOURCE_RESOURCES="$ROOT_DIR/Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist"
SOURCE_ENTRY="$SOURCE_RESOURCES/index.html"
if [[ ! -s "$SOURCE_ENTRY" ]]; then
  printf 'Editor H5 resources are missing or empty: %s\n' "$SOURCE_ENTRY" >&2
  printf 'Run Packages/MarkwiseEditor/Build Editor.command first.\n' >&2
  exit 1
fi

ARTIFACTS_ROOT="${MARKWISE_ARTIFACTS_DIR:-$ROOT_DIR/build/local-app-artifacts}"
RUN_ID="$(date -u '+%Y%m%dT%H%M%SZ')-$$"
RUN_DIR="$ARTIFACTS_ROOT/$PLATFORM/$RUN_ID"
LOG_DIR="$ARTIFACTS_ROOT/logs"
LOG_FILE="$LOG_DIR/$PLATFORM-$RUN_ID.log"
DERIVED_DATA="$(mktemp -d "${TMPDIR:-/tmp}/markwise-derived-data.XXXXXX")"
STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/markwise-app-staging.XXXXXX")"

cleanup() {
  rm -rf "$DERIVED_DATA" "$STAGING_DIR"
}
trap cleanup EXIT

mkdir -p "$RUN_DIR" "$LOG_DIR"

printf '[Markwise] Platform: %s\n' "$PLATFORM"
printf '[Markwise] Isolated DerivedData: %s\n' "$DERIVED_DATA"
printf '[Markwise] Build log: %s\n' "$LOG_FILE"

set +e
xcodebuild \
  -project "$PROJECT_PATH" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -destination "$DESTINATION" \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  build 2>&1 | tee "$LOG_FILE"
BUILD_STATUS=${PIPESTATUS[0]}
set -e

if [[ "$BUILD_STATUS" -ne 0 ]]; then
  printf '\n[Markwise] xcodebuild failed (exit %s); no App artifact was published.\n' "$BUILD_STATUS" >&2
  exit "$BUILD_STATUS"
fi

BUILT_APP="$DERIVED_DATA/Build/Products/$PRODUCTS_CONFIGURATION/Markwise.app"
if [[ ! -d "$BUILT_APP" ]]; then
  printf 'Build succeeded but expected App product is missing: %s\n' "$BUILT_APP" >&2
  printf 'Available App products:\n' >&2
  find "$DERIVED_DATA/Build/Products" -maxdepth 3 -name '*.app' -print >&2 || true
  exit 1
fi

PACKAGED_ENTRY="$(find "$BUILT_APP" -type f -path '*/editor-dist/index.html' -print -quit)"
if [[ -z "$PACKAGED_ENTRY" || ! -s "$PACKAGED_ENTRY" ]]; then
  printf 'Built App does not contain a non-empty editor-dist/index.html.\n' >&2
  exit 1
fi

PACKAGED_RESOURCES="$(dirname -- "$PACKAGED_ENTRY")"
if ! diff -qr "$SOURCE_RESOURCES" "$PACKAGED_RESOURCES"; then
  printf 'Packaged Editor resources differ from source resources; artifact rejected.\n' >&2
  exit 1
fi

STAGED_APP="$STAGING_DIR/Markwise.app"
ditto "$BUILT_APP" "$STAGED_APP"
mkdir -p "$RUN_DIR"
ditto "$STAGED_APP" "$RUN_DIR/Markwise.app"

SOURCE_SHA="$(shasum -a 256 "$SOURCE_ENTRY" | awk '{print $1}')"
PACKAGED_RELATIVE="${PACKAGED_ENTRY#"$BUILT_APP"/}"
PACKAGED_SHA="$(shasum -a 256 "$RUN_DIR/Markwise.app/$PACKAGED_RELATIVE" | awk '{print $1}')"

if [[ "$SOURCE_SHA" != "$PACKAGED_SHA" ]]; then
  rm -rf "$RUN_DIR/Markwise.app"
  printf 'Editor entry-point checksum mismatch; artifact rejected.\n' >&2
  exit 1
fi

cat > "$RUN_DIR/verification.txt" <<EOF
Platform: $PLATFORM
Scheme: $SCHEME
Configuration: $CONFIGURATION
Products configuration directory: $PRODUCTS_CONFIGURATION
Build exit status: $BUILD_STATUS
Editor source index.html SHA-256: $SOURCE_SHA
Editor packaged index.html SHA-256: $PACKAGED_SHA
Full editor-dist comparison: passed
DerivedData: isolated temporary directory (removed after verification)
EOF

printf '\n[Markwise] Build and artifact verification passed.\n'
printf 'App: %s\n' "$RUN_DIR/Markwise.app"
printf 'Verification: %s\n' "$RUN_DIR/verification.txt"
printf 'Log: %s\n' "$LOG_FILE"
