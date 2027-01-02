---
name: no-prose
description: "Use when auditing unstructured agent instructions to replace enforceable prose with code, types, lints, or tests. Not for prose style cleanup (use unslop) or user docs (use technical-writing)."
disable-model-invocation: true
---

# No prose

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Audit unstructured agent-facing text in scope and replace enforceable rules with executable code, types, lints, or tests. Proving the surviving prose under blinded ablation waits for skill-eval (step 3).

Scope defaults to the repository root, or to the directories and files the caller names.

## 1. Inventory and classify

List every unstructured agent-facing file in scope, including `AGENTS.md`, `CLAUDE.md`, `.claude/skills/**`, `.agents/skills/**`, `.opencode/**`, and architecture or spec docs. For multi-file audits, record each file's byte size and total bytes before and after edits. Classify each individual claim, not just whole files, into restates code or types, mechanically enforceable, or irreducible judgment call.

## 2. Enforce first and delete dead prose

Apply the **principle-encode-lessons-in-structure** skill before ablating any prose.

1. Delete claims that restate code, types, package scripts, or rules an existing linter or compiler check already enforces.
2. Convert remaining mechanically enforceable claims in scope into types, typed APIs, lints whose error messages name the replacement, or tests. Verify each new check fails on a real violation, then delete the replaced prose completely. Never leave duplicate prose beside the check.
3. Never delete an operational, runtime, or security rule based on a speculative sketch for code you did not inspect or edit. Keep operational, risk, and policy guardrails until real enforcing code exists and passes verification.
4. Shrink always-on root files such as `AGENTS.md` and `CLAUDE.md` to concise survivors that checks cannot catch. Keep task-specific judgment calls in on-demand skills or path-scoped rules instead of moving them into always-on root files.

If zero prose survives Step 2, or if you are reviewing a single short file whose only survivors are concise unencodable operational or policy guardrails, stop here and reply concisely without adding an ablation section or byte-count ceremony. When the caller only asked for an audit and pruned files across multiple docs, close with a brief next-step pointer to Step 3 for the surviving prose instead of padding the reply with an unrun plan.

## 3. Blinded ablation eval (waits for skill-eval)

pstack's step 3 runs a blinded ablation eval on the surviving prose, and its step 4 prunes by the result. Both wait for tstack's skill-eval skill, which doesn't exist yet. Until it does, stop after step 2, and end the reply with this line: `Step 3 skipped: skill-eval does not exist yet, so the surviving prose is unproven.`
