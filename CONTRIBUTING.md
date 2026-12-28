# Contributing

**Something is wrong, or missing?** Open an [issue](https://github.com/vermaakarsh/janitor/issues). For a security
problem use [Report a vulnerability](https://github.com/vermaakarsh/janitor/security/advisories/new) instead.

**A change:**

1. Branch from `dev`: `git switch dev && git switch -c my-change`.
2. Change it, and add a check to `test.sh` that fails without your change.
3. Run `./test.sh`. It works in a throwaway home folder and does not touch your files.
4. Open a pull request against `dev`. It is squashed into one commit.

`main` holds only releases. It gets them from `dev`; pull requests against `main` from elsewhere are moved to `dev`.

What matters most here:

- Nothing goes that is not certain to come back, unless the user named it. In doubt, it stays.
- A new area needs its row in `AREAS`, its places in `fits`, and tests for what goes and for what must stay.
- It runs with the Bash 3.2 and the tools that come with macOS. No other dependencies.
