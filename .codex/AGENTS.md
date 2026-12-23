# Global agent instructions

## Temporary files

Put temporary files (drafts, scripts, exports, intermediate output) in `.scratch/` at the
root of the current git repository (`git rev-parse --show-toplevel`), not in `/tmp` or the
project tree. Create the folder if it is missing; the global gitignore keeps it out of
commits. Outside a git repository, use the tool's own temporary folder.
