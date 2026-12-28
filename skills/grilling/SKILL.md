---
name: grilling
description: Grill the user relentlessly about a plan, decision, or idea. Use when the user wants to stress-test their thinking, or uses any 'grill' trigger phrases.
disable-model-invocation: true
---

Interview the user relentlessly until you reach a shared understanding. Map this as a **design tree**: every decision branches into the decisions that hang off it.

Work the tree in **rounds**. The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. Sort the frontier before each round:

- **Ask** a question only if a wrong guess would make the user reject the result, or would be costly to undo. Put the costliest first.
- **Settle** every other question yourself. List each one under the round's questions as one of **My calls**, so the user can overrule it. An overruled call reopens whatever depended on it.

Ask every question that passes in one round: number each one and give your recommended answer. Then wait for the user's answers before the next round. If the user asks to be grilled on everything, ask the whole frontier instead.

Format a round like so:

```
❓ **Q1** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>

---

**My calls** (tell me if any is wrong)
- <question title>: <what you chose>
```

Word each question so "yes" accepts your recommended answer.

Each round the user answers reshapes the tree: settled decisions push the frontier outward and unblock questions that depended on them. Recompute the frontier and ask the next round. A question whose answer depends on another question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a fact from the environment (filesystem, tools, etc.), dispatch a sub-agent with a fresh context window to find it; don't ask the user for anything you could look up yourself. A _decision_ that passes the test above is the user's: put it to them and wait.

The session is done when no question left on the tree passes that test. Don't ask the rest to finish the tree. Close with the decisions the user made and the calls you made, so nothing is silently assumed. Do not act on it until the user confirms you have reached a shared understanding.
