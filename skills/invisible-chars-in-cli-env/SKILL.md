---
name: invisible-chars-in-cli-env
description: Use when an environment variable, password or API key set from a Windows terminal (`vercel env add`, `gh secret set`, `heroku config:set`, `railway variables`) behaves wrongly in the deployed app, giving a 401 or "invalid credentials" although the code is correct, or when a hosting dashboard flags the variable with a warning badge such as "Needs Attention".
---

# Invisible characters in variables set from the CLI

## The trap

A login kept answering 401 while the code was right. A second login using the same code path worked. The difference was one environment variable, entered with `vercel env add` from PowerShell (interactive once, piped once). It had been stored with an invisible character, such as a BOM, carriage return or stray newline. The hosting dashboard showed a "Needs Attention" badge on exactly that variable.

The CLI looks fine, the value looks fine, and the app's comparison simply fails. The same applies to any CLI that reads a value from a pipe or a Windows console (see secrets-through-pipes).

A second false lead: testing with `curl.exe -u USER` from PowerShell gave a 401 even for the login that worked, because of how PowerShell passed the argument.

## Do this instead

1. For passwords and keys, set the value in the provider's web panel: edit the variable by hand, paste once, and use the eye icon to reveal it. No warning badge should remain.
2. If you must use the CLI, run it from Git Bash with `printf %s "$VALUE" | vercel env add NAME production` (no trailing newline), never from PowerShell 5.1.
3. After any change, redeploy. Variables are read at build or start time, so the old deployment keeps the old value.
4. Test through a browser in a private window, or with a client whose quoting you control (for example Git Bash `curl -u "user:$PASS"`), not PowerShell's `curl.exe`.
5. Look for the provider's warning markers before debugging code. A badge on one variable is cheaper to read than an hour of tracing.

## How to check

Compare the stored length with what you expect, using the provider's pull command:

```sh
vercel env pull .tmp-check   # use a throwaway file name; delete it afterwards
awk -F= '$1=="NAME"{print length($2)}' .tmp-check | cat -A
```

A CR or BOM shows up as `^M` or `M-oM-;M-?`. Do not print the value itself.

## Memory

Secrets typed through a Windows CLI can carry an invisible character: set them in the web panel, redeploy, and test in a clean browser.
