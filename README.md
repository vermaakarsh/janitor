<img src="assets/icon.png" width="160" alt="Janitor, a grumpy black cat holding a broom">

# Janitor

**LLMs build the show. Janitor sweeps the stage.**

A command for the Mac that finds the disk space coding agents and developer tools leave behind, and clears it after
asking you.

## Install

```sh
brew tap vermaakarsh/janitor https://github.com/vermaakarsh/janitor
brew install vermaakarsh/janitor/janitor
```

Homebrew asks if you trust it: answer `y`, and wait until it is done before you type the next command.

## Use

```sh
janitor scan               # look; deletes nothing
janitor clean --dry-run    # what a clean would clear; deletes nothing
janitor clean              # clear it: asks about each area, then once more
```

In a scan, the colour of the bullet says what may go:

| | Example | |
|---|---|---|
| 🟢 `•` | `npm` 2.4 GB | safe: comes back by itself |
| 🟡 `◦` | `worktrees` 1.1 GB | unclear: goes only when you name it, or after you quit its app |
| 🔵 `◆` | `ollama` 8.0 GB | stays: only shown |

## What it never touches

- Your documents and code, and work that is not saved anywhere else
- Chats, memories, settings and logins of your agents
- AI models and Docker volumes
- Security, VPN, password and backup tools
- Folders that are in use, or that it is not sure about

**There is no undo:** what it clears is gone, except app installers, which go to the Trash. Yellow areas can hold
things that do not come back, such as chats an editor kept for deleted projects. They go only if you name them.

## More commands

| Command | |
|---|---|
| `janitor list cursor` | every folder of an area |
| `janitor storage` | what fills the disk |
| `janitor exclude ~/work` | leave a folder alone |
| `janitor "run daily at 9 PM"` | look every evening, and ask in a window |
| `janitor log` | what was cleared |
| `janitor help` | everything else |

**Update:** `brew update && brew upgrade janitor`<br>
**Uninstall:** `janitor schedule off`, `brew uninstall janitor`, `brew untap vermaakarsh/janitor`

## Against AI slop, from start to end

Janitor works at the end: it clears what coding agents leave behind on your Mac.
[entropy](https://github.com/vermaakarsh/entropy) works at the start: it keeps slop out of your code before it is merged.

## About me

I am [Akarsh](https://github.com/vermaakarsh). I build software, and write about architecture, data and AI at
[vakarsh.in](https://vakarsh.in/). [My other projects](https://github.com/vermaakarsh#projects-and-teaching)

---

This is an early version, tested on Macs with Apple silicon (macOS 15, 26 and 27) but not on Intel.

[How it decides what is safe, and all details](docs/details.md) · [Contributing](CONTRIBUTING.md) ·
[Security](SECURITY.md) · [MIT licence](LICENSE)
