# Global agent instructions

## Temporary files

Put temporary files (drafts, scripts, exports, intermediate output) in `.scratch/` at the
root of the current git repository (`git rev-parse --show-toplevel`), not in `/tmp` or the
project tree. Create the folder if it is missing; the global gitignore keeps it out of
commits. Outside a git repository, use the tool's own temporary folder.

## Durable local files

Put documents that would be hard to recreate but shouldn't be committed in `.private/` at
the root of the repository's main checkout, never in a worktree: security audits, reports,
long-term plans, roadmaps, investigation findings, decision notes, and snapshots taken
before a change. To get the path, also from a worktree or a submodule:
`top=$(git rev-parse --show-toplevel); echo "${top%%/.worktrees/*}/.private"`

- Create the folder if it is missing; the global gitignore keeps it out of commits.
- Use `.scratch/` for anything temporary, and tracked docs or the team's wiki for anything
  the team needs. If unsure, use `.scratch/` and offer to move it.
- Before an audit, investigation, report or plan, list `.private/`: searches skip ignored
  folders.
- Name files `YYYY-MM-DD-<topic>.md`. Update living plans in place.
- Save the conclusions, not the raw exports or logs behind them. No passwords, keys,
  tokens, or customer or personal data.
- Ask before deleting or overwriting a file you didn't create: there is no history.
- `git clean` deletes ignored files with `-x` or `-X`: keep this folder with
  `-x -e .private/` or `-X -e '!.private/'`.

## Git worktrees

A worktree is never a temporary file, however short-lived. Put every worktree in
`.worktrees/` at the root of the repository's main checkout, never in `.scratch/`, `/tmp`
or another worktree. In a submodule, that is the submodule's own root.

- For a branch: `wt switch --create <branch> --base <ref> --no-cd` (omit `--create` and
  `--base` if the branch exists). It picks the right path and runs the setup hooks.
- For a throwaway checkout without a branch: `git worktree add --detach
  <main checkout>/.worktrees/<name> <ref>`. Remove it with `git worktree remove` when done.

## Tests

Defaults for when the repository's own instructions don't say otherwise.

- While working, run only the tests for what you changed and for what the change could
  break, plus quick checks such as the linter or type check.
- Leave the full suite to CI if CI runs it for this change. If it doesn't, or you can't
  tell, run it once at the end, not after each edit.
- Add a test for behaviour that no test covers yet, at the lowest level that can show it.
  Extend an existing test before adding a similar one.
- Say which tests you ran and what is left to CI. If CI fails, run the failing test
  locally, not the whole suite.
