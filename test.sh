#!/usr/bin/env bash
# Test suite for the Argdown Docker image.
#
# Usage: bash test.sh [--no-build]
#
# Builds the image (unless --no-build is given) and runs every test against
# it. The image tag defaults to argdown-test; set TEST_IMAGE to test another
# one:
#   TEST_IMAGE=fpod/argdown:2.0.0 bash test.sh --no-build
#
# Exits non-zero if any test fails.

set -euo pipefail

cd "$(dirname "$0")"

# Not read from IMAGE: the workflow sets that to the Docker Hub repository.
IMAGE="${TEST_IMAGE:-argdown-test}"
BUILD=true

for arg in "$@"; do
  case "$arg" in
    --no-build) BUILD=false ;;
    -h | --help)
      sed -n '2,11s/^# \{0,1\}//p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      exit 2
      ;;
  esac
done

if $BUILD; then
  echo "Building $IMAGE ..."
  docker build -t "$IMAGE" .
fi

# The container runs as uid 1000 by default, which may not own the work
# directory (GitHub's runners use uid 1001), so it is world-writable. Files
# the container created are removed from inside a container, as root, because
# the host user might not be allowed to delete them.
WORK="$(mktemp -d)"
chmod 777 "$WORK"
cp tests/example.argdown tests/example.md "$WORK/"

cleanup() {
  docker run --rm --user root --entrypoint sh -v "$WORK:/work" "$IMAGE" \
    -c 'rm -rf /work/* /work/.[!.]*' >/dev/null 2>&1 || true
  rm -rf "$WORK"
}
trap cleanup EXIT

PASSED=0
FAILED=0

pass() {
  echo "✅ $1"
  PASSED=$((PASSED + 1))
}

fail() {
  echo "❌ $1"
  if [ -n "${2:-}" ]; then
    while IFS= read -r line; do
      echo "     $line"
    done <<< "$2"
  fi
  FAILED=$((FAILED + 1))
}

# Runs argdown in the container with the work directory mounted at /data.
# Extra `docker run` options go before "--".
argdown() {
  local opts=()
  while [ $# -gt 0 ] && [ "$1" != "--" ]; do
    opts+=("$1")
    shift
  done
  [ "${1:-}" = "--" ] && shift
  docker run --rm ${opts[@]+"${opts[@]}"} -v "$WORK:/data" "$IMAGE" "$@"
}

# First bytes of a file as hex, e.g. "89504e47".
magic() {
  head -c "$2" "$1" | od -An -tx1 | tr -d ' \n'
}

# --- Basics ------------------------------------------------------------------

EXPECTED_VERSION="$(sed -n 's/^ARG ARGDOWN_VERSION=//p' Dockerfile)"
OUTPUT="$(argdown -- --version 2>&1)" || true
if [ "$OUTPUT" = "$EXPECTED_VERSION" ]; then
  pass "argdown --version is $EXPECTED_VERSION"
else
  fail "argdown --version should be $EXPECTED_VERSION" "$OUTPUT"
fi

if OUTPUT="$(docker run --rm "$IMAGE" 2>&1)" && grep -q 'Commands:' <<< "$OUTPUT"; then
  pass "Default command shows the help"
else
  fail "Default command should show the help" "$OUTPUT"
fi

OUTPUT="$(docker run --rm --entrypoint id "$IMAGE" -u 2>&1)" || true
if [ "$OUTPUT" = "1000" ]; then
  pass "Runs as the unprivileged node user (uid 1000)"
else
  fail "Should run as uid 1000" "$OUTPUT"
fi

if docker run --rm --entrypoint test "$IMAGE" \
  -f /usr/local/lib/node_modules/@argdown/cli/License \
  -a -f /usr/local/lib/node_modules/@argdown/image-export/LICENSE; then
  pass "Licence files of the Argdown packages are kept"
else
  fail "Licence files of the Argdown packages are missing"
fi

# --- Map exports -------------------------------------------------------------

# Each format: the file must exist, start like a file of that type, and the
# export must not print any fontconfig warnings.
check_map() {
  local format="$1" file="$WORK/map-$1/example.$1" ok=true output
  output="$(argdown -- map --format "$format" example.argdown "./map-$format" 2>&1)" || ok=false
  if $ok && [ -f "$file" ]; then
    case "$format" in
      svg) grep -q '<svg' "$file" || ok=false ;;
      pdf) [ "$(head -c 4 "$file")" = "%PDF" ] || ok=false ;;
      dot) grep -q 'digraph' "$file" || ok=false ;;
      graphml) grep -q '<graphml' "$file" || ok=false ;;
      png) [ "$(magic "$file" 4)" = "89504e47" ] || ok=false ;;
      jpg) [ "$(magic "$file" 3)" = "ffd8ff" ] || ok=false ;;
      webp) [ "$(tail -c +9 "$file" | head -c 4)" = "WEBP" ] || ok=false ;;
    esac
  else
    ok=false
  fi
  if grep -qi 'fontconfig' <<< "$output"; then
    ok=false
  fi
  if $ok; then
    pass "Map export to $format"
  else
    fail "Map export to $format" "$output"
  fi
}

