#!/usr/bin/env bash
# Runs git-set-email in temporary repositories, with stand-ins for gh and ssh, and checks
# which address each one gets.
#
#   tests/set_email_test.sh

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
. "$repo/tests/lib.sh"

noreply=1+alice@users.noreply.github.com
mkdir -p "$work/bin" "$work/home"
# gh prints the address its --jq filter would build, or fails as when logged out
cat > "$work/bin/gh" <<GH
#!/bin/sh
[ -z "\${GH_LOGGED_OUT:-}" ] || exit 1
echo "$noreply"
GH
# ssh -G -- <host>: "work-github" is an alias of github.com
cat > "$work/bin/ssh" <<'SSH'
#!/bin/sh
[ "$1 $2" = "-G --" ] || exit 1
case "$3" in work-github) echo "hostname github.com" ;; *) echo "hostname $3" ;; esac
SSH
chmod +x "$work/bin/gh" "$work/bin/ssh"

# Runs git-set-email in the folder with the given variables and arguments; prints its output,
# then the exit status
run() {
    local folder=$1 vars=()
    shift
    while [ $# -gt 0 ] && [ "$1" != -- ]; do
        vars+=("$1")
        shift
    done
    shift
    (cd "$folder" && env -i HOME="$work/home" PATH="$work/bin:/usr/bin:/bin" ${vars[@]+"${vars[@]}"} \
        "$BASH" "$repo/.local/bin/git-set-email" "$@" 2>&1; echo "status $?")
}

# Makes a repository with the given remote, if any
make_repo() {
    git init -q "$1"
    [ -z "${2:-}" ] || git -C "$1" remote add origin "$2"
}

local_email() { git -C "$1" config --local user.email || echo none; }

git config --file "$work/home/.gitconfig" user.email global@example.com

## ONE REPOSITORY ##

one=$work/one
make_repo "$one" https://github.com/alice/one.git
mkdir "$one/sub"

expect_same "dry run" "Dry run: nothing is changed
Address: $noreply
  would set      one: global@example.com -> $noreply
status 0" "$(run "$one" -- --dry-run)"
expect_same "dry run changed the repository" none "$(local_email "$one")"

expect_same "from a subfolder" "Address: $noreply
  set            one: global@example.com -> $noreply
status 0" "$(run "$one/sub" --)"
expect_same "address in the repository" "$noreply" "$(local_email "$one")"

expect_same "second run" "Address: $noreply
  up to date     one
status 0" "$(run "$one" --)"

expect_same "given address" "Address: me@example.com
  set            one: $noreply -> me@example.com
status 0" "$(run "$one" GH_LOGGED_OUT=1 -- me@example.com)"

expect_same "address from the variable" "Address: var@example.com
  set            one: me@example.com -> var@example.com
status 0" "$(run "$one" GH_LOGGED_OUT=1 SHELLMOI_NOREPLY_EMAIL=var@example.com --)"

git -C "$one" config user.email ""
expect_same "empty address before" "Address: var@example.com
  set            one: not set -> var@example.com
status 0" "$(run "$one" -- var@example.com)"

expect_same "global config" global@example.com \
    "$(git config --file "$work/home/.gitconfig" user.email)"

## EVERY REPOSITORY BELOW (-r) ##

many=$work/many
make_repo "$many/alias" git@work-github:alice/alias.git
make_repo "$many/gitlab" git@gitlab.example:alice/gitlab.git
make_repo "$many/lookalike" https://github.com.example/alice/x.git
make_repo "$many/my project" ssh://git@github.com:22/alice/project.git
make_repo "$many/no remote"
make_repo "$many/two" https://gitlab.example/alice/two.git
git -C "$many/two" remote add github git@github.com:alice/two.git
make_repo "$many/plain/deeper" https://github.com/alice/deeper.git
make_repo "$many/node_modules/package"
make_repo "$work/outside"
ln -s "$work/outside" "$many/link"
commit() { git -C "$1" -c user.name=test commit -q --no-gpg-sign -m test "${@:2}"; }
commit "$one" --allow-empty
git -C "$one" worktree add -q "$many/worktree"
git -C "$one" worktree add -q "$many/worktree2"

# "super" has a submodule, which has one of its own
make_repo "$work/inner"
commit "$work/inner" --allow-empty
make_repo "$work/middle"
submodule() { git -C "$1" -c protocol.file.allow=always submodule --quiet "${@:2}"; }
submodule "$work/middle" add "$work/inner" inner
commit "$work/middle"
make_repo "$many/super" https://github.com/alice/super.git
submodule "$many/super" add "$work/middle" libs/middle
submodule "$many/super" update --init --recursive
for sub in libs/middle libs/middle/inner; do
    git -C "$many/super/$sub" remote set-url origin https://github.com/alice/sub.git
done

out=$(run "$many" --)
[[ $out == *"Not in a git repository"*"pass -r"* && $out == *"status 1" ]] || fail "no -r: $out"
expect_same "without -r, a folder of repositories" none "$(local_email "$many/alias")"

mkdir "$many/super/docs"
expect_same "without -r, a repository with submodules" "Address: me@example.com
  set            super: global@example.com -> me@example.com
Its submodules are not included; pass -r for them too.
status 0" "$(run "$many/super/docs" -- me@example.com)"
expect_same "without -r, the submodule" none "$(local_email "$many/super/libs/middle")"

expect_same "-r from a subfolder of a repository" "Dry run: nothing is changed
Address: me@example.com
Searching for repositories in $many/super
  up to date     super
  would set      super/libs/middle: global@example.com -> me@example.com
  would set      super/libs/middle/inner: global@example.com -> me@example.com
status 0" "$(run "$many/super/docs" -- --recursive --dry-run me@example.com)"

expect_same "-r in a folder" "Address: $noreply
Searching for repositories in $many
  set            alias: global@example.com -> $noreply
  skipped        gitlab (not on GitHub)
  skipped        lookalike (not on GitHub)
  set            my project: global@example.com -> $noreply
  set            no remote: global@example.com -> $noreply
  set            plain/deeper: global@example.com -> $noreply
  set            super: me@example.com -> $noreply
  set            super/libs/middle: global@example.com -> $noreply
  set            super/libs/middle/inner: global@example.com -> $noreply
  set            two: global@example.com -> $noreply
  set            worktree: var@example.com -> $noreply
status 0" "$(run "$many" -- -r)"
expect_same "alias" "$noreply" "$(local_email "$many/alias")"
expect_same "name with a space" "$noreply" "$(local_email "$many/my project")"
expect_same "submodule of a submodule" "$noreply" "$(local_email "$many/super/libs/middle/inner")"
expect_same "the worktree's repository" "$noreply" "$(local_email "$one")"
expect_same "not on GitHub" none "$(local_email "$many/gitlab")"
expect_same "in node_modules" none "$(local_email "$many/node_modules/package")"
expect_same "behind a symlink" none "$(local_email "$work/outside")"

# A repository that cannot be changed is reported, and the others still are changed
touch "$many/alias/.git/config.lock"
out=$(run "$many" -- -r me@example.com)
[[ $out == *"  failed         alias"* && $out == *"status 1" ]] || fail "locked config: $out"
expect_same "after a failure" me@example.com "$(local_email "$many/two")"

## ERRORS ##

out=$(run "$many/plain/deeper" GH_LOGGED_OUT=1 --)
[[ $out == *SHELLMOI_NOREPLY_EMAIL* && $out == *"status 1" ]] || fail "no address: $out"

mkdir "$work/empty"
out=$(run "$work/empty" -- -r)
[[ $out == *"No git repositories"* && $out == *"status 1" ]] || fail "no repositories: $out"

for bad in nope 'a b@example.com' '<a@example.com>' a@b@c @example.com a@ ''; do
    out=$(run "$one" -- "$bad")
    [[ $out == *"Not an email address"* && $out == *"status 2" ]] || fail "accepted '$bad': $out"
done
out=$(run "$one" -- --nope)
[[ $out == *"Unknown option"* && $out == *"status 2" ]] || fail "unknown option: $out"
out=$(run "$one" -- a@example.com b@example.com)
[[ $out == *Usage* && $out == *"status 2" ]] || fail "two addresses: $out"

echo "PASS"
