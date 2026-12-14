# Git

- Write commit messages as a single line, with no body and no trailers.
- Follow Conventional Commits: `type: description` in lowercase imperative, with types such as `feat`, `fix`, `refactor`, `docs`, `style`, `test`, `build`, `ci`, `chore`, `perf` (an optional scope is fine, e.g. `feat(player): …`).

<!-- clove:begin (written by `clove agents install`; `clove agents remove` takes it out) -->
## clove
In repos clove manages (`clove repos` lists them), make worktrees with `clove new <branch> --json` (ready in ~1s with dependencies installed; prints the path), never `git worktree add`. Run `clove guide` before using clove: it covers running commands in a clone, removing only your own clones, and finding clones the service pruned after their PR merged (`clove log`). Working on a clone's PR, `clove prs --json` says if checks fail, review asks for changes or it conflicts.
<!-- clove:end -->