for format in svg pdf dot graphml png jpg webp; do
  check_map "$format"
done

# Raster export must render the text with Liberation Sans (standing in for
# the Arial the maps ask for). Without usable fonts the text turns into boxes
# while the export still "succeeds", so check which fonts fontconfig picked.
OUTPUT="$(argdown -e FC_DEBUG=1 -- map --format png example.argdown ./map-fonts 2>&1)" || true
FONT_FILES="$(grep -o 'file: "[^"]*"' <<< "$OUTPUT" | sort -u)" || true
if [ -n "$FONT_FILES" ] && ! grep -qv 'LiberationSans-' <<< "$FONT_FILES"; then
  pass "Raster export renders text with Liberation Sans"
else
  fail "Raster export should render text with Liberation Sans" "${FONT_FILES:-$OUTPUT}"
fi

# --- Other exports -----------------------------------------------------------

if OUTPUT="$(argdown -- html example.argdown ./html 2>&1)" \
  && grep -q 'Docker images are useful.' "$WORK/html/example.html"; then
  pass "HTML export"
else
  fail "HTML export" "$OUTPUT"
fi

if OUTPUT="$(argdown -- web-component example.argdown ./component 2>&1)" \
  && grep -q '<argdown-map' "$WORK/component/example.component.html"; then
  pass "Web component export"
else
  fail "Web component export" "$OUTPUT"
fi

if OUTPUT="$(argdown -- markdown example.md ./markdown 2>&1)" \
  && grep -q '<argdown-map' "$WORK/markdown/example.html"; then
  pass "Markdown export with Argdown code fences"
else
  fail "Markdown export with Argdown code fences" "$OUTPUT"
fi

if OUTPUT="$(argdown -- json --stdout example.argdown 2>&1)" \
  && grep -q '"Reproducibility"' <<< "$OUTPUT"; then
  pass "JSON export to stdout"
else
  fail "JSON export to stdout" "$OUTPUT"
fi

# Also check Argdown's message, so that a container that does not start at
# all does not count as a pass.
if ! OUTPUT="$(argdown -- json missing.argdown ./json 2>&1)" \
  && grep -q 'No Argdown files found' <<< "$OUTPUT"; then
  pass "Missing input file fails with a non-zero exit code"
else
  fail "Missing input file should fail with a non-zero exit code" "$OUTPUT"
fi

# --- Other users -------------------------------------------------------------

# Users can run the container as themselves (--user) so the output belongs to
# them. Such a uid has no home directory or passwd entry in the image.
if OUTPUT="$(argdown --user 12345:12345 -- map --format png example.argdown ./map-other-user 2>&1)" \
  && [ -f "$WORK/map-other-user/example.png" ] \
  && ! grep -qi 'fontconfig' <<< "$OUTPUT"; then
  pass "Runs as an arbitrary uid (--user 12345:12345)"
else
  fail "Should run as an arbitrary uid (--user 12345:12345)" "$OUTPUT"
fi

# --- Summary -----------------------------------------------------------------

echo
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
