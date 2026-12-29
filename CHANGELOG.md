# What is new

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
