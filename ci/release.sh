#!/bin/bash
# Publish the signed APK as a GitHub release.
set -euo pipefail

ROOT="${GITHUB_WORKSPACE:-$(pwd)}"
DIST="$ROOT/dist"
ABI="$(cat "$DIST/abi.txt")"
VNAME="$(cat "$DIST/version.txt")"
SIGNING="$(cat "$DIST/signing.txt" 2>/dev/null || echo unknown)"
TAG="v${VNAME}-${ABI}"

# Never publish a release that is not signed with the project key. stage.sh
# already refuses this; this is the second lock on the same door.
if [ "${KIND:-beta}" = "release" ] && [ "$SIGNING" != "project" ]; then
  echo "[release] refusing to publish a release signed with '$SIGNING'" >&2
  exit 1
fi

{
  echo "Chromium ${VERSION:-?} built for ${ABI} (channel: ${KIND:-beta})."
  echo
  echo '```'
  cat "$DIST/build-info.txt"
  echo '```'
  echo
  if [ "$SIGNING" = "project" ]; then
    echo "Signed with the project release key. Verify with \`apksigner verify --print-certs\`."
  else
    echo "**Test build signed with a throwaway key.** It cannot be installed over a"
    echo "properly signed build, and later builds cannot be installed over it:"
    echo "uninstall before switching. Do not keep data you need in this build."
  fi
  echo
  echo "SHA-256 checksums are attached as SHA256SUMS.txt."
} > "$ROOT/release-notes.md"

TITLE="Browser ${VNAME} (${ABI})"
case "${KIND:-beta}" in
  alpha) TITLE="$TITLE [alpha]" ;;
  beta)  TITLE="$TITLE [beta]" ;;
esac
ARGS=(--title "$TITLE" --notes-file "$ROOT/release-notes.md" --target "$GITHUB_SHA")
if [ "${KIND:-beta}" = "beta" ] || [ "${KIND:-beta}" = "alpha" ]; then
  ARGS+=(--prerelease --latest=false)
elif [ "$ABI" = "arm64-v8a" ]; then
  ARGS+=(--latest)
else
  ARGS+=(--latest=false)
fi

ASSETS=("$DIST"/*.apk "$DIST"/SHA256SUMS.txt "$DIST"/build-info.txt)

# api.github.com occasionally times out from the runners; a failed publish must
# not throw away an APK that already compiled and signed. If an earlier attempt
# created the release but did not finish the upload, finish it instead of
# failing on "already exists".
for attempt in 1 2 3; do
  if gh release view "$TAG" >/dev/null 2>&1; then
    if gh release upload "$TAG" "${ASSETS[@]}" --clobber 2>&1 | tee -a "$ROOT/build.log"; then
      break
    fi
  elif gh release create "$TAG" "${ASSETS[@]}" "${ARGS[@]}" 2>&1 | tee -a "$ROOT/build.log"; then
    break
  fi
  echo "[release] publish attempt $attempt failed; retrying" | tee -a "$ROOT/build.log"
  [ "$attempt" = "3" ] && exit 1
  sleep $(( attempt * 30 ))
done
