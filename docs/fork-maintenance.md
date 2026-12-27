# Maintaining this B2 installation

[Check Mailflare releases](https://github.com/bugnyx/mailflare/actions/workflows/upstream-release.yml) runs daily at 03:17 UTC and on manual dispatch from main. Check the run summary for an existing or new review branch. GitHub may disable schedules after 60 days of public repository inactivity. Re-enable the workflow in Actions if necessary.

The workflow checks the latest stable GitHub release from coworkinc/mailflare. It preserves the deployment settings, workflow files and maintenance tools, checks the custom mail and storage paths, and runs the core and plugin tests, type check and build. A separate runner recreates the tested tree and pushes only an updates/mailflare-* branch. No credentials for Cloudflare or B2 are required. Conflicts, changed fork test files, missing safeguards and failed checks stop publication.

## Before merging

Review the release notes, upstream workflow and wrangler.jsonc changes separately. Apply any required new bindings manually while keeping R2 disabled. Confirm B2, Cloudflare inbound and Resend support, 12 retries and mailflare-inbound-dlq. Verify a recent backup, rehearse migrations and restore on isolated resources, and check the legacy inbox table and attachments. Never point staging at production resources. If main has changed, rerun the workflow and review the fresh candidate.

Use the compare link to open a pull request into this fork. Merge with a merge commit to retain upstream history. A merge to main deploys to the live mailbox. Verify inbound and outbound delivery and backups afterward. Avoid the dashboard updater because it replaces the tracked tree.

## Manual fallback

Run `bash scripts/review-upstream.sh vX.Y.Z` from a full checkout to resolve conflicts in a separate worktree. Review and test before merging. The consumer attempts to copy failed originals to `dead/` on the final attempt. Review the dead-letter queue promptly. SMTP rejections before storage are outside this recovery path.
