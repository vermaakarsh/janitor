# Janitor in detail

[What "safe" means](#what-safe-means) · [Areas](#areas) · [Reading a scan](#reading-a-scan) ·
[Cleaning](#cleaning) · [Leave something alone](#leave-something-alone) · [Schedules](#schedules) ·
[Settings](#settings) · [Security](#security) · [Limits](#limits) · [Without Homebrew](#without-homebrew)

## What "safe" means

**Safe** (green `•`): a tool makes it or downloads it again by itself, and nothing you wrote is in it. Two
exceptions: old logs of editors, IDEs and agents do not come back, and app installers go to the Trash.

**Unclear** (yellow `◦`): it takes a command to get it back, or it is gone for good. Janitor says which before
anything goes. It goes only when you name it, or after you quit its app.

**Stays** (blue `◆`): only shown, or on your list of exclusions.

The shapes tell them apart without colours, too.

Each rule below is checked twice: during the scan and again right before a folder goes.

- **A fence.** For each area there is a list of the only places and names it may ever delete. Any other path is
  refused, whatever the scan found.
- **Not in use.** Nothing goes that a running program works in, has a file open in, was started from, or names in its
  command line. Editors, browsers and apps must be closed before their caches go.
- **Not fresh.** Build folders, checkouts, logs and updates must be unchanged for 3 days, idle projects for 30.
- **Not yours.** In projects, only folders go that git ignores and that hold no saved file. Links are never followed,
  nor are other disks. Tests that are saved in git are never touched.
- **No data in it.** A build folder stays if it holds a database, keys, notebooks, tables, office files or trained
  models. So does a Rust `target` with things that Cargo does not put there, and a `coverage` folder without the
  report of a coverage tool.
- **Not your security tools.** Updates, caches, logs and installers of security, device management, VPN, password and
  backup tools stay, because a company may manage them. So does any such folder with VPN, password or antivirus in its
  name. `janitor help security-tools` lists the names, `janitor list security-tools` shows what it found. Homebrew's own
  clean-up can still drop old downloads of such apps.
- **In doubt, it stays.** When git, the file system or a tool gives no clear answer, nothing goes.

**Extra git checkouts** (`worktrees`) go only if nothing in them is unique: no uncommitted changes, every commit is
pushed or on another branch, and git ignores nothing in them but what tools make again, such as `node_modules`. A `.env`
or a local database keeps a checkout, also inside `dist`. One without a branch goes only if a branch has all its
commits. The branch always stays. `janitor list worktrees` also shows which stay, and why.

**Work folders of old Claude sessions** (`agent-temp`) can hold git work too. One with a repository of its own stays,
however deep it lies. One with an extra checkout goes only if that checkout would go by the rules above. If the folder
cannot be searched, or git gives no clear answer, it stays. `janitor list agent-temp` and a clean also show which stay,
and why. Files outside git are not checked: they are gone for good.

**Virtual environments** keep the caches in them, whatever their name: they belong to its packages.

**Packages** (`node_modules`, `.venv`) go only if a lock file says what to install. What you installed or changed in
them by hand does not come back. In idle projects a folder named `venv` counts as well, if it is a virtual environment,
with a `pyvenv.cfg` in it.

**Gone for good, so only by name:** `gone-projects` (what editors kept for projects that are gone, chats included),
`old-ide-settings` (settings and file history of older IDE versions), `cursor-history` (Cursor's snapshots of earlier AI
edits), `agent-temp` (work files of old Claude sessions) and `trash`.

**Never deleted:** Docker volumes, AI models, screenshots, your documents and code, and what agents keep in their own
folders: chats, memories, settings and logins. Nor the copies of your chats that the Episodic Memory plugin for Claude
Code makes in `~/.config/superpowers/conversation-archive`. A scan shows them as `chat-copies`: they grow, and some may
be the only copy of a chat. Turn the plugin off to stop it.

## Areas

| Group | Safe | Only by name |
|---|---|---|
| 1 `packages` | `uv`, `pip`, `npm`, `npx`, `cargo`, `go`, `homebrew` | |
| 2 `containers` | `docker-cache` | `docker-images` |
| 3 `projects` | `rust`, `python`, `reports` | `idle-packages` |
| 4 `git` | | `worktrees`, `worktree-packages` |
| 5 `ides` | `jetbrains`, `android-studio`, `vscode`, `vscode-insiders`, `cursor`, `windsurf`, `antigravity`, `kiro`, `trae`, `xcode` | `gone-editors`, `gone-projects`, `old-ide-settings`, `cursor-history` |
| 6 `agents` | `agent-versions`, `agent-caches`, `claude-app`, `codex-app` | `agent-temp` |
| 7 `browsers` | `chrome`, `brave`, `edge`, `comet`, `firefox` | |
| 8 `apps` | | `app-caches` |
| 9 `installers` | `installer-files`, `updaters` | |
| 10 `trash` | | `trash` |

`janitor help NAME` explains one. Commands take areas, groups and numbers: `janitor list 4`, `janitor clean git cursor`.

## Reading a scan

A scan ends with two summaries: the storage bar for the whole disk, and *Can be cleaned*, which shows from which group
the space comes. Its columns are safe, unclear, and *at most*. That last one is safe too, but uv, Homebrew or Docker
decide how much of it goes, so its sizes carry a `<`.

- `janitor list NAME` shows the folders behind a line, `janitor list large` all large files.
- 1 GB is 1000 MB, as macOS counts. The totals are those of System Settings. Space that macOS calls *purgeable* counts
  as available there; what is free right now stands beside it.
- The first scan, the first after a clean-up, and one every three days measure the whole disk and take up to a minute.
  In between, the parts of the bar can be up to three days old. `janitor storage` measures all of them anew.

**Likely duplicates** are large files with the same name and exactly the same size in different places, such as an AI
model in two projects. Janitor never deletes them: you decide which copy you need. It does not compare the contents. To
do that:

```sh
shasum -a 256 ~/project-a/model.gguf ~/project-b/model.gguf    # the same long number twice: the same file
```

Copies made in the Finder can share their space on the disk. Then deleting one frees less, or nothing.

**Agents.** `janitor agents` shows every coding agent and all it stores, chats too. That is much more than can go.
`janitor clean agents` clears old versions, caches and logs and, by name, the work files of old Claude sessions.

## Cleaning

`janitor clean` shows each area with its largest folders and asks: yes, no, all safe ones from here, or quit. Then it
sums up what goes, how much, how old it is, and how it comes back. Only a last yes deletes. Ctrl-C stops the whole run.

`--dry-run` shows the same and stops there. `--yes` skips the questions, for scripts; a group then means its safe areas
only. `janitor clean trash` empties the Trash; what you put there yourself is not checked again.

`janitor log` lists the last runs, `janitor log 1` the last one in full: found, removed and skipped, and why. The log
stays on this Mac, readable only for you, in `~/.local/state/janitor/audit.tsv`.

## Leave something alone

```sh
janitor exclude ~/Documents/work   # a folder: not looked at, not cleared
janitor exclude cursor             # an area or a group: not offered
janitor exclude                    # the list
janitor include ~/Documents/work   # off the list again
```

Git worktrees of an excluded repository stay as well, wherever they are, and so do the logs and old work files that
Claude Code keeps for it. Their names do not tell `foo bar`, `foo/bar` and `foo-bar` apart, so when you exclude `foo`,
those of a neighbour `foo-bar` stay too.

## Schedules

```sh
janitor "run daily at 9 PM"
janitor "clean agents every friday at 18:00"
janitor "scan weekdays at 8:30 am"
janitor schedule                   # show it
janitor schedule off               # stop it
```

The words can come in any order: how often, when, and which safe areas. It repeats what it understood. A word it does
not know, two times or a contradiction make it refuse, not guess. `janitor help schedule` lists what it takes.

At that time a window opens. Nothing is deleted without your click. macOS hides Documents and Downloads from background
programs, so the window offers to go on in the Terminal, which can see them. If the Mac sleeps, it looks when it wakes.

## Settings

Variables of your shell, for example `JANITOR_DAYS=14 janitor scan`. A schedule keeps those it was made with.

| Variable | Default | |
|---|---|---|
| `JANITOR_ROOTS` | see below | where your projects are, split by `:`; then it looks nowhere else |
| `JANITOR_DAYS` | 3 | days for which build folders, checkouts, logs and updates must be unchanged |
| `JANITOR_IDLE_DAYS` | 30 | the same for idle projects, older IDE versions and `app-caches`; at least 7 |
| `JANITOR_BIG_MB` | 200 | from which size on a file counts as large |
| `NO_COLOR` | | no colours and no animation |

**Where it finds projects:** git repositories that lie right in your home folder or in Documents, and everything in
folders there with names such as `code`, `projects`, `src` or `GitHub`. For any other place, name it:
`JANITOR_ROOTS="$HOME/Desktop/My Repos" janitor scan`. To keep it that way, put
`export JANITOR_ROOTS="$HOME/Desktop/My Repos"` into `~/.zshrc`.

**When macOS blocks Documents, Downloads or Desktop,** janitor says so and goes on with the rest. The first time, macOS
asks whether your terminal app may read them. To change the answer: System Settings, Privacy & Security, Files &
Folders, then the app you type in. Full Disk Access is not needed for this. A schedule runs outside the terminal and
may not read them at all; it then offers to go on in the Terminal.

## Security

A project from the internet can try to trick a tool that deletes files. Janitor starts no program that a project names
in its git settings, never works from inside a project, does not use the network itself, uses the tools of macOS instead
of others with the same name, skips folders with control characters in their name, and refuses to run with `sudo`. A
project with git settings that it does not know to be harmless keeps its checkouts. `./test.sh` holds the attacks it was
tested with, on made-up projects in a throwaway home folder.

## Limits

- Used on macOS 27 with Apple silicon and tested automatically on macOS 15 and 26. Intel Macs and older versions may
  work, but nobody has tried. It does not run on Linux or Windows.
- Some areas, such as Xcode, Windsurf and Kiro, were tested with made-up folders only. A schedule whose time passes while
  the Mac sleeps was not tested.
- To see the Trash, the terminal needs Full Disk Access. Without it, janitor says so and leaves the Trash alone.
- There is no undo. Keep a backup, as always.

## Without Homebrew

It needs macOS and git, which comes with Apple's Command Line Tools (`xcode-select --install`).

```sh
git clone --branch main https://github.com/vermaakarsh/janitor.git
mkdir -p ~/.local/bin && cp janitor/janitor ~/.local/bin/     # a folder in your PATH
```

`janitor help completions` shows how to set up tab completion; Homebrew does that by itself. To remove all traces, also
after `brew uninstall`: `rm -r ~/.local/state/janitor ~/.config/janitor` (the log, and your list of exclusions).

## Thanks

Ideas on what is worth clearing came from [Mole](https://github.com/tw93/Mole),
[lysosome](https://github.com/lysosome-dev/cli), [mac-cleanup-go](https://github.com/2ykwang/mac-cleanup-go) and
[agent-cleanup](https://github.com/luchasarie/agent-cleanup). No code was copied from them.
