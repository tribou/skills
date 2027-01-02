# Investigate and context

Read selected leaves at `<skills>/<name>/SKILL.md` (where `<skills>` is the folder that holds `tstack`).

| Leaf | Trigger | Not for |
| --- | --- | --- |
| **how** | How code works today, runtime flow, or where new code belongs | Why a choice was made (`why`) or teaching a human (`teach`) |
| **why** | Why code or a threshold is shaped this way, provenance, regressions, or postmortems | Current runtime flow (`how`) or outside-the-diff breakage (`blast-radius`) |
| **teach** | Explain a subsystem or change plainly so a human understands both mechanics and reasons | Raw technical reference (`how`) or restating one reply (`bro`) |
| **research** | Check pinned-version library, framework, SDK, or CLI docs with citations | Questions answered by this repo's own code (`how`) or git history (`why`) |
| **recall** | Rebuild working context across recent chats, PRs, issues, and incidents on a topic | Only this chat (`ketchup`) or resuming one named branch or note (`session-pickup`) |
| **ketchup** | Catch up on what changed in this chat since the user's last message | Earlier chats across days (`recall`) or resuming a saved branch (`session-pickup`) |
| **session-pickup** | Resume one specific `pause-safely` note, prior chat, or pushed branch | Broad topic mining across recent chats (`recall`) |
| **session-outline** | Audit which agents, skills, models, or tools ran in a current or past session | Rebuilding project context (`recall`) or summarizing decisions (`ketchup`) |
| **in-your-own-words** | Confirm you understood the user's goal before starting work | Explaining existing code (`how`, `teach`) or rewriting a reply (`bro`) |
| **bro** | Restate the last message in plain language with no jargon | Explaining a codebase subsystem (`teach`) or catching up on chat state (`ketchup`) |

## Close calls

- `how` explains current code and placement. `why` traces git history and decisions. `teach` runs both and explains them plainly.
- `research` checks external library or framework docs for the pinned version. `how` and `why` read the local repo.
- `recall` mines recent sessions and shared records on a topic. `ketchup` covers only this chat. `session-pickup` resumes one specific note, session, or branch. `session-outline` audits tool and model activity.
