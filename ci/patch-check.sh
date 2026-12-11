#!/bin/bash
# Check that the patch series applies to a Chromium version, without a full
# checkout or a build.
#
# Only the files the patches touch are fetched (partial clone + sparse
# checkout), so this takes minutes instead of the hours a build stage needs.
# Use it before starting a build on a new Chromium milestone.
#
# Usage: ci/patch-check.sh [version]      (default: chromium.pin)
#
# Output (in $ROOT/patch-check/):
#   result.txt   one line per patch: ok / ok-3way / FAIL
#   upstream/    the touched files exactly as the tag ships them
#   rejects/     *.rej hunks of every patch that failed
# A failing patch is skipped so the rest of the series is still checked
# against a tree that has the earlier patches applied.
set -uo pipefail

ROOT="${GITHUB_WORKSPACE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
VERSION="$(echo "${1:-${VERSION:-}}" | tr -d '[:space:]')"
[ -z "$VERSION" ] && VERSION="$(tr -d '[:space:]' < "$ROOT/chromium.pin")"
MIRROR="${CHROMIUM_MIRROR:-https://github.com/chromium/chromium.git}"
UPSTREAM="${CHROMIUM_URL:-https://chromium.googlesource.com/chromium/src.git}"
WORK="${PATCH_CHECK_WORK:-$ROOT/.patch-check-src}"
OUTDIR="$ROOT/patch-check"

case "$VERSION" in
  ''|*[!0-9.]*) echo "[check] '$VERSION' is not a version number" >&2; exit 2 ;;
esac

rm -rf "$WORK" "$OUTDIR"
mkdir -p "$WORK" "$OUTDIR/upstream" "$OUTDIR/rejects"
: > "$OUTDIR/result.txt"

shopt -s nullglob
patches=("$ROOT"/patches/*.patch)

# Every path any patch reads or writes (renames included).
grep -h '^diff --git ' "${patches[@]}" \
  | awk '{print $3; print $4}' | sed -E 's#^[ab]/##' | sort -u > "$OUTDIR/paths.txt"
echo "[check] $(wc -l < "$OUTDIR/paths.txt") path(s) touched by ${#patches[@]} patch(es)"

cd "$WORK"
git init -q
git config --local gc.auto 0
git config --local advice.detachedHead false
git config --local user.name patch-check
git config --local user.email patch-check@localhost

fetched=0
for url in "$MIRROR" "$UPSTREAM"; do
  for attempt in 1 2 3; do
    echo "[check] fetching $VERSION from $url (attempt $attempt)"
    git remote remove origin 2>/dev/null || true
    git remote add origin "$url"
    git config --local remote.origin.promisor true
    git config --local remote.origin.partialclonefilter blob:none
    if timeout 1200 git fetch -q --depth 1 --filter=blob:none origin \
        "refs/tags/$VERSION:refs/tags/$VERSION"; then
      fetched=1
      break 2
    fi
    sleep $(( attempt * 15 ))
  done
done
if [ "$fetched" != "1" ]; then
  echo "[check] tag $VERSION could not be fetched (not published yet?)" >&2
  echo "tag-missing $VERSION" > "$OUTDIR/result.txt"
  exit 3
fi

git sparse-checkout init --no-cone
git sparse-checkout set --no-cone --stdin < "$OUTDIR/paths.txt"
timeout 1200 git checkout -q "refs/tags/$VERSION" || { echo "[check] checkout failed" >&2; exit 4; }

# Keep the pristine upstream files for whoever has to rebase a patch.
while IFS= read -r p; do
  if [ -f "$p" ]; then
    mkdir -p "$OUTDIR/upstream/$(dirname "$p")"
    cp "$p" "$OUTDIR/upstream/$p"
  fi
done < "$OUTDIR/paths.txt"

failed=0
for patch in "${patches[@]}"; do
  name="$(basename "$patch")"
  if git apply --whitespace=nowarn "$patch" 2>/dev/null; then
    status=ok
  elif git apply --3way --whitespace=nowarn "$patch" >/dev/null 2>&1 \
       && ! git diff --name-only --diff-filter=U | grep -q .; then
    # apply.sh uses --3way too, so this still builds; rebase it when convenient.
    status=ok-3way
  else
    git reset -q --hard 2>/dev/null || true
    git clean -fdq 2>/dev/null || true
    status=FAIL
    failed=$((failed + 1))
    # Collect this patch's rejected hunks, then go back to the last good
    # state (every earlier patch that passed is committed).
    git apply --reject --whitespace=nowarn "$patch" > "$OUTDIR/rejects/${name%.patch}.log" 2>&1 || true
    while IFS= read -r rej; do
      mkdir -p "$OUTDIR/rejects/${name%.patch}/$(dirname "$rej")"
      mv "$rej" "$OUTDIR/rejects/${name%.patch}/$rej"
    done < <(find . -path ./.git -prune -o -name '*.rej' -print | sed 's#^\./##')
    git reset -q --hard 2>/dev/null || true
    git clean -fdq 2>/dev/null || true
  fi
  echo "$status $name" | tee -a "$OUTDIR/result.txt"
  # Commit the good state so a later --3way merge has a clean base.
  if [ "$status" != "FAIL" ]; then
    git add -A . >/dev/null 2>&1 && git commit -qm "$name" >/dev/null 2>&1 || true
  fi
done

echo "[check] $VERSION: $(( ${#patches[@]} - failed ))/${#patches[@]} patch(es) apply"

# For every failing patch, show what upstream changed in the files it
# touches since BASE_VERSION (the last version the series applied to), and
# the hunks that did not apply. That is usually enough to rebase it.
BASE_VERSION="$(echo "${BASE_VERSION:-}" | tr -d '[:space:]')"
if [ "$failed" != "0" ]; then
  if [ -n "$BASE_VERSION" ] && [ "$BASE_VERSION" != "$VERSION" ] \
     && timeout 1200 git fetch -q --depth 1 --filter=blob:none origin \
          "refs/tags/$BASE_VERSION:refs/tags/$BASE_VERSION"; then
    have_base=1
  else
    have_base=0
  fi
  while read -r status name; do
    [ "$status" = "FAIL" ] || continue
    files="$(grep -h '^diff --git ' "$ROOT/patches/$name" | awk '{print $3}' | sed 's#^a/##' | sort -u)"
    echo
    echo "================ $name ================"
    if [ "$have_base" = "1" ]; then
      echo "---- upstream change $BASE_VERSION -> $VERSION in the files it touches ----"
      # shellcheck disable=SC2086
      git diff -U8 "refs/tags/$BASE_VERSION" "refs/tags/$VERSION" -- $files
    fi
    echo "---- rejected hunks ----"
    cat "$OUTDIR/rejects/${name%.patch}.log"
    find "$OUTDIR/rejects/${name%.patch}" -name '*.rej' -print0 2>/dev/null \
      | xargs -0 -r -I{} sh -c 'echo "## {}"; cat "{}"'
  done < "$OUTDIR/result.txt"
fi

[ "$failed" = "0" ]
