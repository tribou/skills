# Refactor

You own the contract. The structure changes; the behavior doesn't. Adapted from pstack's Refactoring playbook.

1. Pin the behavior first: a characterization test, snapshot or equivalence harness that captures current behavior before anything moves. Type checks and lint are not a pin.
2. Name the structure the code is missing (the **model-the-domain** principle skill) and the target shape if built today (the **foundational-thinking** and **redesign-from-first-principles** principle skills). A target that crosses a function boundary gets **architect**.
3. Subtract before you add (the **subtract-before-you-add** principle skill): delete dead code and one-caller wrappers first. The smallest change that reaches the target ships (the **laziness-protocol** principle skill).
4. Move in small steps that keep the pin green. For an API change, migrate every caller and delete the old API in the same wave (the **migrate-callers-then-delete-legacy-apis** principle skill), unless it's a public contract.
5. Prove behavior is unchanged on the real artifact (the **prove-it-works** principle skill).
6. Keep it only if it lowers reader load (the **minimize-reader-load** principle skill). Otherwise revert.
7. Commit a subtraction, then the reshape, then any cleanup (the **sequence-verifiable-units** principle skill). Run `opening-a-pr.md`.

If the cleanup turns up a missing feature or a real bug, split it out. Large or cross-cutting structural work goes to **figure-it-out**.

Reply: the structure that changed, the pin, the equivalence proof, the reader-load change.
