# What is new

## 0.9.1

**Please update if you ever clear `agent-temp`.** Version 0.9.0 and older could delete git work that was saved nowhere
else. Claude keeps a work folder for each session, and a session can put a checkout or a clone in there. If you chose
`agent-temp`, janitor deleted the folders of old sessions without asking git, and uncommitted changes and commits that
were never pushed went with them. A plain `janitor clean` never did that, because `agent-temp` goes only by name or
after its own yes.

- **Session folders with git work stay.** One that holds a repository of its own always stays. One with an extra
  checkout goes only if the checkout would go by the rules of `worktrees`. In doubt it stays. This is checked in the
  scan and again right before a folder goes. `janitor list agent-temp` and a clean show which stay, and why.
- **`idle-packages` also clears folders named `venv`,** if they are virtual environments, by the same rules as `.venv`.
  Packages inside a virtual environment are no longer offered on their own.
- **`agent-caches` also clears old usage reports** of Claude Code, in `~/.claude/telemetry`.
- **Shows the copies of your chats** that the Episodic Memory plugin makes, if there are any. They grow, and some may be
  the only copy, so janitor never deletes them. To stop them growing, turn the plugin off.

## 0.9.0

Thanks to the first testers: most of this comes from them.

- **Finds more projects.** Git repositories that lie right in your home folder or in Documents are now found by
  themselves. So a clean can offer more than before: caches, build folders and test reports of these projects and, only
  by name, their `node_modules` and `.venv`. All safety checks are the same. To keep one out: `janitor exclude FOLDER`.
- **Says when it finds none,** and how to name the folder, instead of "nothing to clear".
- **Says when macOS blocks a folder** such as Documents, and where to allow it. A schedule never waits for an answer.
- **Clears Python caches about five times faster,** several at once, and shows how far it is. Caches inside virtual
  environments stay: they belong to the packages there.
- **Homebrew's own number.** The size shown for Homebrew is now what Homebrew says it would free. Before, it could be too
  high or too low.
- **Scans wait less** for the storage bar.
- More than fifty new checks in the tests, above all for the last look before something is deleted.

## 0.8.0

- The headline counts everything: what goes for sure, and how much more uv, Homebrew or Docker may clear.
- Security, VPN, password and backup tools are left alone.
- Large files that are likely there twice are shown, never deleted.
- A dry run shows every area once. Logs and work files of excluded projects stay.

## 0.7.0

- First public version.
