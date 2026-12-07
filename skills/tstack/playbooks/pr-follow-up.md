# PR follow-up

An open PR needs its conflicts, review threads or CI handled.

1. Run **pr-steward** on the PR. It reads **repo-conventions**, then works conflicts, then threads, then CI, and ends with its ready report.
2. For a long wait, use pr-steward's loop mode, or the harness's own loop command, per harness-map.
3. Never merge. Only **autopilot-full**, which the user starts, merges.

Reply: pr-steward's ready report, item by item, and the ask items.
