<h1 align="center">Welcome to windows-agent-survival 👋</h1>
<p>
  <a href="https://github.com/cryptoblinx/windows-agent-survival/graphs/commit-activity" target="_blank">
    <img alt="Maintenance" src="https://img.shields.io/badge/Maintained%3F-yes-green.svg" />
  </a>
  <a href="LICENSE" target="_blank">
    <img alt="License: AGPL-3.0" src="https://img.shields.io/github/license/cryptoblinx/windows-agent-survival" />
  </a>
  <img alt="Claude Code skills" src="https://img.shields.io/badge/Claude%20Code-skills-orange" />
</p>

> Claude Code skills for the Windows traps that quietly break coding agents: pipes, quoting, line endings, scheduled tasks and more.

Ten [Claude Code](https://claude.com/claude-code) skills for people who run coding agents on
Windows. Each one covers a trap that costs real time because it fails quietly: a secret that
gains a hidden byte, a file that turns to CRLF, a scheduled task that flashes a window, a
cleanup command that deletes the wrong folder.

Every skill is one short page: the trap, the commands to use instead, how to check, and a
one-line summary. They come from things that went wrong on a Windows 11 machine with
PowerShell 5.1, Git Bash, WSL, uv and Microsoft Office, and they use those tools' real
commands and error messages.

## The skills

| Skill | Use it when |
|---|---|
| [secrets-through-pipes](skills/secrets-through-pipes/SKILL.md) | A secret goes from PowerShell 5.1 into `ssh` or another program through a pipe |
| [shell-quoting](skills/shell-quoting/SKILL.md) | A command passes through PowerShell, Git Bash or WSL and its quotes, `$vars` or paths change |
| [file-writing-traps](skills/file-writing-traps/SKILL.md) | The agent writes files with Python, a heredoc or the Write tool |
| [headless-scheduled-tasks](skills/headless-scheduled-tasks/SKILL.md) | A scheduled or background job must run without a window |
| [worktree-venv-junction](skills/worktree-venv-junction/SKILL.md) | Creating or deleting git worktrees, or sharing a venv between checkouts |
| [kill-only-your-pids](skills/kill-only-your-pids/SKILL.md) | An agent starts servers, frees ports, or is asked to touch Docker Desktop |
| [office-files-via-com](skills/office-files-via-com/SKILL.md) | Recalculating .xlsx or rendering .docx with Office installed and no LibreOffice |
| [service-accounts](skills/service-accounts/SKILL.md) | Installing an app as a Windows service under a virtual account |
| [test-environment-traps](skills/test-environment-traps/SKILL.md) | Tests flake on Windows, lock tests pass on SQLite, or Playwright uses the wrong GPU |
| [invisible-chars-in-cli-env](skills/invisible-chars-in-cli-env/SKILL.md) | An env var set from a Windows CLI gives 401s or a warning badge in the dashboard |

## Install

Copy the skills into your Claude Code skills folder.

macOS / Linux:

```sh
./bin/install.sh            # all skills, for every project (~/.claude/skills)
./bin/install.sh ./my-app   # only for one project (my-app/.claude/skills)
```

Windows (PowerShell):

```powershell
.\bin\install.ps1
.\bin\install.ps1 -Project .\my-app
```

Or copy the folders under `skills/` by hand. Restart Claude Code. The skills trigger on their
own when you hit the situations in their descriptions.

## Limits

- Written against Windows 11, Windows PowerShell 5.1, Git for Windows and WSL 2. PowerShell
  7 avoids some traps (the BOM on pipes, for one) and has others.
- Some findings come from a single incident. Where a note says "unconfirmed" or "worked
  once", the skill says so. Test a destructive step on something you can lose first.
- The skills give commands and checks. They don't change your settings, and the scripts here
  are examples to adapt.
- Office behaviour depends on the installed version and language settings.

## Author

👤 **cryptoblinx**

* GitHub: [@cryptoblinx](https://github.com/cryptoblinx)

## 🤝 Contributing

Contributions, issues and feature requests are welcome!<br />Feel free to check the [issues page](https://github.com/cryptoblinx/windows-agent-survival/issues).

## Show your support

Give a ⭐️ if this project helped you!

## 📝 License

Copyright © 2026 [cryptoblinx](https://github.com/cryptoblinx).<br />
This project is [AGPL-3.0](LICENSE) licensed. Use them, change them and share them; if you share a changed version, it stays under the same license.

***
_This README was generated with ❤️ by [readme-md-generator](https://github.com/kefranabg/readme-md-generator)_
