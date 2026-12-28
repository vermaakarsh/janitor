<img src="assets/icon.svg" width="112" alt="">

# 🧹 Janitor

**LLMs build the show. Janitor sweeps the stage.**

Your coding agents shipped a feature. They also left 46 checkouts, three copies of every package and a cache
nobody remembers. Janitor turns up after the show, asks before it throws anything out, and keeps the stage ready
for the next act.

In plain words: a command for macOS that finds and clears the disk space that coding agents and developer tools
leave behind, such as package caches, build folders, old versions of agents, caches of editors and browsers,
extra git checkouts and leftover app updates. It is one Bash script, and it shows you everything before it
deletes anything.

It never deletes Docker volumes, AI models, screenshots, your files, or the chats, memories, settings and
logins of agents. More under [What "safe" means](#what-safe-means).

## Install

```sh
brew tap vermaakarsh/janitor https://github.com/vermaakarsh/janitor
brew install vermaakarsh/janitor/janitor
```

Homebrew asks once whether you trust this recipe: answer `y`. Let the installation finish before you type the first
janitor command, or that question swallows it. Later, for a new version: `brew update && brew upgrade janitor`.

Or without Homebrew, for a folder that is in your `PATH`:

```sh
git clone --branch main https://github.com/vermaakarsh/janitor.git
mkdir -p ~/.local/bin && cp janitor/janitor ~/.local/bin/
```

It needs macOS and git, which comes with Apple's Command Line Tools (`xcode-select --install`). Do not run it
with `sudo`; it refuses.

## The first time

```sh
janitor scan                       # 1. look; deletes nothing
janitor clean --dry-run python     # 2. what one small area would clear; deletes nothing
janitor clean python               # 3. clear it, after a question and a last yes
janitor log 1                      # 4. what went
```

`python` stands for caches such as `__pycache__`, which come back by themselves. Take any area that your scan
shows with a green `•`. To keep a folder out of it altogether: `janitor exclude ~/Documents/work`.

## Commands

```sh
janitor scan                  # show what can go, in all areas; deletes nothing
janitor list cursor           # every folder of an area or a group; a number works too: janitor list 4
janitor clean                 # go through the safe areas; asks before each one
janitor clean git cursor      # only these groups or areas; a number works too: janitor clean 4
janitor clean --dry-run       # what would go, with the largest folders; deletes nothing
janitor storage               # what fills the disk, with the totals that macOS shows
janitor agents                # the coding agents on this Mac and all they store, chats too
janitor "run daily at 9 PM"   # look every evening and ask in a window
janitor log                   # what was scanned and deleted
janitor help areas            # what each area is
```

## What "safe" means

In a scan the bullet says what may go:

| Bullet | Colour | |
|---|---|---|
| `•` | green | safe: a plain `janitor clean` offers it |
| `◦` | yellow | unclear: goes only when you name it, or after you quit its app |
| `◆` | blue | stays: only shown, or on your list of exclusions |

The shapes also tell them apart without colours, as in a file or with `NO_COLOR` set.

**Safe** (`•`): a tool makes it or downloads it again by itself, and nothing you wrote is in it. There
are two exceptions: old logs of editors, IDEs and agents do not come back, and `installer-files` go to the
Trash.

**Only by name** (`◦`): it takes a command to get it back, or it is gone for good. The summary says
which, before anything goes.

These rules hold for every area, and each is checked twice: during the scan and again right before a
folder goes.

- **A fence.** For each area the script lists the only places and names it may ever delete. Any other
  path is refused, whatever the scan found.
- **Not in use.** Nothing goes that a running program works in, has a file open in, was started from,
  or names in its command line. Editors, browsers and apps must be closed before their caches go.
- **Not fresh.** Build folders, checkouts, logs and updates must be unchanged for 3 days, idle projects
  for 30.
- **Not yours.** In projects only folders go that git ignores and that hold no saved file. Links are
  never followed, nor are other disks that are mounted inside. A build folder with a database, keys,
  notebooks, tables, office files or trained models in it stays, and so does a Rust `target`
  with other things beside what Cargo puts there, and a `coverage` folder without the report of a
  coverage tool. Tests that are saved in git are never touched.
- **Stop means stop.** Ctrl-C ends the whole run at once, not only the current area.
- **If in doubt, it stays.** When git, the file system or a tool gives no clear answer, nothing goes.

An extra git checkout (`worktrees`) goes only if nothing in it is unique: no uncommitted changes, every
commit is pushed or on another branch, and of the files git ignores only those that tools make again,
such as `node_modules` or `dist`. A `.env` or a local database keeps it, also one inside `dist`. A
checkout without a branch goes only if a branch has all its commits. Its branch stays.
Packages (`node_modules`, `.venv`) go only if a lock file says what to install. What you installed or
changed in them by hand does not come back.
`janitor list worktrees` also shows the checkouts that stay, and why.

**Not your security tools.** Updates, caches, logs and installers of security, device management, VPN, password and
backup tools stay, because a company may manage them. A scan shows them as one line, `security-tools`;
`janitor list security-tools` shows the folders, `janitor help security-tools` the names. In doubt they stay, too: any
such folder with VPN, password or antivirus in its name. For another tool use `janitor exclude FOLDER`. What you put
into the Trash yourself is not looked through.

Never deleted: Docker volumes, chats, memories, settings and logins of agents, AI models, screenshots,
and your files. Large files are shown, so that you can decide.

## Before anything goes

`janitor clean` shows each area with its largest folders and asks: yes, no, all safe ones, or quit. All folders of
an area: `janitor list NAME`.
Then it shows one summary: what goes, how much, how old it is, and how it comes back. Only a last yes
deletes. `--yes` skips the questions, for scripts; a group then means its safe areas only.

## What it knows

| Group | Safe | Only by name |
|---|---|---|
| `packages` | `uv`, `pip`, `npm`, `npx`, `cargo`, `go`, `homebrew` | |
| `containers` | `docker-cache` | `docker-images` |
| `projects` | `rust`, `python`, `reports` | `idle-packages` |
| `git` | | `worktrees`, `worktree-packages` |
| `ides` | `jetbrains`, `android-studio`, `vscode`, `vscode-insiders`, `cursor`, `windsurf`, `antigravity`, `kiro`, `trae`, `xcode` | `gone-editors`, `gone-projects`, `old-ide-settings`, `cursor-history` |
| `agents` | `agent-versions`, `agent-caches`, `claude-app`, `codex-app` | `agent-temp` |
| `browsers` | `chrome`, `brave`, `edge`, `comet`, `firefox` | |
| `apps` | | `app-caches` |
| `installers` | `installer-files`, `updaters` | |
| `trash` | | `trash` |

`janitor help NAME` explains one of them.

Sizes count 1 GB as 1000 MB, like macOS does. A size with `<` is an upper limit: the tool itself decides
how much of it goes.

A scan ends with two summaries: the storage bar for the whole disk, and *Can be cleaned*, which shows
from which group the space comes. Its columns are safe, unclear, and at most: safe too, but uv, Homebrew or Docker
decide how much of it goes. Together they are the size in the title of the group. Groups that hold nothing are left out. `janitor help scan` explains the marks,
`janitor list NAME` shows the folders behind a line, and `janitor list large` all large files.

`janitor storage` and the bar in a scan use the totals of System Settings. macOS counts *purgeable* space
as available: it clears that itself when it needs room. What is free right now is shown beside it. The
first scan, and the first after a clean-up, measures the whole disk and takes up to a minute; later ones
take about 10 seconds.

## Agents

`janitor agents` only shows: every coding agent it finds, if it is installed, and the size of all it stores,
chats and settings too. That is much more than can go. What can go is the group *Agents* in a scan, which
`janitor clean agents` clears: old versions, caches and logs, and by name also the work files of old Claude
sessions. Chats, memories, settings and logins are never touched.

## Settings

Variables of your shell, for example `JANITOR_DAYS=14 janitor scan`. A schedule keeps those it was made with.

| Variable | Default | |
|---|---|---|
| `JANITOR_DAYS` | 3 | days for which build folders, checkouts, logs and updates must be unchanged |
| `JANITOR_IDLE_DAYS` | 30 | the same for idle projects, older IDE versions and `app-caches`; at least 7 |
| `JANITOR_BIG_MB` | 200 | from which size on a file counts as large |
| `JANITOR_ROOTS` | the usual folders | where your projects are, split by `:` |
| `NO_COLOR` | | no colours and no animation |

Homebrew sets up tab completion. Without it, `janitor help completions` shows how.

## Leave something alone

```sh
janitor exclude ~/Documents/work   # a folder: not looked at, not cleared
janitor exclude cursor             # an area or a group: not offered
janitor exclude                    # the list
janitor include ~/Documents/work   # off the list again
```

Git worktrees of an excluded repository are left alone too, wherever they are, and so are the logs
and old work files that Claude Code keeps for a project in an excluded folder. Their names do not tell `foo bar`, `foo/bar` and `foo-bar`
apart, so when you exclude `foo`, the logs of a neighbour `foo-bar` stay as well.

## Likely duplicates

A scan also shows large files that have the same name and exactly the same size in different places, such as an AI
model in two projects. `janitor list duplicates` shows all of them. janitor never deletes them: you decide which copy
you need. It says *likely* because it does not compare the contents. To do that yourself:

```sh
shasum -a 256 ~/project-a/model.gguf ~/project-b/model.gguf     # the same long number twice: the same file
```

Copies made in the Finder can share their space on the disk. Then deleting one frees less than its size, or nothing.

## The log

`janitor log` lists the last runs. `janitor log 1` shows the last one in full: what it found, what it
removed with size and path, and what it skipped and why. The log stays on this Mac, readable only for
you, in `~/.local/state/janitor/audit.tsv`.

## Schedules

Say it in plain words: `janitor "run daily at 9 PM"`, `janitor "clean agents every friday at 18:00"`,
`janitor "scan weekdays at 8:30 am"`, `janitor "run monthly on the 1st at noon"`. The words
can come in any order: how often, at what time, and which safe areas or groups. It repeats what it understood.
A word it does not know, two times or a contradiction make it refuse, not guess; `janitor help schedule` lists
what it takes. If the Mac sleeps at that time, it looks when the Mac wakes. `janitor schedule` shows it, `janitor schedule off` stops it.

At that time janitor looks and opens a window. Nothing is deleted without your click. macOS hides
Documents and Downloads from background programs, so the window offers to go on in the Terminal,
which can see them.

## Security

A project from the internet can try to trick a tool that deletes files. janitor starts no program that a
project names in its git settings, never works from inside a project, does not use the network itself, uses the tools that come with macOS
instead of others with the same name, skips folders with control characters in their name, and does not
run with `sudo`. A project with git settings that janitor does not know to be harmless keeps its
checkouts. `./test.sh` contains the attacks it was tested with, on made-up projects in a throwaway
home folder.

## Uninstall

```sh
janitor schedule off
brew uninstall janitor             # or: rm ~/.local/bin/janitor
brew untap vermaakarsh/janitor
rm -r ~/.local/state/janitor       # the log
rm -r ~/.config/janitor            # the list of what you excluded, if you made one
```

## Limits

- Used and tested on macOS 27.2 on a Mac with Apple silicon. Older versions and Intel Macs may work, but nobody
  has tried them yet. It does not run on Linux or Windows.
- Not tested for real: a schedule whose time passes while the Mac sleeps. macOS should then start it on waking.
- It knows the tools listed above, in their usual places. Some areas, such as Xcode, Windsurf or Kiro, were tested
  with made-up folders only.
- The terminal needs Full Disk Access to see the Trash. Without it, janitor says so and leaves the Trash alone.
- There is no undo. Installers go to the Trash; all else is deleted at once. Keep a backup, as always.

## Report a problem

Open an [issue](https://github.com/vermaakarsh/janitor/issues) with what you typed, what happened, what you
expected, and the output of `janitor --version` and `sw_vers`. A scan and the log show names of your folders and
projects: remove what others should not see. If janitor deleted something that it should have kept, please say so
in the title.

If a project could make janitor delete the wrong thing or start a program, do not open an issue. Use
[Report a vulnerability](https://github.com/vermaakarsh/janitor/security/advisories/new) instead.

`./test.sh` runs all tests in a throwaway home folder and takes about a minute and a half.

Changes are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE)

## Thanks

Ideas on what is worth clearing came from [Mole](https://github.com/tw93/Mole),
[lysosome](https://github.com/lysosome-dev/cli), [mac-cleanup-go](https://github.com/2ykwang/mac-cleanup-go)
and [agent-cleanup](https://github.com/luchasarie/agent-cleanup). No code was copied from them.
