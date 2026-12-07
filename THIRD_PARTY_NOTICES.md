# Third-party notices

Skills in `.agents/skills/` are copies that `npx skills add` made. It copies only the skill folder, so each upstream license is kept here. `third-party-skills.lock.json` records the source, path, commit and hash of each copy. Run `scripts/npx-skills` instead of `npx skills` to add or update one; it names the lock `skills-lock.json` only while npx skills runs, because npx skills does not re-export copies that a source repo's `skills-lock.json` lists.
