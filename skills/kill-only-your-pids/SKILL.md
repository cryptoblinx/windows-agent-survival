---
name: kill-only-your-pids
description: Use when an agent or sub-agent starts dev servers, test servers or databases on a Windows machine and needs to free a port or stop them, when tempted to run `taskkill /IM node.exe`, `pkill`, `Stop-Process -Name` or any kill-by-name, or when asked to start, restart or repair Docker Desktop.
---

# Kill only what you started

## The trap

On a developer machine several projects run at once: other sessions' dev servers, a database, a trading or build process. `taskkill /IM node.exe /F` frees your port and also kills every Node process on the PC, including work you cannot see and cannot restore. A sub-agent did exactly this to free one port.

Docker Desktop is the same kind of hazard. Launching it from an agent to get a throwaway database ran into stale socket files under `%LOCALAPPDATA%\Docker\run\`, a crashed backend, and an error dialog that offered "Reset to factory defaults". The report said the reset removed CLI plugins and extensions. Treat the detail as unconfirmed; the rule does not need it to be true.

## Do this instead

1. Start servers in a way that records their PID. Prefer the tool's background mode and note the id it gives you.
2. To free a port, find who owns it, check that it is yours, then kill that PID only:

```powershell
Get-NetTCPConnection -LocalPort 3000 -State Listen | Select OwningProcess
Get-CimInstance Win32_Process -Filter "ProcessId=12345" | Select ProcessId, CommandLine
Stop-Process -Id 12345
```

   Git Bash equivalent: `netstat -ano | grep ":3000"` then `taskkill /PID 12345 /F`.
3. If the port is held by something you did not start, do not kill it. Pick another port, or wait and ask.
4. Put one sentence in every brief you give a sub-agent that runs servers: stop only the PIDs you started, found by port, never by name. When you review a report, treat a kill-by-name as a finding to surface.
5. Do not start, restart or repair Docker Desktop from an agent. Ask first. If the need is a database for verification, run a throwaway cluster from the installed PostgreSQL binaries instead:

```powershell
& "C:\Program Files\PostgreSQL\17\bin\initdb.exe" -D $env:TEMP\pgscratch -U postgres -A trust
# set port = 55432 in postgresql.conf, then run postgres.exe -D ... as a background job
```

   Do not use `pg_ctl start -w` in a foreground shell, which hangs. Never touch the installed `postgresql-x64-17` service. Put Python packages in a throwaway venv, not the global interpreter, and delete scratch folders with `Remove-Item`.

## How to check

After stopping, list listeners on your ports (`Get-NetTCPConnection -State Listen`) and confirm the other processes you saw earlier (`Get-Process node`) are still there.

## Memory

Never kill by name; find the PID by port, confirm it is yours. Do not launch Docker Desktop from an agent.
