---
name: implement-spec
description: "Implement the result of /to-spec and /to-tickets in code."
disable-model-invocation: true
---

You have been provided a spec. This spec should have tickets associated with it, describing how to implement the spec.

The issue tracker should have been provided to you. If not, tell the user to run `/setup-matt-pocock-skills`.

The goal is the entire spec implemented on a single **integration branch**, with every ticket resolved the way the issue tracker closes work.

The tickets are not a list of steps. They are a **task graph** with blocking relationships between them. This means there is always a **frontier** of tickets which are ready to be grabbed.

Start every subagent with a fresh context window.

Communication to and from subagents should be sparse. Communicate primarily through **context pointers**: to the spec, tickets, research notes, and previous commits. Don't duplicate information already available via pointers.

**Implementer subagents** should be run in the background where possible for maximum concurrency.

## Steps

1. Read the spec and tickets to understand the task graph.

2. (optional) Use an **exploration subagent** to conduct any exploration required by the tickets - relevant codebase files or external documentation. Ensure the exploration subagent can save files - it should save its markdown notes in a directory outside the repo, accessible by all future subagents. This lets **implementer subagents** focus on implementation rather than exploration.

3. Create the integration branch. If the issue tracker closes work through PRs, or the user asks for one, open a draft PR after the first merge in step 6 (a branch with no commits ahead of main can't open one), marked as closing the spec and tickets.

4. For each ticket on the **frontier**, create its own worktree and branch from the integration branch tip before starting its **implementer subagent**: `git worktree add -b implement-spec/<ticket-number> .worktrees/<ticket-number> <integration-branch>`. Worktrees live in the repo-root `.worktrees/` directory, which must be gitignored (add the entry to `.gitignore` first if missing), so they never appear as untracked files.

5. Use a fresh **implementer subagent** for each ticket, working in that ticket's worktree. Launch it with agent ID `implementer` so it uses the configured implementation model. Each implementer subagent:
   - confirms its worktree is based on the integration branch before starting, and resets onto it if not;
   - calls the Skill tool with `implement` for the ticket. Pass the ticket's issue number (so `implement` fetches it and states its title), a context pointer to the spec, and the integration branch tip as the fixed point for the `code-review` that `implement` runs. `implement` drives `tdd`, reviews its own diff, fixes what the review finds, and commits to the ticket branch;
   - merges the integration branch tip into its own branch before reporting done.

6. Once an **implementer subagent** completes, merge its work to the integration branch with a **merger subagent**, then remove its worktree with `git worktree remove .worktrees/<ticket-number>`.

7. If this changes the **frontier** of available tickets, kick off more **implementer subagents** to work on the new tickets. This allows for maximum concurrency.

8. Once all tickets are complete, call the Skill tool with `code-review` on the integration branch. Fix all issues raised by the code review in a single fresh **implementer subagent** (agent ID `implementer`), working directly on the integration branch. This fix pass is not a ticket, so it does not call `implement`.

9. If a draft PR exists, mark it ready for review. Otherwise, resolve each ticket the way the issue tracker closes work, and report the integration branch.

10. Sweep any remaining **implementer subagent** worktrees with `git worktree remove`.
