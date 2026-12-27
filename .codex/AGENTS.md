# Global agent instructions

## Temporary files

Put temporary files (drafts, scripts, exports, intermediate output) in `.scratch/` at the
root of the current git repository (`git rev-parse --show-toplevel`), not in `/tmp` or the
project tree. Create the folder if it is missing; the global gitignore keeps it out of
commits. Outside a git repository, use the tool's own temporary folder.

## Git worktrees

A worktree is never a temporary file, however short-lived. Put every worktree in
`.worktrees/` at the root of the repository's main checkout, never in `.scratch/`, `/tmp`
or another worktree. In a submodule, that is the submodule's own root.

- For a branch: `wt switch --create <branch> --base <ref> --no-cd` (omit `--create` and
  `--base` if the branch exists). It picks the right path and runs the setup hooks.
- For a throwaway checkout without a branch: `git worktree add --detach
  <main checkout>/.worktrees/<name> <ref>`. Remove it with `git worktree remove` when done.
