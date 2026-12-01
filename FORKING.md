# Using this fork

This is a personal fork of [mattpocock/skills](https://github.com/mattpocock/skills). It carries local changes on `main`:

- `ask-matt` and `implement-spec` send each ticket through `implement` in its own worktree.
- `code-review` names the `reviewer` agent and the repo's check command.
- `opencode/agents/` holds the OpenCode `implementer` and `reviewer` subagents.

The skill layout is unchanged: every skill still lives under `skills/<bucket>/<name>/SKILL.md`.

## Apply the skills to a new project

There are two approaches. Use the link scripts when the project should follow this checkout. Use the npm setup when the project should own a copy.

### Link the checkout (Windows)

From this checkout:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/link-project.ps1 C:\path\to\project
```

The script creates directory junctions:

```text
<project>/.agents/skills/<name> -> <fork>/skills/<bucket>/<name>
<project>/.opencode/agents       -> <fork>/opencode/agents
```

Junctions need no administrator rights.

### Link the checkout (Linux and macOS)

```bash
./scripts/link-project.sh /path/to/project
```

The script creates symlinks at the same paths.

### What the link scripts do

- Link the promoted buckets, `engineering/` and `productivity/`. Add `--include-in-progress` (or `-IncludeInProgress` on Windows) to include `in-progress/`. `misc/` and `deprecated/` are never linked.
- Replace an existing link that points somewhere else. A real directory or file blocks the link unless you pass `--force` (or `-Force` on Windows).
- Link `opencode/agents/` unless you pass `--skip-agents` (or `-SkipAgents`).
- Use the current directory when no project directory is given.
- Print the next steps.

Remove any tracked copies of the skills before linking. On Windows, a checkout that deletes tracked paths under a junction can delete the files in this checkout. Run `git rm -r .agents/skills` in the project, commit the removal, then create the links.

The links are machine-local. Add both paths to the project's `.gitignore`:

```gitignore
.agents/skills/
.opencode/agents/
```

If the project's `opencode.jsonc` defines `agents.implementer` or `agents.reviewer`, remove those entries. The linked files are now the only definitions. Run the `setup-matt-pocock-skills` skill once per project to choose the issue tracker and labels.

The repository's [`scripts/link-skills.sh`](./scripts/link-skills.sh) still links skills globally on Linux and macOS, into `~/.claude/skills` and `~/.agents/skills`. That is a global install, not a per-project one.

## Run the npm skills setup from this fork

The `skills` CLI accepts a local path, so it can install straight from this checkout before anything is pushed. The CLI installs skills only: it does not copy `opencode/agents`, so link or copy that directory separately for the `implementer` and `reviewer` subagents.

### Install from the local checkout

```bash
cd /path/to/project
npx skills@latest add /path/to/matt-pocock-skills -a opencode -y
```

On Windows, pass the checkout path with forward slashes, such as `"D:/Projects/matt-pocock-skills"`.

The CLI copies the skills into `.agents/skills` and writes `skills-lock.json`. It discovers every skill folder, including `in-progress/` and `misc/`. Pass `-s` once per skill to install a subset:

```bash
npx skills@latest add /path/to/matt-pocock-skills -a opencode -y \
  -s ask-matt -s code-review -s implement -s implement-spec
```

If the project owns the copies, commit `.agents/skills` and `skills-lock.json` and do not add `.agents/skills/` to the project's `.gitignore`. That is the opposite of the link setup, where both paths stay untracked.

### Install from the GitHub fork

Use this on another machine, or when the checkout is not available:

```bash
npx skills@latest add RichardOsz/matt-pocock-skills -a opencode -y
```

### Refresh the copies

The CLI copies files, so it does not follow later edits to this checkout.

After changing the fork, restore the project copies from `skills-lock.json`:

```bash
npx skills@latest install -a opencode --force
```

For a GitHub source, `npx skills@latest update -p -y` also works. For a local path, `install --force` is the reliable refresh. A `skills-lock.json` that records a local path only restores on the machine that has that path; use the GitHub fork when the lock needs to be portable.

Prefer the link scripts when the project should track this checkout. Prefer the npm setup when the project should own an editable copy that can be committed.

## Keep the fork current

```bash
git remote add upstream https://github.com/mattpocock/skills.git
git fetch upstream
git merge upstream/main
```

Resolve conflicts in `ask-matt`, `code-review`, and `implement-spec` by keeping this fork's additions.
