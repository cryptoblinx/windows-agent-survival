---
name: service-accounts
description: Use when installing an application as a Windows service (WinSW, NSSM, sc.exe) under a virtual `NT SERVICE\name` account, when WMI `Win32_Service.Change` returns 22, when a service cannot start a Python interpreter that uv chose, or when writing an elevated install script and its folder permissions.
---

# Windows services under virtual accounts

## The trap

A service run as LocalSystem can do far too much. A virtual account (`NT SERVICE\<service name>`) is the safer default, with no password to store. But three things go wrong in the install script.

1. **WMI cannot set the account.** `Win32_Service.Change` returns code 22 for virtual accounts, even though the account resolves to an `S-1-5-80-...` SID. If the script then carries on, the service stays on LocalSystem with AUTO_START.
2. **uv picks a Python the service cannot run.** uv may select an interpreter in the user profile, such as the Microsoft Store one. The service account cannot execute it.
3. **Permissions that are too generous.** A service with write access to the runtime or wrapper folders can alter code the administrator later runs.

## Do this instead

1. Set the account with `sc.exe`, no password:

```powershell
sc.exe config myservice obj= "NT SERVICE\myservice"
```

   Note the space after `obj=`; it is required.
2. Verify right away, and uninstall the service before throwing if it is wrong, so a failed install never leaves a LocalSystem service running:

```powershell
$n = (Get-CimInstance Win32_Service -Filter "Name='myservice'").StartName
if ($n -ne 'NT SERVICE\myservice') { sc.exe delete myservice; throw "wrong account: $n" }
```

3. Build the venv with a Python inside the app folder:

```powershell
$env:UV_PYTHON_PREFERENCE = 'only-managed'
$env:UV_PYTHON_INSTALL_DIR = 'C:\apps\myapp\python'
uv venv C:\apps\myapp\.venv
```

4. Lock the tree down:

```powershell
icacls C:\apps\myapp /inheritance:r /grant "Administrators:(OI)(CI)F" "SYSTEM:(OI)(CI)F" `
  "NT SERVICE\myservice:(OI)(CI)RX"
icacls C:\apps\myapp\data /grant "NT SERVICE\myservice:(OI)(CI)M"
```

   Modify rights only on data folders, never on the runtime or the wrapper. Lock secret files to Administrators and SYSTEM the moment you create them, not at the end of the install.
5. `#Requires -RunAsAdministrator` fails in a normal window. Open an elevated one that stays open:

```powershell
Start-Process powershell -Verb RunAs -ArgumentList '-NoExit','-ExecutionPolicy','Bypass','-File','C:\apps\install.ps1'
```

## How to check

`sc.exe qc myservice` shows `SERVICE_START_NAME`. `icacls C:\apps\myapp\runtime` should show the service with read and execute only. Start the service and read its log for the interpreter path it used.

## Memory

Virtual accounts: `sc.exe config obj=`, never WMI Change (22); verify StartName; uv `only-managed`; Modify only on data folders.
