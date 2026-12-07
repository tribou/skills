# tstack verification map

The maintained list of what a user does with tstack, and how to prove each one in a sandbox from `scripts/launch`. Read this index, then use the matching file as the recipe.

## Baseline

- A fresh sandbox from `scripts/launch`, with `scripts/doctor` passing.
- Drives run in `$S/project`, an empty git repo, so no repo rules or profile apply.
- Every recipe passes on Haiku. A failure on Haiku is a real finding: tstack must work on the cheapest model it starts.

## Features

| Feature | File |
| --- | --- |
| Install into both skill folders | [install.md](install.md) |
| Aliases `/tdd` and `/babysit` | [aliases.md](aliases.md) |
| The `tstack:` router picks a playbook | [router.md](router.md) |
| A skill reads another skill by path | [leaf-reading.md](leaf-reading.md) |
| Only tstack loads without being typed | [loading-rule.md](loading-rule.md) |
| `/tstack-help` answers without starting work | [help.md](help.md) |
