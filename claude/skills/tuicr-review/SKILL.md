---
name: tuicr-review
description: Open a new Zellij tab in the worktree/folder Claude is working in and launch tuicr there so the user can review the changes. Use when the user says "/tuicr-review", "open tuicr", "open the review", "let me review this", "review tab", or asks to review Claude's changes in tuicr.
---

# tuicr review tab

Opens tuicr (code review TUI) in a new Zellij tab, rooted in the repo or worktree where the work is happening. The user does the review; Claude only opens the tab.

The user can run the same script with no model call: `! tuicr-review [args]`.

## Steps

1. Run the script, pointing it at the folder you are working in (the worktree you entered or edited, not the session's start folder):

   ```bash
   ~/.claude/skills/tuicr-review/tuicr-review -C "<folder you are working in>" <tuicr args>
   ```

   It resolves the repo root, names the tab `review:<branch>`, goes to that tab if it already exists, and outside Zellij prints the command for the user to run instead.

2. Relay its one-line output. Do not wait for the review or read the pane unless asked.

## tuicr arguments

| Situation | Args |
| --- | --- |
| Default: the user picks in the selector (unstaged, staged, commits) | none |
| Only uncommitted changes to review | `-w` |
| Whole branch against its base | `-r <base>..HEAD` (add `-w` to include uncommitted changes) |
| One file or folder | `-p <path>` |
| A pull request | `pr <number>` |

Arguments the user gives after the skill name are passed to tuicr as is.

## Getting the review back

tuicr exports comments to the clipboard by default. When the user says they have finished and exported, read it with `pbpaste` and act on the comments.
