---
name: file-writing-traps
description: Use when an agent writes or patches files on Windows: Python `open(path, "w")` on a script or YAML that will run on Linux, a heredoc (`cat <<'EOF'`) containing backslashes, regexes, Windows paths or `\n`, or a whole-file rewrite with the Write tool of a file that has `\uXXXX` escapes. Triggers on "set -euo pipefail\r", "unexpected EOF while looking for matching", a patch script that matches nothing, or an invisible character in a diff.
---

# File-writing traps on Windows

## The trap

Three ways a file ends up different from what you meant, each silent.

1. **Python text mode writes CRLF.** On Windows, `open(path, "w")` turns every `\n` into `\r\n`. A shell script or YAML patched this way and then packed into a tar, copied or uploaded (anything that skips Git's line-ending normalisation) arrives on Linux with `\r` on every line and fails with `set: pipefail\r: invalid option` or `bad interpreter`. A `.gitattributes` rule does not save you, because the file never went through Git.
2. **Heredocs through the agent's Bash tool lose backslashes.** The command text is rewritten before Git Bash parses it, even with a quoted delimiter. A long document died with "unexpected EOF while looking for matching `'`", and a patch script whose strings held `\\n` never matched the target.
3. **The Write tool turns an escape into the literal character.** Rewriting a whole file that contains a code escape such as `\u00a0` can store the real non-breaking space instead. It is invisible in the editor and the diff, and tests still pass because the behaviour is the same. Repairing it with `sed` eats the backslash and leaves `'00a0'`.

## Do this instead

1. Patch files with the Edit tool, or Write for new files. Use Bash only for commands.
2. If Python must write a file, switch off newline translation both ways:

```python
with open(path, "r", encoding="utf-8", newline="") as f:
    text = f.read()
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text)
```

3. For any script longer than one line or containing a backslash, create it with Write, then run it from its path, for example `python -I C:\Users\you\scratch\patch.py`.
4. After touching a Unicode escape region, inspect it, and restore with a script that builds the backslash from `chr(92)` rather than typing one:

```sh
grep -n 'NBSP' file.tsx | cat -A
```

5. Prefer Edit on just the changed lines over rewriting a whole file that has escapes.
6. Tell any sub-agent you brief about these three rules, since they hit them too.

## How to check

Count CR bytes directly. Do not use `grep $'\r'`, which reports wrongly in this shell:

```powershell
python -c "import sys;print(open(sys.argv[1],'rb').read().count(b'\r\n'))" bin\deploy.sh
```

Expect 0 for anything that runs on Linux. For invisible characters, `cat -A` (or `grep -nP '[^\x00-\x7F]' file`) shows `M-BM- ` for a stray NBSP.

## Memory

Python text mode writes CRLF, heredocs eat backslashes, Write turns `\u` escapes into real characters: use Edit, `newline=""`, `chr(92)`, and count the bytes.
