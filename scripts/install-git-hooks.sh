#!/bin/sh
# Run by the "prepare" script. Installs the husky hooks, then makes core.hooksPath absolute.
#
# husky sets it to the relative ".husky/_", which every linked worktree resolves against itself: one
# without installed dependencies has no hooks, and git says nothing. This points all of them at the
# main checkout's hooks. When that folder cannot be found, a working path set earlier is kept.
#
# Accepted trade-off, as in the "Worktrees" section of the rea README: the hook files that run are the
# main checkout's, not the worktree's own. A branch that edits .husky/ is therefore checked by the
# main checkout's version until it is merged and pulled there. CI still runs lint, format, types
# and tests on every PR, but not the Codex review.
#
# Needs git 2.31 or later, which the rea worktree setup already requires. With an older git, a linked
# worktree keeps the path that was set before.
before="$(git config core.hooksPath)"
husky || exit 1
[ "${HUSKY-}" = 0 ] && exit 0 # husky skipped the install, so leave the setting alone

common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || exit 0
if [ "$(git rev-parse --path-format=absolute --git-dir)" = "$common" ]; then
  hooks="$(git rev-parse --show-toplevel)/.husky/_" # this is the main checkout
else
  main="$(dirname "$common")"
  hooks="$main/.husky/_"
  # A separate git directory can sit inside an unrelated checkout. Do not use that one's hooks.
  [ "$(git -C "$main" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" = "$common" ] || hooks="$before"
fi
[ -x "$hooks/pre-push" ] || hooks="$before"
if [ -x "$hooks/pre-push" ]; then git config core.hooksPath "$hooks"; fi

# With a --separate-git-dir repository git does not record where the main checkout is ("git worktree
# list" shows the git directory), so a linked worktree cannot find it until this ran there once.
case "$(git config core.hooksPath)" in
  /*) ;;
  *) echo "install-git-hooks: other worktrees may have no git hooks. Install dependencies in the main checkout once." >&2 ;;
esac
