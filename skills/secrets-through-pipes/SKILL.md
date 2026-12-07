---
name: secrets-through-pipes
description: Use when a secret, token or any exact string has to travel from Windows PowerShell 5.1 into another program through a pipe (`$key | ssh host ...`, `echo $x | native.exe`, `Get-Content f | tool`), or when an HTTP call fails with "UnicodeEncodeError ... '﻿'", "invalid header value", a 401 on a key that looks right, or a stored value that is 3 bytes or one character too long.
---

# Secrets through PowerShell pipes

## The trap

Windows PowerShell 5.1 does not pipe raw bytes to a native program. It encodes the text with `$OutputEncoding`, which for UTF-8 includes a byte order mark (BOM, `EF BB BF`), and it ends the string with `\r\n`. A script on the other side reads that as part of the value. A key piped this way into `ssh host 'bash save-key.sh NAME'` is stored as BOM + key + CR.

Nothing complains at write time. The value only breaks later, when something builds an HTTP header from it: Python's `http.client` raises `UnicodeEncodeError: 'latin-1' codec can't encode character '﻿' in position 7`, or a server answers 401 to a key that looks perfect on screen. Often a paid API call has already gone out by then.

## Do this instead

1. Do not pipe a secret from PowerShell 5.1 to a native executable. Not to `ssh`, not to `docker login --password-stdin`, not to `gh auth login --with-token`, not to `vercel env add`.
2. Let the receiving side ask for it. Open an interactive session (`ssh -t host`) and run the script there, so the key is typed or pasted straight into the remote prompt (`read -rs KEY`).
3. If a pipe is unavoidable, use PowerShell 7 (no BOM by default), or run the pipe from Git Bash, where `printf %s "$KEY" | ssh host 'cat > file'` sends bytes unchanged.
4. If a bad value is already stored, clean it where it lives. On a Linux host:

```sh
# strip a BOM right after NAME= and any trailing CR, in place
sed -i 's/^\(NAME=\)\xEF\xBB\xBF/\1/; s/\r$//' /path/to/config
```

5. Never fix it by printing the value to look at it. Print facts about it instead.

## How to check

Verify without showing the secret. On the host that holds it:

```sh
grep -c '^NAME=' config                         # exactly 1
grep '^NAME=' config | cut -d= -f2- | tr -d '\n' | wc -c    # expected length
grep '^NAME=' config | LC_ALL=C grep -c -P '[^\x20-\x7E]'   # 0 = pure printable ASCII
```

If the length is 3 too long, it is the BOM. If it is 1 too long, it is the CR.

## Memory

PowerShell 5.1 pipes add a BOM and a CR; type secrets into an interactive session and check length and ASCII, never the value.
