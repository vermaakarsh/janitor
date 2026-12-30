# Releasing janitor

Code and Homebrew recipe are in this one repository. Homebrew reads `Formula/janitor.rb` from the default branch,
`main`. The recipe names a released archive and its checksum, so users get a new version only when the recipe changes.
An archive cannot hold its own checksum, so the recipe always comes after the release.

Until version 0.9.0 the default branch was `dev`, and Homebrew stays on the branch it began with. So `dev` must get the
same recipe after every release: whoever installed janitor back then gets updates from there.

Once, before the first release: `git config user.email` must end in `@users.noreply.github.com`, because the
address in a commit becomes public with it.

For every release, here for version 0.9.0:

1. On `dev`, set `VERSION` in `janitor` and say in `CHANGELOG.md` what is new. Run `./test.sh`, commit and push.
   Leave the recipe alone.
2. Open a pull request from `dev` to `main`. When the tests pass, merge it with a merge commit, not a squash: then
   both branches keep the same history. Merge it like this, because the button on the website can put your private
   e-mail address into the commit:
   `gh pr merge NUMBER --merge --author-email "$(git config user.email)"`.
   Bring `dev` up to date: `git switch dev`, `git pull origin main`, `git push`.
3. Tag `main`: `git switch main`, `git pull`, `git tag -s v0.9.0 -m "janitor 0.9.0"`, `git push origin v0.9.0`.
4. Make the release on GitHub: `gh release create v0.9.0 --verify-tag --title "janitor 0.9.0" --notes "..."`, with
   the text from `CHANGELOG.md`. It cannot be changed afterwards.
5. Get the checksum of the archive:
   `curl -fsSL https://github.com/vermaakarsh/janitor/archive/refs/tags/v0.9.0.tar.gz | shasum -a 256`
6. On `dev`, put the new `url` and `sha256` into `Formula/janitor.rb`, commit and push. Open a pull request from `dev`
   to `main` and merge it as in step 2, then bring `dev` up to date again. New installs get the version once the recipe
   is on `main`, older ones as soon as it is on `dev`.
7. Check it as a user would: `brew update`, `brew audit --strict --online vermaakarsh/janitor/janitor`,
   `brew upgrade janitor` and `brew test vermaakarsh/janitor/janitor`.
