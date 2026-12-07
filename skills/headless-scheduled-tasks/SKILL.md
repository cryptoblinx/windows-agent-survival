---
name: headless-scheduled-tasks
description: Use when creating or editing a Windows scheduled task, startup job or background script that must not show a window, or when a "hidden" Python or PowerShell job flashes a console, dies when a terminal tab is closed, or a program installed from inside the Claude desktop app cannot be found in AppData. Also use before the first commit in a new repo when agent hooks write logs into the working folder.
---

# Background jobs on Windows without windows

## The trap

Four ways "run quietly in the background" fails on Windows.

1. **`powershell.exe -WindowStyle Hidden` still creates the console first**, then hides it. A task that fires every 15 minutes flashes a window over whatever the user is watching. A `.cmd` as the task action opens a full cmd window for as long as it runs.
2. **A venv's `pythonw.exe` made by uv is a console program** (PE subsystem 3), not a windowless one. Windows Terminal opens a visible tab for it, and closing that tab kills the job. The first watcher died exactly that way.
3. **Installers run from inside the Claude desktop app are redirected.** The app is packaged (MSIX), so a program it installs under `AppData` really lands in `C:\Users\you\AppData\Local\Packages\<Claude package>\LocalCache\...`. From inside the app both paths look the same; from Explorer only the real one exists, and data the program writes later goes to the real `AppData`. Uninstalling the app takes those programs with it.
4. **Agent hooks can write `logs\*.json` and `.claude\data\sessions\` into the working folder.** They contain prompts and tool output, and a quick `git add -A` commits them.

## Do this instead

1. For a task that runs in the signed-in user's session (LogonType Interactive), make the action `conhost.exe` with `--headless`:

```powershell
$action = New-ScheduledTaskAction -Execute 'conhost.exe' `
  -Argument '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\Users\you\bin\job.ps1'
# or:  --headless cmd /c "C:\Users\you\bin\job.cmd"
```

2. Tasks that run as SYSTEM need no change: they cannot draw on the user's desktop.
3. For a long-lived hidden Python job, launch the base interpreter's `pythonw.exe` (the `home =` line in `.venv\pyvenv.cfg` tells you where it is) and add the venv's packages inside the script:

```python
import site
site.addsitedir(r"C:\proj\.venv\Lib\site-packages")
```

4. To start something that must outlive your shell, launch it through Explorer: `Start-Process explorer.exe C:\path\to\shortcut.lnk`.
5. Install desktop programs with a command the user runs in a normal terminal. If you did install from the app, say where it landed.
6. Add `logs/` and `.claude/` to `.gitignore` before the first `git add` in any new repo.

## How to check

```powershell
Get-ScheduledTask -TaskName 'my task' | Select -Expand Actions | Select Execute, Arguments
Start-ScheduledTask 'my task'; (Get-ScheduledTaskInfo 'my task').LastTaskResult   # 0 = ok
```

Watch the screen when you run it by hand. A process list from inside the app can miss real processes, so ask the program itself ("already running" lock) before deciding it is down.

## Memory

`conhost.exe --headless` for interactive tasks; a uv venv's pythonw is a console; the Claude app's installs land in LocalCache; gitignore hook folders first.
