# Design and specs

Read selected leaves at `<skills>/<name>/SKILL.md` (where `<skills>` is the folder that holds `tstack`).

| Leaf | Trigger | Not for |
| --- | --- | --- |
| **architect** | Sketch types, signatures, and module boundaries before code that crosses a function boundary | Single-function edits or mechanical refactors (`safe-refactor`) |
| **arena** | Spawn parallel candidates on a contested or high-stakes shape and graft the best parts | Settled designs, small diffs, or mechanical tasks |
| **prototype** | Build a throwaway variant to settle a design or UI question by running it | Production code (`feature` playbook) or settled architecture (`architect`) |
| **domain-modeling** | Define or tighten codebase terminology, `GLOSSARY.md`, or domain invariants | Module wiring and signatures (`architect`) |
| **grilling** | Stress-test a plan, design, or idea by questioning assumptions relentlessly | Tightening a single prompt (`sharpen`) or writing a spec (`brainstorm-to-spec`) |
| **sharpen** | Make an underspecified prompt deeper without widening its scope | Interactive spec discovery (`brainstorm-to-spec`) or ticket writing (`ticket`) |
| **ticket** | Write or tighten an issue, bug report, investigation, or project brief from facts in hand | Open-ended idea exploration (`brainstorm-to-spec`) or architecture records (`adr`) |
| **adr** | Record a costly-to-reverse technical decision and its tradeoffs | Work items (`ticket`) or design exploration (`architect`) |
| **brainstorm-to-spec** | Turn an unformed idea into a buildable spec through interactive questions | Facts already ready for one ticket (`ticket`) or building a finished spec (`spec-to-build`) |
| **figure-it-out** | Design a custom auditable playbook for large or cross-cutting work no playbook fits | Tasks that already fit one playbook or finished specs (`spec-to-build`) |

## Close calls

- `architect` sketches boundaries before coding. `arena` compares parallel competing attempts. `prototype` runs throwaway code to answer one question.
- `ticket` formats work from facts already in hand. `brainstorm-to-spec` interviews the user first to produce a spec. `adr` records why a costly decision was chosen.
- `grilling` challenges a whole plan or idea. `sharpen` rewrites one prompt deeper.
