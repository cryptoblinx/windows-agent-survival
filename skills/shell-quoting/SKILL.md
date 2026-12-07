---
name: shell-quoting
description: Use when a command that works in Linux or Git Bash must be pasted into PowerShell, especially `ssh host '...'` with inner double quotes or `$variables`, or when `bash`/`wsl` is called from Windows and paths come out wrong ("C:/Program Files/Git/home/..." instead of /home/..., "No such file", a script that prints success but saved an empty file, "bash\r: command not found").
---

# Quoting between PowerShell, Git Bash and WSL

## The trap

Three layers rewrite your command before the program sees it.

1. **PowerShell 5.1 drops inner double quotes** when it builds the argument list for a native program, even inside single quotes. `ssh host 'curl -H "Content-Type: application/json" ...'` arrives on the far side as `-H Content-Type: application/json`: curl treats `application/json` as a host and `printf` splits its arguments. A key written by such a command came out corrupt.
2. **PowerShell expands `$name` inside double quotes** before sending. Escaping with a backslash does not help, because PowerShell's escape character is the backtick. A remote command that used `$u` saved an empty file and still printed "SAVED", because the echo did not depend on the result.
3. **A bare `bash` in PowerShell is WSL's bash**, not Git Bash. Git Bash itself rewrites arguments that look like Unix paths (`/home/x` becomes `C:/Program Files/Git/home/x`) before `wsl.exe` sees them, and expands `$var` in double quotes first. Text piped from PowerShell 5.1 into `wsl ... bash -s` carries CRLF, which breaks the script.

## Do this instead

1. Put anything with quotes or variables in a script file, and send only a quote-free command:

```powershell
ssh user@host "bash /srv/app/bin/save-thing.sh"
```

2. If the remote command must use a shell variable, wrap it in single quotes with no inner quotes, and confirm from the result, not from an `echo`:

```powershell
ssh user@host 'printf "X=%s\n" "$v" > cfg'          # breaks: inner quotes vanish
ssh user@host 'grep -c ^NAME= cfg'                   # fine: no inner quotes
ssh user@host 'test -s cfg && echo FILE_NOT_EMPTY'   # confirm from the result
```

3. To test a command locally exactly as the remote shell would run it, use Git's bash by full path:

```powershell
& "C:\Program Files\Git\bin\bash.exe" -c 'echo "$HOME"'
```

4. From Git Bash, stop path rewriting for the one call, and feed scripts from a file rather than inline quotes:

```sh
MSYS_NO_PATHCONV=1 wsl.exe -d mydistro -u root -- bash -s < script.sh
```

5. To push files into a distro that has no `C:\` mount, stream a tar from Git Bash, not PowerShell (PowerShell corrupts binary pipes):

```sh
tar -cf - ./dir | MSYS_NO_PATHCONV=1 wsl.exe -d mydistro -u root -- tar -xf - -C /dest
```

6. When you hand a command to a person to paste, give it for the shell they are actually in, and prefer one line with no inner quotes.

## How to check

Make the command prove its own result: `grep -c` on the saved line, `wc -c` on the file, and only then print a success word derived from that number. Check `which bash` (or `Get-Command bash`) before trusting which shell you got. For CRLF, count `\r` bytes in the script (see file-writing-traps).

## Memory

PowerShell eats inner quotes and expands `$vars`; script files plus quote-free commands, full path for Git's bash, `MSYS_NO_PATHCONV=1` for WSL.
