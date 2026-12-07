---
name: worktree-venv-junction
description: Use when creating, using or deleting a git worktree on Windows, especially a Python project, when tempted to share `.venv` or `node_modules` with `mklink /J` or a symlink, or when `git worktree remove` fails with "Directory not empty" or "Permission denied" and leftover folders remain.
---

# Git worktrees on Windows: junctions and leftovers

## The trap

A worktree is a full second checkout. To skip a slow setup it is tempting to junction the main checkout's `.venv` into it. That is dangerous: `git worktree remove --force` recurses through the junction and empties the real venv of the main checkout. It happened to a live service's runtime; only luck kept it idle.

It is also wrong for a second reason. An editable install points at the main checkout, so scripts in the worktree import the main checkout's code unless `PYTHONPATH` says otherwise.

Cleanup has its own traps. `git worktree remove` often dies halfway with "Directory not empty" (locked or very long paths under `node_modules`). By then git has already unregistered the worktree, so the leftover folder no longer shows in `git worktree list`. If your shell's working directory is inside the worktree, removal also fails with "Permission denied".

## Do this instead

1. Give each worktree its own environment. With uv this takes about two minutes:

```powershell
uv venv; uv pip install -e ".[dev]"
```

   Or call the main venv's interpreter by absolute path and point at the worktree's code:

```powershell
$env:PYTHONPATH = "C:\work\proj-wt\src"; C:\work\proj\.venv\Scripts\python.exe -m pytest
```

2. Before any removal, list the worktree root and refuse while a junction or symlink sits inside:

```powershell
Get-ChildItem C:\work\proj-wt -Force | Where-Object { $_.Attributes -match 'ReparsePoint' }
```

3. Leave the folder first (`Set-Location C:\work`), then `git worktree remove <path>`.
4. For a leftover folder, prove nothing unique is in it. Walk it, skipping `node_modules`, `.next`, `__pycache__`, `dist` and similar, then hash every remaining file and ask git whether it knows the content:

```sh
find . -type f -not -path '*/node_modules/*' -not -path '*/.next/*' -not -path '*/__pycache__/*' \
 | git -C /c/work/proj hash-object --stdin-paths | git -C /c/work/proj cat-file --batch-check | grep missing
```

   Anything reported `missing` is not in git: move it aside or ask. Never delete it.
5. Delete from PowerShell, not Git Bash (which mangles the `\\?\` prefix). `rmdir /s` removes junctions without following them:

```powershell
cmd /c "rmdir /s /q `"\\?\$path`""
```

6. Branch with "commits not in main": `git cherry -v main <branch>`. Lines starting with `-` are already in main under other hashes. With no `+` lines, delete with `git branch -D` (`-d` refuses because hashes differ). Check `git branch -r` first.

## How to check

Run the main checkout's tests afterwards. The same count as before means the shared dependencies were untouched.

## Memory

Never junction a venv into a worktree: `worktree remove` follows it. Own venv, absolute interpreter, prove the leftovers are in git, then `rmdir /s`.
