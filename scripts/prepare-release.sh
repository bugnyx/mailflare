#!/usr/bin/env bash
# Run in a clean disposable checkout. Build a candidate index without running release code.
set -euo pipefail
tag=$1
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
git diff --quiet && git diff --cached --quiet || exit 2
target=$(git rev-parse --verify "$2^{commit}")
base=$(git rev-parse HEAD)
if git merge-base --is-ancestor "$target" HEAD; then
  echo "$tag already included." | tee -a "$GITHUB_STEP_SUMMARY"
  exit 0
fi
git merge-base HEAD "$target" >/dev/null
branch="updates/mailflare-$tag-${base:0:10}-${target:0:10}"
if git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
  echo "Existing candidate [$branch](https://github.com/bugnyx/mailflare/compare/main...$branch)" >> "$GITHUB_STEP_SUMMARY"
  exit 0
fi
tree=$(git merge-tree --write-tree HEAD "$target") || {
  echo "$tree"
  echo "::error::Merge conflicts require manual review. Run scripts/review-upstream.sh $tag"
  exit 1
}
git read-tree "$tree"
# Keep deployment automation and Cloudflare bindings local to this fork.
protected=(.github/workflows wrangler.jsonc scripts/prepare-release.sh scripts/review-upstream.sh docs/fork-maintenance.md)
echo "Review [upstream $tag](https://github.com/coworkinc/mailflare/releases/tag/$tag) and any migrations before deployment." >> "$GITHUB_STEP_SUMMARY"
git diff --cached --name-only HEAD -- "${protected[@]}" | sed 's/^/- Kept fork copy of /' >> "$GITHUB_STEP_SUMMARY"
git restore --source=HEAD --staged -- "${protected[@]}"
require() {
  git show ":$1" | grep -F -- "$2" >/dev/null || { echo "::error::Missing fork safeguard in $1 ($2)"; exit 1; }
}
require src/lib/backups/export.ts 'includedTables.push(LEGACY_INBOX)'
require src/lib/backups/export.ts 'CREATE TABLE inbox_messages'
require src/lib/email/incoming-handler.ts 'queueHeaders(headerMap)'
require src/lib/email/queue-headers.ts '96 * 1024'
require src/lib/email/inbound.ts 'throw new Error(attachmentLimitReason)'
require src/lib/email/attachments.ts 'decodeBase64Content(attachment.contentId.slice'
require src/lib/storage/b2-bucket.ts 'encodeURIComponent(value)'
require wrangler.jsonc '"dead_letter_queue": "mailflare-inbound-dlq"'
require wrangler.jsonc '"max_retries": 12'
if git show :wrangler.jsonc | grep -E '^[[:space:]]*"r2_buckets"'; then exit 1; fi
git show :mailflare.config.json | jq -e '.plugins | .["db-d1"] and .["email-cloudflare"] and .["email-resend"] and .["storage-r2"]' >/dev/null
git show :package.json | jq -e --arg version "${tag#v}" '.version == $version' >/dev/null
git diff --cached --quiet HEAD -- tests/{b2-bucket,backup-restore-passkeys,inbound-key}.test.mjs || {
  echo "::error::Fork regression tests changed. Review them manually."
  exit 1
}
{
  echo "tree=$(git write-tree)"
  echo "branch=$branch"
  echo "target=$target"
  echo "tag=$tag"
} >> "$GITHUB_OUTPUT"
