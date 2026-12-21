# skills

tstack: personal agent skills that work the same in Claude Code and opencode, with no plugins.

## Install

Link every skill into `~/.agents/skills/` and `~/.claude/skills/`:

```sh
./install.sh
```

It never touches a path it didn't create. Anything already at a target path is skipped and listed for you to remove by hand. Running it again changes nothing.

Or copy the skills into a project with `npx skills add tribou/skills`.

## Uninstall

Remove every link `install.sh` made, then delete the clone:

```sh
./uninstall.sh
```

It removes only links that point into this clone, so run it before you delete the clone. Skills copied in with `npx skills add` are plain folders in that project: delete them there.

## Use

Every skill except `tstack` loads only when you type it. The ones you start:

- `tstack: <task>` matches the task to a playbook and names the skills each step uses.
- `/brainstorm-to-spec` turns an idea into a spec, saved after every answer.
- `/ticket` writes a ticket, bug, investigation or project brief that product and engineering can both read: problem, outcome, checkable acceptance and bounds, with the how left to the team.
- `/adr` records why a decision that is costly to reverse was made, using only the reasons and alternatives the source gives, and says so when a choice doesn't need one.
- `/research` checks the source for the pinned version of a library before code is written against it, and cites it.
- `/dependency-upgrade` moves to a new library or framework version, with the same checks before and after and one commit per major version.
- `/safe-refactor` changes structure and keeps behavior, with the same proof before and after.
- `/data-migration` changes a schema, stored data or a public contract while old and new versions run side by side.
- `/spec-to-build <spec>` builds specs in a fresh session, with no plan, and opens PRs after local review.
- `/pr-steward` (or `/babysit`) follows a PR through conflicts, threads and CI to its ready check.
- `/autopilot-full <spec>` builds and merges. It is the only skill that merges.
- `/pause-safely` and `/session-pickup` stop and resume a long run.
- `/tstack-help <question>` answers questions about tstack and hands back a prompt to send. Start here when you forget what a skill does.

## License

MIT (`LICENSE`), for everything in this repo that has no `LICENSE` of its own. Imported and adapted skills keep their upstream license in their folder; `PROVENANCE.md` lists each source.

`CLAUDE.md` describes the layout and the rules for changing it. `PROVENANCE.md` lists where each imported skill came from.
