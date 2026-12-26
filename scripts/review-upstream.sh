#!/usr/bin/env bash
# Prepare an isolated local worktree. Never push or deploy from this script.
set -euo pipefail
root=$(git rev-parse --show-toplevel)
cd "$root"
source_url=https://github.com/coworkinc/mailflare.git
if [[ $(git rev-parse --is-shallow-repository) == true ]]; then
  echo "Run this helper in a full clone so the merge base is available." >&2
  exit 1
fi
git fetch origin main
tag=${1:-$(git ls-remote --tags --refs "$source_url" 'v*' | awk -F/ '{print $3}' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)}
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
git fetch --no-tags "$source_url" "refs/tags/$tag"
target=$(git rev-parse 'FETCH_HEAD^{commit}')
if git merge-base --is-ancestor "$target" origin/main; then
  echo "$tag is already included."
  exit 0
fi
review="$root-review-$tag"
git worktree add -b "review/$tag" "$review" origin/main
echo "Review $review. The live branch stays unchanged."
git -C "$review" merge --no-commit --no-ff "$target" || {
  echo "Resolve conflicts in the review worktree before testing." >&2
  exit 1
}
if grep -Eq '^[[:space:]]*"r2_buckets"' "$review/wrangler.jsonc"; then
  echo "Remove the R2 binding before building this B2 installation." >&2
  exit 1
fi
echo "Check B2, queue retries, recovery, and migrations. Run the release tests and build before merging."
