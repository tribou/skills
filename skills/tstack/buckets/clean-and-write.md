# Clean and write

Read selected leaves at `<skills>/<name>/SKILL.md` (where `<skills>` is the folder that holds `tstack`).

| Leaf | Trigger | Not for |
| --- | --- | --- |
| **deslop** | Clean a branch diff of defensive checks on trusted paths, dodge casts, nesting, and style drift | Stripping comments (`no-comments`) or editing prose (`unslop`) |
| **no-comments** | Strip needless comments, encode real constraints in checks, and remove workaround code in a diff | General diff cleanup (`deslop`) or prose editing (`unslop`) |
| **unslop** | Remove AI writing tells from replies, docs, PR bodies, or prose | Code cleanup (`deslop`) or doc structure (`technical-writing`) |
| **no-prose** | Audit unstructured agent instructions and replace enforceable prose with code, types, lints, or tests | Style polishing (`unslop`) or writing new user docs (`technical-writing`) |
| **technical-writing** | Write or review docs, READMEs, RFCs, PR descriptions, or commit messages to a clear standard | Stripping AI tells alone (`unslop`) or writing product tickets (`ticket`) |

## Close calls

- `deslop` cleans code structure in a branch diff. `no-comments` audits comments and workarounds in a branch diff.
- `unslop` strips AI tells from prose. `technical-writing` structures and tightens technical docs and PR text. `no-prose` replaces enforceable agent prose with checks and code.
