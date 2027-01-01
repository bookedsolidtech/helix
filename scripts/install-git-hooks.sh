#!/bin/sh
# Run by the "prepare" script. Installs the husky hooks, then makes core.hooksPath absolute.
#
# husky sets it to the relative ".husky/_", which every linked worktree resolves against itself: one
# without installed dependencies has no hooks, and git says nothing. This points all of them at the
# main checkout's hooks. When that folder cannot be found, a working path set earlier is kept.
before="$(git config core.hooksPath)"
husky || exit 1

common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || exit 0
if [ "$(git rev-parse --path-format=absolute --git-dir)" = "$common" ]; then
  hooks="$(git rev-parse --show-toplevel)/.husky/_" # this is the main checkout
else
  hooks="$(dirname "$common")/.husky/_"
fi
[ -x "$hooks/pre-push" ] || hooks="$before"
if [ -x "$hooks/pre-push" ]; then git config core.hooksPath "$hooks"; fi

# With a --separate-git-dir repository git does not record where the main checkout is ("git worktree
# list" shows the git directory), so a linked worktree cannot find it until this ran there once.
case "$(git config core.hooksPath)" in
  /*) ;;
  *) echo "install-git-hooks: other worktrees may have no git hooks. Install dependencies in the main checkout once." >&2 ;;
esac
