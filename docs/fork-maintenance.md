# Maintaining this B2 installation

Use a full checkout and run `bash scripts/review-upstream.sh` to prepare a separate local branch for the newest stable version tag. Pass a tag such as `v0.6.5` to review one release. The script fetches code only. Resolve any merge conflicts in the new worktree. The dashboard updater replaces the tracked tree and can erase these customizations.

Before deployment, check that the R2 binding remains disabled and that the release includes the B2 provider. Verify secret names, limits on mail headers, retry timing, recovery, and access to old attachments. Keep secrets in Cloudflare. Review release notes and migrations, back up D1 and confirm recovery before a database upgrade. Run the release's dependency installation, migration bundling, tests, type check, and production build. Review the diff before merging. A push to main triggers production deployment.

Before promoting the 0.6.5 candidate, provision or verify the mailflare-inbound-dlq queue and stage the 37 additional SQL migrations in a disposable copy of D1. Confirm the app plugin migrations, the optional legacy inbox export, and restore with an isolated bucket. Review plugin changes, including B2 support and Cloudflare and Resend email connectors. Never point staging at the live domain, production queue or bucket.

This candidate uses the upstream 12 retries. The consumer tries to copy undelivered originals to `dead/` on the final attempt. A copy failure routes the job to the configured dead-letter queue. Review failures promptly before orphan cleanup. SMTP rejections before storage are outside this recovery path.
