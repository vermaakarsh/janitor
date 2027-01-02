#!/bin/bash
# Runs janitor against made-up projects in a throwaway home folder. Your files are not touched.
set -u
# GitHub starts this with SIGPIPE ignored. Then every tool complains whose reader has seen enough. In a terminal, and
# when macOS starts a schedule, it ends in silence, so test it that way.
if [ "${JANITOR_TEST:-}" != again ]; then JANITOR_TEST=again exec /usr/bin/perl -e '$SIG{PIPE} = "DEFAULT"; exec @ARGV' /bin/bash "$0" "$@"; fi
unset JANITOR_TEST
J="$(cd "$(dirname "$0")" && pwd)/janitor"
T=$(cd "$(mktemp -d)" && pwd -P) || exit 1
# Two of these started a sleep of their own, which would keep the output of this test open.
trap 'sleeps=$(pgrep -P "${npx:-1},${named:-1}" -x sleep); kill "${npx:-}" "${named:-}" $sleeps "${busy:-}" "${editor:-}" "${agent:-}" "${cafe:-}" 2>/dev/null; rm -rf "$T"' EXIT
export HOME="$T/home"
# As in a normal terminal: some tools refuse bytes that are not UTF-8.
export LC_ALL=en_US.UTF-8
unset JANITOR_DAYS JANITOR_ROOTS JANITOR_IDLE_DAYS JANITOR_BIG_MB CARGO_HOME GOCACHE GOMODCACHE GOPATH
export JANITOR_AGENT_TMP="$T/claude-1"
# Stand-ins for everything that would reach past the throwaway folder. They write down how they were called.
mkdir "$T/bin"
for tool in uv docker npm go brew python3 launchctl osascript open; do
  printf '#!/bin/bash\necho "%s $*" >>"%s/calls"; echo "cwd $PWD" >>"%s/calls"\n' "$tool" "$T" "$T" >"$T/bin/$tool"
  chmod +x "$T/bin/$tool"
done
echo 'case "$*" in "cache size"*) echo 5368709120 ;; esac' >>"$T/bin/uv"
echo 'case "$*" in "env "*) echo "$HOME/Library/Caches/go-build" ;; esac' >>"$T/bin/go"
echo 'case "$*" in "system df"*) printf "Images|2.5GB (7%%)\nBuild Cache|1.5GB\n" ;; esac' >>"$T/bin/docker"
# Only what really clears counts as a call, not the question how much it would be.
printf '#!/bin/bash\ncase "$*" in *" -n") [ ! -e "%s/brew-fails" ] || exit 1; echo "==> This operation would free approximately 1.8GB of disk space."; exit ;; esac\necho "brew $*" >>"%s/calls"; echo "cwd $PWD" >>"%s/calls"\n' "$T" "$T" "$T" >"$T/bin/brew"
# The person at the window clicks what the file "click" says, if there is such a button.
echo 'for button in "$@"; do [ "$button" != "$(cat "'"$T"'/click" 2>/dev/null)" ] || echo "$button"; done' >>"$T/bin/osascript"
# Tools of the same name that must not be used: only the ones of macOS may decide what is deleted.
for tool in find du stat rm sed awk; do printf '#!/bin/bash\ntouch "%s/wrong-tool-%s"\n' "$T" "$tool" >"$T/bin/$tool"; chmod +x "$T/bin/$tool"; done
# The test itself uses the real ones.
real="$PATH"; export PATH="$T/bin:$PATH"
for tool in find du stat rm sed awk; do eval "$tool() { PATH=\"$real\" command $tool \"\$@\"; }"; done
G="$HOME/Documents/GitHub"
L="$HOME/Library"
D="$HOME/Downloads"
mkdir -p "$G" "$L/Caches/x-updater" "$D"
git config --global user.email test@example.com
git config --global user.name test
git config --global init.defaultBranch main

git init -q --bare "$T/origin.git"
git clone -q "$T/origin.git" "$G/my app" 2>/dev/null
cd "$G/my app" || exit 1
printf 'target\ncoverage\ntest-results\n.env\nnode_modules\n.venv\n.tox\n__pycache__\n' >.gitignore
mkdir -p tracked/target target/debug test-results node_modules .venv .tox pkg/__pycache__ bare/node_modules
touch package-lock.json uv.lock requirements.txt
# Coverage reports; and folders of that name that are something else: saved in git, no report, or with data in it.
mkdir -p coverage/lcov-report tracked/coverage mine/coverage/.tox rows/coverage
touch coverage/lcov.info tracked/coverage/lcov.info mine/coverage/plan.txt rows/coverage/lcov.info rows/coverage/my.csv
touch Cargo.toml tracked/Cargo.toml tracked/target/keep target/debug/a.d test-results/shot.png
git add . && git add -f tracked && git commit -qm first && git push -q origin main
for w in ok dirty ahead env fresh busy locked data copied original rebase modules unwatched skipped built deep detached wandered editable; do git worktree add -q "$G/wt-$w" -b "$w"; done
echo x >"$G/wt-dirty/new"
git -C "$G/wt-ahead" commit -q --allow-empty -m second
echo secret >"$G/wt-env/.env"
# Files that git ignores: some are made again by tools, one is not.
mkdir -p "$G/wt-ok/node_modules/x" "$G/wt-ok/pkg/__pycache__"
echo '*.sqlite' >>"$(git rev-parse --git-path info/exclude)"; echo rows >"$G/wt-data/my.sqlite"
# Not pushed, but another branch has the same commit. Its only other copy is in wt-original.
git -C "$G/wt-original" commit -q --allow-empty -m twice && git -C "$G/wt-copied" reset -q --hard original
git -C "$G/wt-original" commit -q --allow-empty -m "only here"
touch .git/worktrees/wt-rebase/MERGE_HEAD "$G/wt-modules/.gitmodules"
git -C "$G/wt-modules" add .gitmodules && git -C "$G/wt-modules" commit -qm modules && git push -q origin modules
echo changed >>"$G/wt-unwatched/Cargo.toml" && git -C "$G/wt-unwatched" update-index --assume-unchanged Cargo.toml
git worktree lock "$G/wt-locked"
# A second project with work from today, and one without a list of its packages.
git clone -q "$T/origin.git" "$G/today" 2>/dev/null
git clone -q "$T/origin.git" "$G/nolist" 2>/dev/null
git -C "$G/nolist" rm -q package-lock.json && git -C "$G/nolist" commit -qm "no list"
mkdir "$G/today/node_modules" "$G/nolist/node_modules"

# Excluded: a project with odd letters in its name, and a worktree of it that lies elsewhere.
X="$G/Not [mine] é"
git clone -q "$T/origin.git" "$X" 2>/dev/null
mkdir -p "$X/target/debug" "$X/.tox" "$X/node_modules" && touch "$X/target/debug/a.d"
git -C "$X" worktree add -q "$G/wt-excluded" -b excluded
mkdir "$G/wt-excluded/.tox"
mkdir -p "$G/today/.tox/keep-this"

# A project from the internet that wants more than it should get. Its git settings start programs ...
E="$G/evil"
git clone -q "$T/origin.git" "$E" 2>/dev/null
printf '#!/bin/sh\ntouch "%s/started"\ncat\n' "$T" >"$T/program"; chmod +x "$T/program"
git -C "$E" worktree add -q "$G/evil-wt" -b evil
git -C "$E" config core.fsmonitor "$T/program"; git -C "$E" config core.hooksPath "$T"
git -C "$E" config filter.x.clean "$T/program"; git -C "$E" config remote.origin.url "ext::$T/program"; git -C "$E" config protocol.ext.allow always
echo '* filter=x' >"$(git -C "$E" rev-parse --git-path info/attributes | sed "s|^\.git|$E/.git|")"
# A filter that calls itself git-lfs; a repository inside, with a filter of its own; a .gitignore that never ends.
git clone -q "$T/origin.git" "$G/lfs" 2>/dev/null && git -C "$G/lfs" worktree add -q "$G/lfs-wt" -b lfs
git -C "$G/lfs" config filter.git-lfs.clean "$T/program git-lfs"
echo '* filter=git-lfs' >"$G/lfs/.git/info/attributes"; echo changed >>"$G/lfs-wt/Cargo.toml"
# A filter with a byte in its name that is no letter anywhere; a log that never ends; a log too long for one command line.
git clone -q "$T/origin.git" "$G/byte" 2>/dev/null && git -C "$G/byte" worktree add -q "$G/byte-wt" -b byte
printf '[filter "x\xff"]\n\tclean = "%s"\n' "$T/program" >>"$G/byte/.git/config"
printf '* filter=x\xff\n' >"$G/byte/.git/info/attributes"; echo changed >>"$G/byte-wt/Cargo.toml"
git clone -q "$T/origin.git" "$G/lines" 2>/dev/null && git -C "$G/lines" worktree add -q "$G/lines-wt" -b lines
git -C "$G/lines" config filter.z.clean "$T/program #.required
git-lfs clean -- %f"; echo '* filter=z' >"$G/lines/.git/info/attributes"; echo changed >>"$G/lines-wt/Cargo.toml"
git clone -q "$T/origin.git" "$G/log" 2>/dev/null && git -C "$G/log" worktree add -q "$G/log-wt" -b log && git -C "$G/log" worktree add -q "$G/long-wt" -b long
rm "$G/log/.git/worktrees/log-wt/logs/HEAD" && mkfifo "$G/log/.git/worktrees/log-wt/logs/HEAD"
git -C "$G/long-wt" checkout -q --detach && git -C "$G/long-wt" commit -q --allow-empty -m "left behind" && git -C "$G/long-wt" checkout -q long
line=$(head -1 "$G/log/.git/logs/refs/heads/main"); for i in $(seq 30000); do echo "$line"; done >>"$G/log/.git/logs/refs/heads/main"
git clone -q "$T/origin.git" "$G/inner" 2>/dev/null && git -C "$G/inner" worktree add -q "$G/inner-wt" -b inner
git clone -q "$T/origin.git" "$G/inner-wt/sub" 2>/dev/null; git -C "$G/inner-wt" add sub 2>/dev/null; git -C "$G/inner-wt" commit -qm sub; git -C "$G/inner-wt" push -q origin inner
git -C "$G/inner-wt/sub" config filter.y.clean "$T/program"; echo '* filter=y' >"$G/inner-wt/sub/.git/info/attributes"; echo changed >>"$G/inner-wt/sub/Cargo.toml"
git init -q "$G/endless" && mkdir "$G/endless/target" && touch "$G/endless/Cargo.toml" && mkfifo "$G/endless/.gitignore"
# Code of a project that lies where janitor is started.
mkdir -p "$G/pip" && echo "open('$T/started', 'w')" >"$G/pip/__main__.py"
# ... and its folder names try to pass for other paths.
tab=$(printf '\t') nl=$'\n' esc=$(printf '\033')
echo secret >"$E/.env"; mkdir -p "$E/.env${tab}x/target" "$E/a$nl$HOME/Documents/keep/target" "$HOME/Documents/keep/target/debug"
touch "$E/.env${tab}x/Cargo.toml" "$E/a$nl$HOME/Documents/keep/Cargo.toml" "$HOME/Documents/keep/Cargo.toml" "$HOME/Documents/keep/target/debug/a.d"
mkdir -p "$L/Caches/${esc}[2Jx-updater" "$T/outside/registry/src"
# Links that lead elsewhere.
mkdir -p "$HOME/.npm/_npx" "$L/Developer/Xcode/DerivedData" && ln -s "$HOME/Documents" "$HOME/.npm/_npx/link" && ln -s "$HOME/Documents" "$L/Developer/Xcode/DerivedData/link"

echo "my only copy" >>"$G/wt-skipped/Cargo.toml" && git -C "$G/wt-skipped" update-index --skip-worktree Cargo.toml

# Ignored build folders with something that no build makes; a change deep down; commits that no branch holds.
mkdir -p "$G/wt-built/target/debug" "$G/wt-deep/a/b/c/d/e/f" && echo rows >"$G/wt-built/target/debug/app.sqlite"
git -C "$G/wt-detached" checkout -q --detach && git -C "$G/wt-detached" commit -q --allow-empty -m "nobody has me"
git -C "$G/wt-detached" push -q origin HEAD:refs/heads/tmp && git -C "$G/wt-detached" push -q origin :refs/heads/tmp && git update-ref refs/remotes/origin/tmp "$(git -C "$G/wt-detached" rev-parse HEAD)"
git -C "$G/wt-wandered" checkout -q --detach && git -C "$G/wt-wandered" commit -q --allow-empty -m "left behind" && git -C "$G/wt-wandered" checkout -q wandered
git -C "$G/wt-deep" config user.name x; # The only key of a Solana program; an Xcode build from today, deep down; a program that names a path with spaces.
git clone -q "$T/origin.git" "$G/solana" 2>/dev/null; mkdir -p "$G/solana/target/deploy" "$G/solana/target/debug" && echo '[1,2]' >"$G/solana/target/deploy/vault-keypair.json"
git clone -q "$T/origin.git" "$G/named app" 2>/dev/null; mkdir "$G/named app/.tox"
mkdir -p "$L/Developer/Xcode/DerivedData/Today/Build/Products/Debug/x" && touch "$L/Developer/Xcode/DerivedData/Today/Build/Products/Debug/x/new"
mkdir "$G/wt-deep/node_modules"; touch "$G/wt-deep/package-lock.json"
mkdir -p "$G/wt-editable/.venv/src" && git init -q "$G/wt-editable/.venv/src/mylib"
git clone -q "$T/origin.git" "$G/results" 2>/dev/null; mkdir -p "$G/results/target/release/deps" && touch "$G/results/target/release/program" "$G/results/target/release/results.json" && chmod +x "$G/results/target/release/program"
git clone -q "$T/origin.git" "$G/notes" 2>/dev/null; mkdir -p "$G/notes/target/debug/examples" "$G/notes/.tox/py/src/lib" && touch "$G/notes/target/debug/examples/results.json"; git init -q "$G/notes/.tox/py/src/lib"
# Every setting that git knows starts a program, in a project of its own.
git clone -q "$T/origin.git" "$G/every" 2>/dev/null && git -C "$G/every" worktree add -q "$G/every-wt" -b every
for key in $(git help --config-for-completion 2>/dev/null || git help -c); do
  case "$key" in core.bare | core.worktree | core.repositoryformatversion | extensions.* | include* | gc.* | maintenance.*) continue ;; esac
  key=$(echo "$key" | sed 's/<[^>]*>/x/g; s/\*/x/g'); case "$key" in *. | *[!A-Za-z0-9.-]*) continue ;; *.*) git config --file "$G/every/.git/config" "$key" "$T/program" 2>/dev/null ;; esac
done
for name in worktree status config ls-files rev-parse rev-list check-ignore symbolic-ref; do git config --file "$G/every/.git/config" "pager.$name" "$T/program"; done
[ "$(grep -c program "$G/every/.git/config")" -gt 200 ] || { echo "FAIL, too few settings to test"; bad=1; }
echo '* filter=x diff=x merge=x' >"$G/every/.git/info/attributes"; echo changed >>"$G/every-wt/Cargo.toml"
# The same with only the pager, and nothing else that keeps the checkout.
git clone -q "$T/origin.git" "$G/pager" 2>/dev/null && git -C "$G/pager" worktree add -q "$G/pager-wt" -b pager && git -C "$G/pager" config pager.worktree "$T/program"
git clone -q "$T/origin.git" "$G/café" 2>/dev/null; mkdir "$G/café/.tox"
# An idle project that was edited today, seven folders down; and one without a lock file for Python.
git clone -q "$T/origin.git" "$G/deep" 2>/dev/null; mkdir -p "$G/deep/node_modules" "$G/deep/p/a/c/k/a/g"; touch "$G/deep/p/a/c/k/a/g/e.ts"; git -C "$G/deep" add p; git -C "$G/deep" commit -qm deep
git clone -q "$T/origin.git" "$G/loose" 2>/dev/null; mkdir "$G/loose/.venv"; git -C "$G/loose" rm -q uv.lock; git -C "$G/loose" commit -qm "no lock"
# A program elsewhere has a file of this project open.
git clone -q "$T/origin.git" "$G/opened" 2>/dev/null; mkdir "$G/opened/.tox"

# Installers: the apps are made below, so they are newer than all of these but one.
touch "$D/Foo-1.2.3-mac-arm64.dmg" "$D/My_Tool-macos-universal.pkg" "$D/Foo-9.0.dmg" "$D/Absent-1.0.dmg" "$D/holiday.zip" "$D/照片.dmg"
(cd "$T" && mkdir -p "Zip Ed.app/Contents" && touch "Zip Ed.app/Contents/x" notes && zip -qr "$D/z1.zip" "Zip Ed.app" && zip -qr "$D/z2.zip" "Zip Ed.app" notes)
(cd "$T" && touch cafX && zip -q "$D/old-encoding.zip" cafX) && perl -pi -e 's/cafX/caf\xe9/g' "$D/old-encoding.zip"
# unzip takes "[1]" for a pattern that also fits "Ed 1.zip".
(cd "$T" && cp "$D/z1.zip" "$D/Ed 1.zip" && zip -q "$D/Ed [1].zip" notes)
mkdir "$D/${esc}[2Jdir" && mkfile -n 3m "$D/${esc}[2Jdir/big.mov"
mkfile -n 3m "$D/movie.mov"
mkdir "$D/private" && mkfile -n 3m "$D/private/secret.mov" && touch "$D/private/My_Tool-1.0.dmg"

# IDEs: two versions of each, the older one with local history.
for v in PyCharm2024.1 PyCharm2024.3 PyCharm2025.10 PyCharm2025.9 Rider2023.1; do
  mkdir -p "$L/Caches/JetBrains/$v/index" "$L/Caches/JetBrains/$v/LocalHistory" "$L/Logs/JetBrains/$v" "$L/Application Support/JetBrains/$v/plugins"
done
mkdir -p "$L/Caches/Google/AndroidStudio2024.1/x" "$L/Caches/Google/AndroidStudio2025.1/x" "$L/Caches/Google/Chrome2024.1/x"
TB="$L/Application Support/JetBrains/Toolbox/apps/PyCharm-P/ch-0"
mkdir -p "$TB/243.9.1" "$TB/243.10.1" "$TB/243.8.1/bin"
for e in Windsurf "Code - Insiders"; do mkdir -p "$L/Application Support/$e/CachedData/1" "$L/Application Support/$e/User/globalStorage"; done
mkdir -p "$HOME/.windsurf/extensions/a" "$HOME/.vscode/extensions/a" "$HOME/Applications/Visual Studio Code.app"
W="$L/Application Support/Code/User/workspaceStorage"
ln -s /Volumes/not-here/projects "$HOME/Projects"; mkdir "$HOME/mnt"; mkdir -p "$W/linked" "$W/mounted"
printf '{"folder":"file://%s"}' "$HOME/Projects/app" >"$W/linked/workspace.json"
printf '{"folder":"file://%s"}' "$HOME/mnt/app" >"$W/mounted/workspace.json"
mkdir -p "$W/here" "$W/gone" "$W/disk" "$W/remote" "$W/excluded"
printf '{"folder":"file://%s"}' "$G/Not%20%5Bmine%5D%20%C3%A9/old" >"$W/excluded/workspace.json"
printf '{"folder":"file://%s"}' "$G/my%20app" >"$W/here/workspace.json"
printf '{"folder":"file://%s"}' "$G/my%20old%20app" >"$W/gone/workspace.json"
printf '{"folder":"file:///Volumes/usb/app"}' >"$W/disk/workspace.json"
printf '{"folder":"vscode-remote://ssh/home/me/app"}' >"$W/remote/workspace.json"
for dir in "$L/Caches/pip" "$HOME/.npm/_cacache" "$L/Caches/Homebrew" "$L/Caches/go-build" "$L/Caches/node-gyp"; do mkdir -p "$dir" && mkfile 2m "$dir/download"; done

mkdir -p "$L/Caches/Zotero/updates/0" "$L/Application Support/Caches/z-updater" "$L/Caches/OldApp" "$L/Caches/com.apple.x" "$L/Caches/UsedApp"
mkfile 11m "$L/Caches/OldApp/x" "$L/Caches/com.apple.x/x" "$L/Caches/UsedApp/x"
mkdir -p "$HOME/.cargo/git/db"
mkdir -p "$HOME/.cargo/registry/src/crate" "$HOME/.cargo/bin" "$HOME/.npm/_npx/idle" "$HOME/.npm/_npx/runs"
mkdir -p "$L/Caches/Microsoft Edge/Default" "$L/Caches/com.other.app"

# Agents: versions 1 and 2 are old, 3 is the one in use, 4 waits to be used.
V="$HOME/.local/share/cursor-agent/versions"
mkdir -p "$V/1.0" "$V/2.0" "$V/3.0" "$V/4.0" "$HOME/.local/bin" "$HOME/.copilot/pkg/universal/1.0" "$HOME/.copilot/pkg/universal/2.0"
touch "$V/3.0/cursor-agent" && ln -s "$V/3.0/cursor-agent" "$HOME/.local/bin/cursor-agent"
# A copy of a system program would not run, so make one.
echo 'int sleep(int); int main(void) { return sleep(900); }' | cc -x c - -o "$V/2.0/node" || exit 1
mkdir -p "$HOME/.claude/debug" "$HOME/.claude/projects/p" "$HOME/.codex/log"
touch "$HOME/.claude/debug/old.txt" "$HOME/.claude/debug/new.txt" "$HOME/.claude/projects/p/chat.jsonl" "$HOME/.codex/log/old.log"
C="$JANITOR_AGENT_TMP"
mkdir -p "$C/project/old/deep" "$C/project/new/deep"
mkdir -p "$HOME/.Trash/folder" && touch "$HOME/.Trash/file" && ln -s "$G" "$HOME/.Trash/link"
mkdir -p "$L/Developer/Xcode/DerivedData/App-abc" "$L/Developer/Xcode/Archives/keep"

mkdir "$G/wt-fresh/target" "$G/wt-fresh/coverage" && touch "$G/wt-fresh/target/new" "$G/wt-fresh/coverage/lcov.info"
find "$HOME" "$C" -exec touch -h -t 202001010000 {} +
touch "$L/Developer/Xcode/DerivedData/Today/Build/Products/Debug/x/new" "$TB/243.8.1/bin/new" "$G/wt-deep/a/b/c/d/e/f/new" "$G/deep/p/a/c/k/a/g/e.ts" "$L/Caches/UsedApp/new" "$HOME/.claude/debug/new.txt" "$C/project/new/deep/new"
touch .git/worktrees/wt-fresh/index "$G/wt-fresh/target/new" "$G/wt-fresh/coverage/lcov.info" "$G/today/new" "$L/Caches/JetBrains/PyCharm2024.3/index/new"
touch -t 209901010000 "$D/Foo-9.0.dmg"
mkdir -p "$HOME/Applications/Foo.app" "$HOME/Applications/My Tool.app" "$HOME/Applications/Zip Ed.app"
(cd "$T" && exec -a "$T/Visual Studio Code - Insiders.app/Contents/MacOS/Electron" sleep 900) & editor=$!
disown "$editor"
(cd "$T" && exec "$V/2.0/node" 3>"$G/opened/notes") & agent=$!
disown "$agent"
(cd "$T" && exec bash -c 'sleep 900; true' "$HOME/.npm/_npx/runs/server.js") & npx=$!
disown "$npx"
(cd "$G/café" && exec sleep 900) & cafe=$!
disown "$cafe"
(cd "$T" && exec bash -c 'sleep 900; true' x --config "$G/named app/dist/serve.cfg") & named=$!
disown "$named"
(cd "$G/wt-busy" && exec sleep 900) & busy=$!
disown "$busy"
sleep 1
# Standing in the project would count as using it.
cd "$T" || exit 1
A="$G/my app"

bad=0
gone() { [ ! -e "$1" ] || { echo "FAIL, still there: $1"; bad=1; }; }
kept() { [ -e "$1" ] || { echo "FAIL, deleted: $1"; bad=1; }; }

"$J" exclude | grep -q "Nothing is excluded" || { echo "FAIL, the list does not start empty"; bad=1; }
(cd "$G" && "$J" exclude "Not [mine] é" "$D/private/" "$G/today/.tox/keep-this" >/dev/null) || { echo "FAIL, exclude"; bad=1; }
"$J" exclude "$G/no such folder" 2>/dev/null && { echo "FAIL, excluded a folder that does not exist"; bad=1; }
"$J" exclude "$X" | grep -q already || { echo "FAIL, excluded twice"; bad=1; }
[ "$("$J" exclude | grep -c '◆')" = 3 ] || { echo "FAIL, wrong list of excluded folders"; bad=1; }

# The scan runs beside the rest, on a copy of the home folder.
cp -Rp "$HOME" "$T/copy"
(cd "$T/copy" && find . | sort) >"$T/before"
HOME="$T/copy" "$J" scan >"$T/scan" 2>"$T/scan-errors" & scan=$!
# No, no answer, or quit after a yes: nothing goes.
echo n | "$J" clean rust >/dev/null
"$J" clean rust >/dev/null </dev/null
printf 'y\nq\n' | "$J" clean rust reports >/dev/null
kept "$A/target"; kept "$A/test-results"; kept "$A/coverage"; kept "$G/wt-ok"
grep -E 'prune|clean|purge' "$T/calls" && { echo "FAIL, cleared without a yes"; bad=1; }
"$J" scann 2>&1 | grep -q "Did you mean: janitor scan" || { echo "FAIL, a typing slip gets no hint"; bad=1; }
"$J" clean nonsense 2>/dev/null && { echo "FAIL, unknown area accepted"; bad=1; }
"$J" clean --yes rust reports updaters >/dev/null
gone "$A/target"; gone "$A/test-results"; gone "$A/coverage"; gone "$HOME/Library/Caches/x-updater"
kept "$A/tracked/target/keep"; kept "$G/wt-fresh/target"; kept "$G/wt-ok"
kept "$A/tracked/coverage/lcov.info"; kept "$A/mine/coverage/plan.txt"; kept "$A/rows/coverage/my.csv"; kept "$G/wt-fresh/coverage/lcov.info"
kill -0 "$busy" || { echo "FAIL, the program that keeps wt-busy in use has ended"; bad=1; }

# "All" covers the safe areas only; a group with --yes leaves out what needs a name.
printf 'a\na\nn\n' | "$J" clean packages trash >/dev/null; kept "$HOME/.npm/_npx/idle"
printf 'a\na\nn\nn\n' | "$J" clean packages trash >/dev/null; kept "$HOME/.npm/_npx/idle"
grep -E 'prune|clean|purge' "$T/calls" && { echo "FAIL, cleared without the last yes"; bad=1; }
# The same program, but it does not see the Go and Rust tools that may really run on this Mac, in an editor for example.
perl -pe 'print "ps() { /bin/ps \"\$@\" | /usr/bin/grep -vE \"(^|/)(go|gopls|cargo|rustc|rust-analyzer)( |\\\$)\"; }\n" if /^# Other tools come from PATH/' "$J" >"$T/alone"; chmod +x "$T/alone"
[ "$(diff "$J" "$T/alone" | grep -c '^>')" = 1 ] || { echo "FAIL, the stand-in for ps is not in place"; bad=1; }
printf 'a\na\nn\ny\n' | "$T/alone" clean packages trash >/dev/null
gone "$HOME/.npm/_npx/idle"; kept "$HOME/.npm/_npx/runs"; gone "$L/Caches/node-gyp"; kept "$HOME/.cargo/bin"
gone "$HOME/.cargo/registry/src"
for call in "uv cache prune" "go clean -cache" "npm cache clean" "brew cleanup" "python3 -I -m pip"; do
  grep -q "^$call" "$T/calls" || { echo "FAIL, not called: $call"; bad=1; }
done
grep -q "docker.*prune" "$T/calls" && { echo "FAIL, Docker was not named"; bad=1; }
kept "$HOME/.Trash/file"
kept "$HOME/.cargo/git/db"
"$J" clean --yes agents git containers >/dev/null
grep -q "docker image prune" "$T/calls" && { echo "FAIL, images went without being named"; bad=1; }
"$J" clean --yes docker-images >/dev/null
gone "$V/1.0"; kept "$V/2.0"; kept "$V/3.0"; kept "$V/4.0"; kept "$HOME/.copilot/pkg/universal/1.0"
gone "$HOME/.claude/debug/old.txt"; gone "$HOME/.codex/log/old.log"; kept "$HOME/.claude/debug/new.txt"; kept "$HOME/.claude/projects/p/chat.jsonl"
kept "$C/project/old"; kept "$G/wt-ok"
grep -q "docker image prune" "$T/calls" || { echo "FAIL, containers not cleared"; bad=1; }
"$J" clean --yes agent-temp trash >/dev/null
gone "$C/project/old"; kept "$C/project/new"; gone "$HOME/.Trash/file"; gone "$HOME/.Trash/folder"; [ ! -L "$HOME/.Trash/link" ] || { echo "FAIL, link left in the Trash"; bad=1; }
kept "$A/.git"
"$J" agents >"$T/agents"
grep -q '• Codex ' "$T/agents" || { echo "FAIL, Codex not detected"; bad=1; }
grep -q 'Goose' "$T/agents" && { echo "FAIL, Goose detected without a trace of it"; bad=1; }

# From a terminal inside the editor, the editor is open too.
bash -c 'exec -a "$1/Windsurf.app/Contents/MacOS/Electron" bash -c "\"$2\" clean --yes windsurf >/dev/null; true"' x "$T" "$J"
kept "$L/Application Support/Windsurf/CachedData"
touch "$HOME/.Trash/file2"
# By number; a dry run shows the folders and leaves them.
"$J" clean --dry-run 7 >"$T/dry"; grep -q 'Caches/Microsoft Edge$' "$T/dry" || { echo "FAIL, the dry run does not show what would go"; bad=1; }
kept "$L/Caches/Microsoft Edge"
"$J" clean --yes 7 >/dev/null; gone "$L/Caches/Microsoft Edge"; kept "$L/Caches/com.other.app"
"$J" clean --yes 10 >/dev/null; kept "$HOME/.Trash/file2"; rm "$HOME/.Trash/file2"
"$J" clean --yes 99 2>/dev/null && { echo "FAIL, took a group number that does not exist"; bad=1; }
mkdir "$T/here" "$T/here/projects"; (cd "$T/here" && "$J" exclude projects 2>/dev/null) && { echo "FAIL, took a folder for the area of that name"; bad=1; }
# An excluded area is not offered, not even inside its group.
"$J" exclude python >/dev/null; "$J" clean --yes projects >/dev/null; kept "$A/.tox"
"$J" clean --yes python 2>&1 | grep -q "you excluded python" || { echo "FAIL, cleared an excluded area"; bad=1; }
"$J" scan >"$T/scan2"; grep -q '• python ' "$T/scan2" && { echo "FAIL, scan offers an excluded area"; bad=1; }
grep -q '◆ area python' "$T/scan2" || { echo "FAIL, scan does not say that python is excluded"; bad=1; }
"$J" include python >/dev/null; "$J" exclude | grep -q python && { echo "FAIL, include python"; bad=1; }

# What the bullets of a scan say, in a terminal with and without colours.
coloured() { env -u NO_COLOR TERM=xterm-256color JANITOR_BIG_MB=2 "$@" script -q /dev/null "$J" scan </dev/null 2>/dev/null | tr -d '\r'; }
coloured >"$T/colours"; coloured NO_COLOR=1 >"$T/no-colours"
green="$esc[1;32m•$esc[0m" yellow="$esc[1;33m◦$esc[0m" blue="$esc[1;34m◆$esc[0m"
for want in "$green jetbrains " "$green uv " "$yellow worktrees " "$yellow docker-images " "$yellow vscode-insiders " "$blue Downloads " "$blue downloads " "$blue ~/Downloads/private" "$green safe " "$yellow unclear" "$blue stays"; do
  grep -qF -- "$want" "$T/colours" || { echo "FAIL, wrong bullet, wanted: $want"; bad=1; }
done
grep -qF "$esc[2m" "$T/colours" && { echo "FAIL, the scan still has grey text:"; grep -F "$esc[2m" "$T/colours"; bad=1; }
grep -q "$esc\[[0-9;]*m" "$T/no-colours" && { echo "FAIL, colours in spite of NO_COLOR"; bad=1; }
for want in '• jetbrains ' '◦ worktrees ' '◦ vscode-insiders .*quit Visual Studio Code - Insiders first' '◆ downloads '; do
  grep -q "$want" "$T/no-colours" || { echo "FAIL, not told apart without colours: $want"; bad=1; }
done

"$J" clean --yes python installers jetbrains android-studio windsurf vscode-insiders xcode >/dev/null
kept "$G/opened/.tox"; kept "$G/named app/.tox"; kept "$L/Developer/Xcode/DerivedData/Today"; gone "$A/.tox"; gone "$A/mine/coverage/.tox"; gone "$A/pkg/__pycache__"; kept "$A/node_modules"; kept "$A/.venv"
gone "$D/Foo-1.2.3-mac-arm64.dmg"; gone "$D/My_Tool-macos-universal.pkg"; gone "$D/z1.zip"; gone "$D/Ed 1.zip"; kept "$D/Ed [1].zip"
for f in Foo-9.0.dmg Absent-1.0.dmg holiday.zip 照片.dmg z2.zip movie.mov; do kept "$D/$f"; done
[ "$(ls "$HOME/.Trash" | wc -l | tr -d ' ')" = 4 ] || { echo "FAIL, installers are not in the Trash"; bad=1; }
gone "$L/Caches/JetBrains/PyCharm2024.1/index"; gone "$L/Caches/JetBrains/PyCharm2025.9/index"; gone "$L/Logs/JetBrains/PyCharm2024.1"
kept "$L/Caches/JetBrains/PyCharm2024.1/LocalHistory"; kept "$L/Application Support/JetBrains/PyCharm2024.1/plugins"
kept "$L/Caches/JetBrains/PyCharm2024.3/index"; kept "$L/Caches/JetBrains/PyCharm2025.10/index"; kept "$L/Caches/JetBrains/Rider2023.1/index"
kept "$TB/243.8.1"; gone "$TB/243.9.1"; kept "$TB/243.10.1"
gone "$L/Caches/Google/AndroidStudio2024.1/x"; kept "$L/Caches/Google/AndroidStudio2025.1/x"; kept "$L/Caches/Google/Chrome2024.1/x"
gone "$L/Application Support/Windsurf/CachedData"; kept "$L/Application Support/Windsurf/User/globalStorage"
kept "$L/Application Support/Code - Insiders/CachedData"
gone "$L/Developer/Xcode/DerivedData/App-abc"; kept "$L/Developer/Xcode/Archives/keep"
kept "$W/gone"; kept "$HOME/.windsurf/extensions"
JANITOR_BIG_MB=2 "$J" list large >"$T/large"
grep -q "$esc" "$T/large" && { echo "FAIL, a folder name can send codes to the terminal"; bad=1; }
grep -q movie.mov "$T/large" || { echo "FAIL, large file not shown"; bad=1; }
grep -q secret.mov "$T/large" && { echo "FAIL, excluded file shown"; bad=1; }
kept "$D/private/My_Tool-1.0.dmg"; kept "$G/today/.tox/keep-this"

"$J" clean --yes idle-packages gone-projects gone-editors ide-old >/dev/null
gone "$A/node_modules"; gone "$A/.venv"; kept "$G/today/node_modules"; kept "$G/nolist/node_modules"
kept "$G/deep/node_modules"; kept "$G/loose/.venv"
gone "$W/gone"; for w in here disk remote linked mounted; do kept "$W/$w"; done
gone "$HOME/.windsurf/extensions"; kept "$HOME/.vscode/extensions"
gone "$L/Application Support/JetBrains/PyCharm2024.1"; gone "$L/Caches/JetBrains/PyCharm2024.1/LocalHistory"
kept "$L/Application Support/JetBrains/PyCharm2025.10/plugins"; kept "$L/Caches/JetBrains/PyCharm2025.10/LocalHistory"

"$J" list worktrees >"$T/stay"
# In a real terminal git behaves differently: it starts pagers.
script -q /dev/null "$J" clean --yes git python rust reports >/dev/null 2>&1; script -q /dev/null "$J" list worktrees >/dev/null 2>&1
[ ! -e "$T/started" ] || { echo "FAIL, a project started a program in a terminal"; bad=1; }
for reason in "with files that git ignores: my.sqlite" "with files that git ignores: .env" "with commits that are only on this Mac: 1" "in the middle of a merge" \
  "with files that git ignores: target/debug/app.sqlite" "with submodules" "with files that git does not watch" "with a git setting that could start a program: filter.x.clean" "with uncommitted changes" "locked" "in use now" "changed in the last 3 days"; do
  grep -qF "$reason" "$T/stay" || { echo "FAIL, no checkout stays because: $reason"; bad=1; }
done
# Someone starts to work, or a setting of the user hides new files, between the scan and the yes.
git config --global status.showUntrackedFiles no
"$J" clean --yes worktrees >/dev/null
for w in data original rebase modules unwatched skipped built deep detached wandered editable; do kept "$G/wt-$w"; done
gone "$G/wt-copied"; git -C "$A" rev-parse -q --verify copied >/dev/null || { echo "FAIL, branch copied lost"; bad=1; }
kept "$G/every-wt"; kept "$G/pager-wt"; kept "$G/byte-wt"; kept "$G/lines-wt"; kept "$G/log-wt"; kept "$G/long-wt"; kept "$G/evil-wt"; kept "$G/lfs-wt"; kept "$G/inner-wt"

# ---- attacks
(cd "$G" && "$J" clean --yes python rust reports xcode npx updaters app-caches pip uv npm go >"$T/screen" 2>&1)
grep '^cwd ' "$T/calls" | grep -v '^cwd /$' | sort -u | grep . && { echo "FAIL, started a tool inside a project"; bad=1; }
kept "$G/solana/target/deploy/vault-keypair.json"; kept "$G/results/target/release/results.json"; kept "$G/notes/target/debug/examples/results.json"; kept "$G/notes/.tox/py/src/lib/.git"; kept "$G/café/.tox"
env -i PATH="$PATH" HOME="$HOME" TMPDIR="${TMPDIR:-/tmp}" JANITOR_AGENT_TMP="$JANITOR_AGENT_TMP" "$J" clean --yes python >/dev/null 2>&1; kept "$G/café/.tox"
kept "$E/.env"; kept "$HOME/Documents/keep/target/debug/a.d"; kept "$HOME/Documents"; [ -L "$HOME/.npm/_npx/link" ] || { echo "FAIL, followed a link"; bad=1; }
gone "$L/Caches/Zotero/updates"; kept "$L/Caches/Zotero"; gone "$L/Application Support/Caches/z-updater"
gone "$L/Caches/OldApp"; kept "$L/Caches/com.apple.x"; kept "$L/Caches/UsedApp"
[ ! -e "$T/started" ] || { echo "FAIL, a project started a program"; bad=1; }
ls "$T"/wrong-tool-* 2>/dev/null && { echo "FAIL, used a tool from PATH that macOS brings itself"; bad=1; }
grep -q "$esc" "$T/screen" && { echo "FAIL, a file name can send codes to the terminal"; bad=1; }
"$J" log 1 | grep -q "$esc" && { echo "FAIL, the log can send codes to the terminal"; bad=1; }
for value in 'a[$(touch '"$T"'/started)]' 0 -1 3.5 '' 99999999999999999999; do
  JANITOR_DAYS="$value" "$J" list rust >/dev/null 2>&1 && [ -n "$value" ] && { echo "FAIL, JANITOR_DAYS=$value accepted"; bad=1; }
done
JANITOR_AGENT_TMP="$HOME/Documents" "$J" list agent-temp 2>/dev/null && { echo "FAIL, any folder can pass for agent files"; bad=1; }
echo "touch '$T/started'" >"$T/startup"
BASH_ENV="$T/startup" env 'BASH_FUNC_find%%=() { touch "$T/started"; }' "$J" list rust >/dev/null 2>&1
[ ! -e "$T/started" ] || { echo "FAIL, the environment can put in code"; bad=1; }
# A registry that really lies outside the home folder stays.
mv "$HOME/.cargo" "$HOME/.cargo-old" && ln -s "$T/outside" "$HOME/.cargo" && "$J" clean --yes cargo >/dev/null; kept "$T/outside/registry/src"
rm "$HOME/.cargo" && mv "$HOME/.cargo-old" "$HOME/.cargo"
# Other settings for git from the outside do not point it at another repository.
mkdir "$A/target" && touch -t 202001010000 "$A/target"
GIT_DIR="$E/.git" GIT_WORK_TREE="$E" "$J" list rust | grep -q 'my app/target' || { echo "FAIL, GIT_DIR confuses it"; bad=1; }
# What changes while the question waits stays.
{ until grep -q "Clear rust" "$T/wait" 2>/dev/null; do sleep 0.2; done; touch "$A/target/new"; printf 'y\ny\n'; } | "$J" clean rust >"$T/wait"
kept "$A/target/new"; grep -q "changed or in use since the scan" "$T/wait" || { echo "FAIL, does not say that the folder changed"; bad=1; }
mkdir "$W/back" && printf '{"folder":"file://%s"}' "$HOME/Documents/back" >"$W/back/workspace.json"
{ until grep -q "Clear gone-projects" "$T/wait2" 2>/dev/null; do sleep 0.2; done; mkdir "$HOME/Documents/back"; printf 'y\ny\n'; } | "$J" clean gone-projects >"$T/wait2" 2>&1
kept "$W/back/workspace.json"; grep -q "changed since the scan" "$T/wait2" || { echo "FAIL, does not say that the project is back"; bad=1; }
grep -q "This will go" "$T/wait" && grep -q "unchanged since .* 20" "$T/wait" || { echo "FAIL, no summary before deleting"; bad=1; }
rm -r "$A/target"

# Ctrl-C while one area is cleared: the next one stays.
git worktree list >/dev/null 2>&1; git -C "$A" worktree add -q "$G/wt-late" -b late && find "$G/wt-late" "$A/.git/worktrees/wt-late" -exec touch -h -t 202001010000 {} +
mkdir "$T/slow" "$HOME/.Trash/later"; git=$(command -v git)
printf '#!/bin/bash\ncase "$*" in *"worktree remove"*) touch "%s/removing"; sleep 20 ;; esac\nexec "%s" "$@"\n' "$T" "$git" >"$T/slow/git"; chmod +x "$T/slow/git"
PATH="$T/slow:$PATH" perl -e 'setpgrp; $SIG{INT} = "DEFAULT"; exec @ARGV' "$J" clean --yes worktrees trash >/dev/null 2>&1 & run=$!
for i in $(seq 100); do [ ! -e "$T/removing" ] || break; sleep 0.2; done
kill -INT -"$run"; wait "$run"; [ $? = 130 ] || { echo "FAIL, Ctrl-C did not stop the run"; bad=1; }
kept "$HOME/.Trash/later"; "$J" log 1 | grep -q "stopped before the end" || { echo "FAIL, the log does not say that the run was stopped"; bad=1; }
rmdir "$HOME/.Trash/later"

# The fence: no area lets any of these through.
sed '/^if \[ -t 1 \]/,$d' "$J" >"$T/library"
/bin/bash -c '. "$1"
  for area in $(names ""); do
    for path in / /etc "$HOME" "$HOME/" "$HOME/Documents" "$HOME/Documents/x" "$HOME/.ssh" "$HOME/.ssh/id" "$LIB" "$LIB/Caches" "$APPS" "$APPS/Claude" \
      "$HOME/.claude" "$HOME/.claude/projects" "$HOME/.claude/projects/p" "$HOME/.codex/sessions" "$HOME/.cargo/bin" "$HOME/.npm" "$HOME/Downloads" "$HOME/Downloads/report.pdf" \
      "$APPS/Cursor/User" "$APPS/Code/User/workspaceStorage" "$LIB/Caches/x-updater/../../Keychains" "$HOME/a/target/.." "$HOME/a//target" "$APPS/Claude/claude-code" \
      "$HOME/.config/superpowers" "$HOME/.config/superpowers/conversation-archive" "$HOME/.config/superpowers/conversation-archive/p/target" "$HOME/.config/superpowers/conversation-archive/p/node_modules" \
      "$HOME/.local/share/cursor-agent/versions" "$HOME/.Trash" "$LIB/Developer/Xcode/Archives/keep" "$HOME/Documents/a
/target" "/Volumes/x/target" "" target; do
      ! fits "$area" "$path" || echo "FAIL, $area may delete $path"
    done
  done' x "$T/library" >"$T/fence"; cat "$T/fence"; [ ! -s "$T/fence" ] || bad=1
kept "$X/target/debug/a.d"; kept "$X/.tox"; kept "$X/node_modules"; kept "$G/wt-excluded/.tox"; kept "$W/excluded"

# The log knows what was found, removed and skipped, and why.
"$J" clean --yes worktree-packages >/dev/null
"$J" log >"$T/log"; grep -q '^  1\. .*clean worktree-packages --yes .*freed' "$T/log" || { echo "FAIL, the last run is not in the log"; bad=1; }
grep -q 'scan .*safe, .*by name' "$T/log" || { echo "FAIL, no scan in the log"; bad=1; }
for entry in "removed	python	.*/.tox" "trashed	installer-files	.*Foo-1.2.3" "ran	uv	.*uv cache prune" "removed	worktrees	.*/wt-ok" "found	rust	" "skipped	vscode-insiders	.*quit Visual"; do
  grep -q "$entry" "$HOME/.local/state/janitor/audit.tsv" || { echo "FAIL, not in the log: $entry"; bad=1; }
done
"$J" log 99 2>/dev/null && { echo "FAIL, showed a run that does not exist"; bad=1; }
[ "$(stat -f %Lp "$HOME/.local/state/janitor")" = 700 ] || { echo "FAIL, others can read the log"; bad=1; }

# Help for everything there is.
for topic in "" areas scan clean list agents storage log exclude include schedule $("$J" help areas | awk '/^  [•◦]/ {print $2}') packages git deps; do
  [ -n "$("$J" help $topic)" ] || { echo "FAIL, no help for $topic"; bad=1; }
done
"$J" clean --help | grep -q "dry-run" || { echo "FAIL, clean --help"; bad=1; }
"$J" completions zsh | zsh -n && "$J" completions bash | bash -n || { echo "FAIL, completions"; bad=1; }

# Schedules: what I say, what it understands.
says() { # sentence, expected words
  "$J" $1 2>&1 | head -1 | grep -qF -- "$2" || { echo "FAIL, '$1' gives: $("$J" $1 2>&1 | head -1)"; bad=1; }
}
says "run daily at 9 PM" "every day at 21:00."
says "run every day at 9:05 p.m." "every day at 21:05."
says "run nightly" "every day at 21:00."
says "clean agents every friday at 18:00" "every Friday at 18:00, only for: agent-versions agent-caches claude-app codex-app."
says "scan weekdays at 12am" "every Monday, Tuesday, Wednesday, Thursday, Friday at 00:00."
says "run monthly on the 15th at noon" "on day 15 of every month at 12:00."
says "run hourly" "every hour."
says "run every 2 weeks" "do not understand '2'"
says "run daily at 25:00" "there is no '25:00'"
says "run daily at 13pm" "there is no '13pm'"
says "run at 9pm" "how often"
says "run daily and wipe everything" "do not understand 'wipe'"
says "clean trash daily" "never on a schedule"
# In any order and any spelling of the time.
says "at 9 pm run every day" "every day at 21:00."; says "daily scan at 7.15" "every day at 07:15."; says "RUN once a day at 21:00" "every day at 21:00."
says "run every evening at 8" "every day at 20:00."; says "run nightly at 9" "every day at 21:00."; says "run every night at 12" "every day at 00:00."; says "run every afternoon at 3" "every day at 15:00."
says "scan mon-fri at 8:00" "every Monday, Tuesday, Wednesday, Thursday, Friday at 08:00."; says "run every friday to monday at 7pm" "every Friday, Saturday, Sunday, Monday at 19:00."
says "run saturday and weekdays at 10:00" "every Saturday, Monday, Tuesday, Wednesday, Thursday, Friday at 10:00."; says "run every monday monday at 5pm" "every Monday at 17:00."
says "clean agents and codex-app daily at 9pm" "only for: agent-versions agent-caches claude-app codex-app."; says "clean everything daily at 9pm" "every day at 21:00."
says "run on the 3rd of every month at 0:30" "on day 3 of every month at 00:30."
# Refused, not guessed: two times, contradictions, one single day, words without a meaning.
says "run daily at 9 am and 6 pm" "one time only"; says "run monthly on the 1st and 15th" "one day of the month only"; says "run every morning at 9 pm" "not in the morning"
says "run daily on monday" "do not fit together"; says "run hourly on weekdays" "do not fit together"; says "scan and clean agents daily" "scan or clean"; says "clean cursor and everything daily" "everything, or only"
says "run on monday at 9" "how often"; says "run every sunday night at 2" "start or the end of the day"; says "run every monday at midnight" "start or the end of the day"
for words in "every other day" "twice a day" "every 3 days" "daily except sunday" "every mondayish" "daily between 9 and 17" "daily at 9pm; ls" 'daily at $(id)' "daily at 9pm <b>" "daily at 008"; do says "run $words" "do not understand"; done
# A star is no list of file names.
mkdir "$T/star"; touch "$T/star/daily" "$T/star/noon"; (cd "$T/star" && "$J" "run daily *" 2>&1) | grep -qF "understand '*'" || { echo "FAIL, a star became file names"; bad=1; }
"$J" "run daily $(printf 'x%.0s' $(seq 400))" 2>&1 | grep -q "too long" || { echo "FAIL, took a very long sentence"; bad=1; }
"$J" "run daily at ${esc}[2J" 2>&1 | grep -q "$esc" && { echo "FAIL, a sentence can send codes to the terminal"; bad=1; }
"$J" run every friday | grep -q "gave no time" || { echo "FAIL, does not say which time it took"; bad=1; }
"$J" "Run Mondays and Thursdays at 7:30 AM" >/dev/null || { echo "FAIL, a sentence in quotes"; bad=1; }
P="$L/LaunchAgents/local.janitor.plist"
[ "$(plutil -extract StartCalendarInterval json -o - "$P")" = '[{"Hour":7,"Minute":30,"Weekday":1},{"Hour":7,"Minute":30,"Weekday":4}]' ] || { echo "FAIL, wrong times in the schedule"; bad=1; }
plutil -extract EnvironmentVariables.PATH raw -o - "$P" | tr ':' '\n' | grep -v '^/' && { echo "FAIL, the schedule looks for programs in the current folder"; bad=1; }
grep -q "^launchctl bootstrap" "$T/calls" || { echo "FAIL, schedule not loaded"; bad=1; }
"$J" schedule | grep -q "every Monday, Thursday at 07:30" || { echo "FAIL, schedule not shown"; bad=1; }
"$J" schedule off >/dev/null; gone "$P"
"$J" "clean my whole mac" 2>/dev/null && { echo "FAIL, took a sentence without a time"; bad=1; }
# A scheduled run clears after a click only, and never what needs a name.
mkdir "$A/target" "$HOME/.Trash/again" && touch -t 202001010000 "$A/target" && truncate -s 0 "$T/calls"
"$J" scheduled clean uv rust; kept "$A/target"
echo "Clear" >"$T/click"; "$J" scheduled scan uv rust; kept "$A/target"
grep -q "uv cache prune" "$T/calls" && { echo "FAIL, a scheduled run cleared without a click"; bad=1; }
"$J" scheduled clean uv rust; gone "$A/target"; kept "$HOME/.Trash/again"
# An app that was open when the window came up is quit before the click: the window did not name it, so it stays.
printf 'kill %s 2>/dev/null; sleep 1\n' "$editor" >>"$T/bin/osascript"
"$J" scheduled clean uv vscode-insiders; kept "$L/Application Support/Code - Insiders/CachedData"
# What macOS hides from a background run can be done in the Terminal.
mkdir "$A/target" && touch -t 202001010000 "$A/target" && chmod 000 "$D"
echo "Open in Terminal" >"$T/click"; "$J" scheduled clean uv rust; kept "$A/target"
chmod 755 "$D"
grep -q "^open .*janitor.command" "$T/calls" && grep -q "janitor clean uv rust" "$HOME/.local/state/janitor/janitor.command" || { echo "FAIL, Terminal not opened"; bad=1; }

# Off the list again: a name with ~ and a comment written by hand must survive or go as asked.
printf '# mine\n~/Downloads/gone-by-now' >>"$HOME/.config/janitor/exclude"
"$J" include "$X" "$HOME/Downloads/gone-by-now" >/dev/null || { echo "FAIL, include"; bad=1; }
"$J" include "$X" 2>/dev/null && { echo "FAIL, included twice"; bad=1; }
grep -qx '# mine' "$HOME/.config/janitor/exclude" || { echo "FAIL, include lost a comment"; bad=1; }
"$J" clean --yes rust >/dev/null; gone "$X/target"; kept "$D/private"
echo 'Documents/half a path' >>"$HOME/.config/janitor/exclude"
"$J" clean --yes python >/dev/null 2>&1 && { echo "FAIL, went on with a broken list"; bad=1; }
kept "$X/.tox"
gone "$G/wt-ok"
for w in dirty ahead env fresh busy locked; do kept "$G/wt-$w"; done
git -C "$A" rev-parse -q --verify ok >/dev/null || { echo "FAIL, branch lost"; bad=1; }
wait "$scan"
grep -q "^Storage .* GB of .* GB used" "$T/scan" || { echo "FAIL, scan shows no storage"; bad=1; }
tail -1 "$T/scan" | grep -q "^  Total " || { echo "FAIL, scan did not finish, or the summary is not at the end"; bad=1; }
[ "$(grep -oE '^(10\. Trash|Kept|Excluded|Storage|Can be cleaned)' "$T/scan" | tr '\n' ' ')" = "10. Trash Kept Excluded Storage Can be cleaned " ] || { echo "FAIL, wrong order of the scan"; bad=1; }
grep -E "more stay|agents found|janitor (list|clean|help|exclude|agents|storage)|Nothing was deleted|\([0-9]+\)$" "$T/scan" && { echo "FAIL, the scan still has hints"; bad=1; }
grep -q "$esc" "$T/scan" && { echo "FAIL, colours in a file"; bad=1; }
# Every group in the summary has the size it has above, and the columns add up. Sizes are rounded to 0.1 GB.
awk '
  function mb(i) { return $i == "-" ? 0 : $(i + 1) == "GB" ? $i * 1000 : $i + 0 }
  function near(a, b, slack) { return a - b <= slack && b - a <= slack }
  /^[0-9]+\. / { above[$1] = mb(3); next }
  /^Can be cleaned/ { summary = 1; next }
  summary { gsub(/</, ""); first = $1 == "Total" ? 2 : 3; n = 0; sum = 0
    for (i = first; i <= NF; i++) { v = mb(i); n++; sum += v; if ($i != "-") i++
      if ($1 == "Total") { if (!near(v, column[n], 200)) print "FAIL, column " n " does not add up" } else column[n] += v }
    if (n != 3) print "FAIL, not three columns: " $0
    if ($1 != "Total") { seen[$1]; if (!near(sum, above[$1], 160)) print "FAIL, the summary has another size: " $0 } }
  END { for (g in above) if (above[g] > 0 && !(g in seen)) print "FAIL, not in the summary: " g; if (!summary) print "FAIL, no summary by source" }
' "$T/scan" >"$T/sums"; cat "$T/sums"; [ ! -s "$T/sums" ] || bad=1
[ ! -s "$T/scan-errors" ] || { echo "FAIL, scan complains:"; cat "$T/scan-errors"; bad=1; }
grep -q '• jetbrains ' "$T/scan" && grep -q "found	jetbrains	.*	6 items" "$T/copy/.local/state/janitor/audit.tsv" || { echo "FAIL, scan does not count the old JetBrains folders"; bad=1; }
grep -q '• android-studio' "$T/scan" || { echo "FAIL, scan leaves out Android Studio"; bad=1; }
# ---- a dry run: every area once, a headline that is the sum of its lines, and what stays apart from it
HOME="$T/copy" "$J" clean --dry-run >"$T/once" 2>&1
grep -E '^  [•◦] ' "$T/once" | awk '{print $2}' | sort | uniq -d | grep . && { echo "FAIL, the dry run shows an area twice"; bad=1; }
for area in uv docker-cache rust jetbrains installer-files; do [ "$(grep -cE "^( *[•◦] )?$area " "$T/once")" = 1 ] || { echo "FAIL, not once in the dry run: $area"; bad=1; }; done
awk '
  function mb(size, unit) { return unit == "GB" ? size * 1000 : size }
  function near(a, b) { return a - b <= 200 && b - a <= 200 }
  /^Would go/ { sure = mb($3, $4); for (i = 5; i <= NF; i++) if ($i == "to") most = mb($(i + 1), $(i + 2)); over = 1; next }
  /^  [•◦] / && !over { if ($3 == "<") limits += mb($4, $5); else sum += mb($3, $4) }
  END { if (!over) print "FAIL, no headline"; if (!near(sum, sure)) print "FAIL, the lines are " sum " MB, the headline says " sure
    if (!limits || !near(limits, most)) print "FAIL, the limits are " limits " MB, the headline says " most }' "$T/once" >"$T/sums"
cat "$T/sums"; [ ! -s "$T/sums" ] || bad=1
grep -q "decided by uv.* and Docker$" "$T/once" || { echo "FAIL, does not say who decides"; bad=1; }
HOME="$T/copy" "$J" clean --dry-run python >"$T/few"; grep -q "and [0-9]* more, together .*: janitor list python" "$T/few" || { echo "FAIL, a long list is not cut"; bad=1; }
[ "$(grep -cE ' [KMG]B   ~/' "$T/few")" = 5 ] || { echo "FAIL, not the five largest"; bad=1; }
HOME="$T/copy" "$J" list python >"$T/small"; grep -qE '^ +[0-9]+ KB   ~/' "$T/small" || { echo "FAIL, small folders have no size in KB"; bad=1; }
# An open app: its caches are not among what goes.
(cd "$T" && exec -a "$T/Windsurf.app/Contents/MacOS/Electron" sleep 60) >/dev/null 2>&1 & open=$!; disown "$open"; sleep 1
HOME="$T/copy" "$J" clean --dry-run windsurf rust >"$T/stays"; kill "$open"
sed '/^Stays for now/,$d' "$T/stays" | grep -q windsurf && { echo "FAIL, what waits for an app is among what goes"; bad=1; }
sed -n '/^Stays for now/,$p' "$T/stays" | grep -q "windsurf .*quit Windsurf first" || { echo "FAIL, does not say what stays, and why"; bad=1; }
# Docker images go only by name, so they are not in the column of what a plain clean covers.
grep -qE '^  2\. Containers +- +< 2\.5 GB +< 1\.5 GB$' "$T/scan" || { echo "FAIL, wrong columns: $(grep '^  2\. Containers' "$T/scan")"; bad=1; }
# A new home: no empty headings. The bar is made of characters that can be copied.
mkdir "$T/new"; HOME="$T/new" "$J" scan 2>/dev/null | grep -E '^(Excluded|Kept|[0-9]+\. (Git|IDEs|Browsers))' && { echo "FAIL, empty headings"; bad=1; }
env -u NO_COLOR HOME="$T/new" TERM=xterm-256color COLORTERM=truecolor script -q /dev/null "$J" scan </dev/null >"$T/bar"
grep -q '█████' "$T/bar" && ! grep -q "$esc\[48;5" "$T/bar" || { echo "FAIL, the storage bar cannot be copied"; bad=1; }
(cd "$T/copy" && find . | grep -v '^./.local/state' | sort) | diff <(grep -v '^./.local/state' "$T/before") - || { echo "FAIL, scan changed something"; bad=1; }
gone "$G/wt-ok"

grep -v 'half a path' "$HOME/.config/janitor/exclude" >"$T/list" && cat "$T/list" >"$HOME/.config/janitor/exclude"
# ---- commands: a slip gets the right hint and exit code 2, and no word is silently ignored
slip() { # "WORDS" EXPECTED TEXT
  local said
  said=$("$J" $1 2>&1 </dev/null); [ $? = 2 ] || { echo "FAIL, no exit code 2: janitor $1"; bad=1; }
  echo "$said" | grep -qF -- "$2" || { echo "FAIL, 'janitor $1' says: $said"; bad=1; }
}
slip look "janitor scan"; slip check "janitor scan"; slip status "janitor storage"; slip schedul "janitor schedule"; slip version "janitor --version"; slip nonsense "janitor help"
slip "scan git" "always covers everything"; slip "agents x" "takes nothing"; slip "storage x" "takes nothing"; slip "list rust python" "one name"; slip "log 1 2" "one name"
slip "list 0" "no group 0"; slip "list 99" "no group 99"; slip "list nothing" "a group"; slip "clean -n" "unknown option: -n"; slip "clean 0" "no group 0"
"$J" clean --dry-run "" >/dev/null 2>&1; [ $? = 2 ] || { echo "FAIL, an empty name counts as everything"; bad=1; }
"$J" list xcode 2>&1 >/dev/null | grep -q "nothing to clear" || { echo "FAIL, an empty list says nothing"; bad=1; }
"$J" help agents | grep -q "agent-temp" || { echo "FAIL, help agents does not name the areas"; bad=1; }
# A tool that fails or is not there is not logged as done.
mkdir "$T/fails"; printf '#!/bin/bash\n[ "$1" = env ] && echo "%s"; exit 3\n' "$L/Caches/go-build" >"$T/fails/go"; chmod +x "$T/fails/go"; mkfile 2m "$L/Caches/go-build/again" 2>/dev/null || { mkdir -p "$L/Caches/go-build"; mkfile 2m "$L/Caches/go-build/again"; }
{
  PATH="$T/fails:$PATH" "$T/alone" clean --yes go >/dev/null 2>&1; "$J" log 1 | grep -q "skipped .*go clean -cache -modcache' failed" || { echo "FAIL, the log does not say that a tool failed"; bad=1; }
}

# A group by name and by number shows the same, area by area.
"$J" list git >"$T/by-name" 2>&1; "$J" list 4 >"$T/by-number" 2>&1; [ -s "$T/by-name" ] && cmp "$T/by-name" "$T/by-number" || { echo "FAIL, list git and list 4 differ"; bad=1; }
grep -q "These stay" "$T/by-name" || { echo "FAIL, list git does not say what stays"; bad=1; }
mkdir -p "$L/Caches/Firefox" "$L/Caches/Comet"; touch "$L/Caches/Firefox/x" "$L/Caches/Comet/x"
"$J" list browsers >"$T/browsers"; grep -q '^firefox ' "$T/browsers" && grep -q 'Caches/Comet$' "$T/browsers" || { echo "FAIL, list browsers"; bad=1; }
"$J" exclude firefox >/dev/null; "$J" list 7 | grep -q firefox && { echo "FAIL, list of a group shows an excluded area"; bad=1; }; "$J" include firefox >/dev/null

# ---- logs that Claude Code keeps for a project stay with an excluded project
K="$L/Caches/claude-cli-nodejs"; Q="$HOME/Documents/q"; q=$(echo "$Q" | sed 's/[^A-Za-z0-9]/-/g')
long=$(printf 'l%.0s' $(seq 210))
mkdir -p "$Q/foo" "$Q/two words" "$Q/$long"; mkdir -p "$Q/$(printf 'caf\303\251')" "$Q/照片"
logs() { rm -rf "$K"; for name in foo foo-sub foo-bar food fo two-words two-words-x two caf- cafe- cafx -- --- plain; do mkdir -p "$K/$q-$name"; done
  mkdir "$K/$(echo "$q-$long" | cut -c1-200)-1a2b3c"; find "$K" -mindepth 1 -exec touch -h -t 202001010000 {} +; }
logs
"$J" list agent-caches | grep -c claude-cli-nodejs | grep -qx 15 || { echo "FAIL, not all logs are offered: $("$J" list agent-caches | grep -c claude-cli-nodejs)"; bad=1; }
"$J" exclude "$Q/foo" "$Q/two words" "$Q/$(printf 'caf\303\251')" "$Q/照片" "$Q/$long" >/dev/null
"$J" list agent-caches >"$T/offered" 2>&1; "$J" clean --dry-run agent-caches >"$T/offered-dry"
grep -E "claude-cli-nodejs" "$T/offered" | sed 's/.*-q-//' | sort | tr '\n' ' ' | grep -qx "cafx fo food plain two " || { echo "FAIL, wrong logs offered:"; cat "$T/offered"; bad=1; }
for name in foo foo-sub foo-bar two-words two-words-x caf- cafe- -- ---; do grep -qE -- "$q-$name\$" "$T/offered-dry" && { echo "FAIL, the dry run shows $name"; bad=1; }; done
"$J" clean --yes agent-caches >/dev/null
for name in foo foo-sub foo-bar two-words two-words-x caf- cafe- -- ---; do kept "$K/$q-$name"; done
kept "$K/$(echo "$q-$long" | cut -c1-200)-1a2b3c"
for name in food fo two cafx plain; do gone "$K/$q-$name"; done
# Its work files too.
mkdir -p "$C/$q-foo/s1" "$C/$q-foo-sub/s1" "$C/$q-food/s1" "$C/$q-caf-/s1"; find "$C" -mindepth 1 -exec touch -h -t 202001010000 {} +
"$J" list agent-temp >"$T/work" 2>&1; grep -q -- "$q-food/s1" "$T/work" && ! grep -qE -- "$q-(foo|foo-sub|caf-)/" "$T/work" || { echo "FAIL, wrong work files offered:"; cat "$T/work"; bad=1; }
"$J" clean --yes agent-temp >/dev/null; kept "$C/$q-foo/s1"; kept "$C/$q-foo-sub/s1"; kept "$C/$q-caf-/s1"; gone "$C/$q-food/s1"
"$J" include "$Q/foo" >/dev/null; "$J" clean --yes agent-caches >/dev/null
gone "$K/$q-foo"; gone "$K/$q-foo-bar"; kept "$K/$q-two-words"
# ---- security tools: nothing of theirs goes, in any area; a likeness in the middle of a word is none
mkdir -p "$L/Caches/"{com.drata.agent.ShipIt,drata-agent-updater,nordpass-updater,com.crowdstrike.falcon.App.ShipIt,Acme-VPN-updater,com.dratatouille.ShipIt,kitchensanta-updater,lulubelle-updater,acmepwm-updater,io.tailscale.ipn.macsys} "$L/Application Support/Caches/jumpcloud-updater"
mkfile 11m "$L/Caches/io.tailscale.ipn.macsys/x"; mkdir -p "$HOME/Applications/Tailscale.app"
touch "$D/Tailscale-1.2.3-macos.pkg"; find "$L/Caches" "$L/Application Support/Caches" "$D/Tailscale-1.2.3-macos.pkg" -exec touch -h -t 202001010000 {} +; touch "$HOME/Applications/Tailscale.app"
"$J" list updaters >"$T/updaters"; "$J" list security-tools >"$T/security"
for name in com.dratatouille.ShipIt kitchensanta-updater lulubelle-updater; do grep -q "/$name\$" "$T/updaters" || { echo "FAIL, takes $name for a security tool"; bad=1; }; done
for name in acmepwm-updater com.drata.agent.ShipIt drata-agent-updater nordpass-updater com.crowdstrike.falcon.App.ShipIt Acme-VPN-updater jumpcloud-updater io.tailscale.ipn.macsys Tailscale-1.2.3-macos.pkg; do
  grep -q "/$name\$" "$T/security" || { echo "FAIL, not among the security tools: $name"; bad=1; }
done
"$J" scan >"$T/scan3" 2>/dev/null; grep -q '◆ security-tools ' "$T/scan3" || { echo "FAIL, the scan does not show the security tools"; bad=1; }
"$J" clean --yes updaters app-caches installer-files >"$T/cleaned"
kept "$L/Caches/drata-agent-updater"; kept "$L/Caches/com.drata.agent.ShipIt"; kept "$L/Caches/nordpass-updater"; kept "$L/Caches/com.crowdstrike.falcon.App.ShipIt"; kept "$L/Caches/Acme-VPN-updater"
kept "$L/Application Support/Caches/jumpcloud-updater"; kept "$L/Caches/io.tailscale.ipn.macsys/x"; kept "$D/Tailscale-1.2.3-macos.pkg"
gone "$L/Caches/com.dratatouille.ShipIt"; gone "$L/Caches/kitchensanta-updater"; gone "$L/Caches/lulubelle-updater"
"$J" help security-tools | grep -q "CrowdStrike" || { echo "FAIL, help does not name the security tools"; bad=1; }

# ---- a Go tool that runs keeps Go's caches
(cd "$T" && exec -a "$T/gopls" sleep 60) >/dev/null 2>&1 & gopls=$!; disown "$gopls"; sleep 1
"$J" clean --dry-run go 2>/dev/null | grep -q "go or gopls is running" || { echo "FAIL, does not see that gopls is running"; bad=1; }; kill "$gopls"

# ---- Homebrew's own number, and the size of its downloads when it gives none
"$J" clean --dry-run homebrew >"$T/brew1"; grep -q '• homebrew  *< 1.8 GB' "$T/brew1" || { echo "FAIL, not Homebrew's own number"; bad=1; }
mkdir -p "$L/Caches/Homebrew"; mkfile 3m "$L/Caches/Homebrew/again"; touch "$T/brew-fails"
"$J" clean --dry-run homebrew >"$T/brew2"; grep -q '• homebrew  *< [0-9]* MB' "$T/brew2" || { echo "FAIL, no number for Homebrew when it gives none"; bad=1; }; rm "$T/brew-fails"

# ---- no projects found: it says so, and how to name the folder. With projects it says nothing.
N="$T/none"; mkdir -p "$N/Documents/shop/below"; git init -q "$N/Documents/shop/below"
HOME="$N" "$J" scan >"$T/none1" 2>/dev/null; HOME="$N" "$J" list idle-packages >"$T/none2" 2>&1; HOME="$N" "$J" list 3 >"$T/none3" 2>&1
for file in none1 none2 none3; do grep -q "No projects found" "$T/$file" && grep -qF 'JANITOR_ROOTS="$HOME/Documents/my-projects" janitor scan' "$T/$file" || { echo "FAIL, does not say that there are no projects: $file"; bad=1; }; done
HOME="$N" JANITOR_ROOTS="$N/Documents/shop" "$J" list python 2>&1 | grep -q "No .*projects found" && { echo "FAIL, says there are no projects, but there is one"; bad=1; }
"$J" list xcode 2>&1 | grep -q "No projects found" && { echo "FAIL, speaks of projects where it is about something else"; bad=1; }

# ---- projects right in the home folder and in Documents; nothing deeper, no links, nothing excluded
K2="$T/direct"; mkdir -p "$K2/Documents" "$K2/Desktop"; pro() { git clone -q "$T/origin.git" "$1" 2>/dev/null; mkdir -p "$1/pkg/__pycache__" "$1/target/debug" "$1/node_modules"; touch "$1/target/debug/a.d"; }
pro "$K2/at home"; pro "$K2/Documents/in-docs"; pro "$K2/Documents/left-alone"; pro "$K2/Documents/deep/er"; pro "$K2/.dotted"; pro "$K2/Desktop/on-desk"; pro "$K2/code"
mkdir -p "$K2/no-git/target/debug" "$K2/no-git/__pycache__"; touch "$K2/no-git/Cargo.toml"; ln -s "$K2/Documents/deep/er" "$K2/linked"
mkdir -p "$K2/Documents/in-docs/saved/__pycache__" "$K2/Documents/in-docs/fresh/__pycache__"; touch "$K2/Documents/in-docs/saved/__pycache__/keep.pyc"; git -C "$K2/Documents/in-docs" add -f saved; git -C "$K2/Documents/in-docs" commit -qm saved
find "$K2" -exec touch -h -t 202001010000 {} +; touch "$K2/Documents/in-docs/fresh/__pycache__/new.pyc"
HOME="$K2" "$J" exclude "$K2/Documents/left-alone" >/dev/null
HOME="$K2" "$J" list python >"$T/direct1" 2>&1; HOME="$K2" "$J" list rust >>"$T/direct1" 2>&1
for want in '~/at home/pkg/__pycache__' '~/Documents/in-docs/pkg/__pycache__' '~/at home/target' '~/Documents/in-docs/target' '~/code/target'; do [ "$(grep -cF -- "$want" "$T/direct1")" = 1 ] || { echo "FAIL, not offered exactly once: $want"; bad=1; }; done
grep -E 'left-alone|deep|dotted|on-desk|no-git|linked|saved|fresh|No projects' "$T/direct1" && { echo "FAIL, offers what it must leave alone"; bad=1; }
HOME="$K2" JANITOR_ROOTS="$K2/Documents/deep" "$J" list rust 2>&1 | sed 's/.*  //' | tr '\n' ' ' | grep -qx '~/Documents/deep/er/target ' || { echo "FAIL, JANITOR_ROOTS does not decide alone"; bad=1; }
HOME="$K2" "$J" clean --yes rust python >/dev/null; gone "$K2/at home/target"; gone "$K2/Documents/in-docs/pkg/__pycache__"; kept "$K2/Documents/in-docs/node_modules"
kept "$K2/Documents/in-docs/saved/__pycache__/keep.pyc"; kept "$K2/Documents/in-docs/fresh/__pycache__/new.pyc"; kept "$K2/Documents/left-alone/target"; kept "$K2/Documents/deep/er/target"; kept "$K2/no-git/target"; kept "$K2/Desktop/on-desk/target"
# Documents itself in git is no project, but the one in it is.
K3="$T/docs-in-git"; mkdir -p "$K3/Documents/notes/__pycache__"; git init -q "$K3/Documents"; echo __pycache__ >"$K3/Documents/.gitignore"; find "$K3" -exec touch -h -t 202001010000 {} +
HOME="$K3" "$J" list python 2>/dev/null | grep . && { echo "FAIL, takes Documents for a project"; bad=1; }

# ---- a folder that may not be read is neither empty nor "no projects", and nobody waits for it
B="$T/blocked"; mkdir -p "$B/Documents/GitHub" "$B/Library/Caches/x-updater"; pro "$B/Documents/GitHub/app"; find "$B" -exec touch -h -t 202001010000 {} +
printf '#!/bin/bash\ncase "$1" in */Documents) [ ! -e "%s/asks" ] || exec sleep 60; echo "ls: $1: Operation not permitted" >&2; exit 1 ;; esac; exec /bin/ls "$@"\n' "$T" >"$T/refuses"; chmod +x "$T/refuses"
sed "s|^LS=/bin/ls\$|LS='$T/refuses'|" "$J" >"$T/mac-says-no"; chmod +x "$T/mac-says-no"; [ "$(diff "$J" "$T/mac-says-no" | grep -c '^>')" = 1 ] || { echo "FAIL, the stand-in for the refusal is not in place"; bad=1; }
for words in "list python" "list 3" "clean --dry-run updaters python" "scan" "list large"; do
  HOME="$B" "$T/mac-says-no" $words >"$T/no" 2>&1 || { echo "FAIL, exit code when Documents is blocked: $words"; bad=1; }
  grep -q "I may not read ~/Documents, so" "$T/no" && grep -q "Privacy & Security, Files & Folders" "$T/no" || { echo "FAIL, does not say that Documents is blocked: $words"; cat "$T/no"; bad=1; }
  grep -E "nothing to clear|No projects|not permitted|Full Disk" "$T/no" | grep -v Trash && { echo "FAIL, wrong words when Documents is blocked: $words"; bad=1; }
done
HOME="$B" "$T/mac-says-no" clean --dry-run updaters python 2>&1 | grep -q '• updaters' || { echo "FAIL, does not go on with the rest"; bad=1; }
HOME="$B" "$J" list python 2>&1 | grep -q 'GitHub/app/pkg/__pycache__' || { echo "FAIL, does not find the project once it may read Documents"; bad=1; }
chmod 000 "$B/Documents"; HOME="$B" "$J" list python >"$T/rights" 2>&1; chmod 755 "$B/Documents"; grep -q "I may not read ~/Documents" "$T/rights" && grep -q "rights of the folder" "$T/rights" || { echo "FAIL, does not tell missing rights from macOS"; bad=1; }
# A scheduled run never waits for an answer to a question of macOS, and writes down what it skipped.
touch "$T/asks"; rm -f "$T/click"; from=$(date +%s); HOME="$B" "$T/mac-says-no" scheduled clean updaters python; rm "$T/asks"
[ $(($(date +%s) - from)) -lt 30 ] || { echo "FAIL, a scheduled run waited for macOS"; bad=1; }
mv "$B/Library/Caches/x-updater" "$T/away"; echo Clear >"$T/click"; HOME="$B" "$T/mac-says-no" scheduled clean updaters python; mv "$T/away" "$B/Library/Caches/x-updater"
tail -1 "$B/.local/state/janitor/audit.tsv" | grep -q "nothing to clear in what may be read" || { echo "FAIL, a schedule asks about nothing"; bad=1; }
grep -q "skipped.*may not be read: $B/Documents" "$B/.local/state/janitor/audit.tsv" || { echo "FAIL, the log does not say that Documents was skipped"; bad=1; }

# ---- many caches: several at once, each with its checks; those in a virtual environment stay, whatever its name
M="$G/many"; git clone -q "$T/origin.git" "$M" 2>/dev/null; mkdir -p "$M/tools/env/lib/a/__pycache__" "$M/venv/lib/a/__pycache__" "$M/tracked/__pycache__"; touch "$M/tools/env/pyvenv.cfg" "$M/tracked/__pycache__/saved.pyc"
git -C "$M" add -f tracked/__pycache__; git -C "$M" commit -qm saved; for i in $(seq 90); do mkdir -p "$M/m$i/__pycache__"; done; find "$M" -exec touch -h -t 202001010000 {} +; touch "$M/m7/__pycache__/new"
env -u NO_COLOR TERM=xterm-256color script -q /dev/null "$J" clean --yes python </dev/null >"$T/progress"
[ "$(ls -d "$M"/m*/__pycache__ | wc -l | tr -d ' ')" = 1 ] || { echo "FAIL, caches left: $(ls -d "$M"/m*/__pycache__ | wc -l)"; bad=1; }
kept "$M/m7/__pycache__/new"; kept "$M/tracked/__pycache__/saved.pyc"; kept "$M/tools/env/lib/a/__pycache__"; gone "$M/venv/lib/a/__pycache__"
grep -q "Clearing python: 40 of" "$T/progress" || { echo "FAIL, does not say how far it is"; bad=1; }
"$J" clean --yes python 2>&1 | grep -q Clearing && { echo "FAIL, progress went into a file"; bad=1; }

# ---- the last checks before something goes, each on its own: here a scan that found the wrong thing does not help
# with "patched LINE": the program with one line of code put in, for what cannot be made to fail otherwise
patched() { P_LINE="$1" perl -pe 'print "$ENV{P_LINE}\n" if /^# Other tools come from PATH/' "$J"; }
sed '/^if \[ -t 1 \]/,$d' "$J" >"$T/library"
Y="$T/last"; mkdir -p "$Y/code" "$Y/Library/Caches"; pro "$Y/code/app"; A2="$Y/code/app"
mkdir -p "$A2/busy/__pycache__" "$A2/new/__pycache__" "$A2/saved/__pycache__" "$A2/stuck/__pycache__" "$A2/closed/__pycache__/in" "$A2/repo/__pycache__" "$Y/plain/__pycache__" "$Y/code/shut/x/__pycache__" "$T/elsewhere/p/__pycache__" "$Y/Library/Caches/com.drata.agent.ShipIt" "$Y/Library/Caches/good-updater" "$Y/Library/Caches/new-updater"
touch "$A2/saved/__pycache__/s.pyc" "$A2/stuck/__pycache__/f"; git -C "$A2" add -f saved; git -C "$A2" commit -qm s; git init -q "$A2/repo/__pycache__/mine"; ln -s "$A2/pkg/__pycache__" "$A2/__pycache__"; ln -s "$T/elsewhere" "$Y/code/away"
find "$Y" "$T/elsewhere" -exec touch -h -t 202001010000 {} +; touch "$A2/new/__pycache__/n" "$Y/Library/Caches/new-updater/n"; chflags uchg "$A2/stuck/__pycache__/f"; chmod 000 "$A2/closed/__pycache__/in"
HOME="$Y" "$J" exclude "$Y/code/shut" >/dev/null; (cd "$A2/busy" && exec sleep 90) >/dev/null 2>&1 & inside=$!; disown "$inside"; sleep 0.5
last() { # AREA PATH: what "remove" says about it, past every scan. Not as an argument: a path in a command line is in use.
  HOME="$Y" AT="$1" WHAT="$2" /bin/bash -c '. "$1"; BOLD= OFF= DIM= YELLOW=; RUN=test; mkdir -p "$STATE"; workspace; load_excluded; look_who_works; NOW=$AT; : >"$TMP/each-$AT"; remove "$WHAT"' x "$T/library" 2>&1; }
refuses() { # AREA PATH REASON
  local said; said=$(last "$1" "$2"); kept "$2"; echo "$said" | grep -qF -- "$3" || { echo "FAIL, no last check \"$3\" for $2: $said"; bad=1; }; }
refuses python "$A2/busy/__pycache__" "changed or in use"
refuses python "$A2/new/__pycache__" "changed or in use"
refuses python "$A2/saved/__pycache__" "git cannot read the project"
refuses python "$A2/repo/__pycache__" "changed or in use"
refuses python "$A2/closed/__pycache__" "changed or in use"
refuses python "$A2/stuck/__pycache__" "could not remove all of it"
refuses python "$A2/__pycache__" "it is a link"
refuses python "$Y/plain/__pycache__" "git cannot read the project"
refuses python "$Y/code/away/p/__pycache__" "really lies outside your home folder"
refuses python "$Y/code/shut/x/__pycache__" "excluded"
refuses python "$A2/pkg" "not a place that python may clear"
refuses python "$A2/pkg/../pkg/__pycache__" "not a place that python may clear"
refuses updaters "$Y/Library/Caches/com.drata.agent.ShipIt" "belongs to a security tool"
refuses updaters "$Y/Library/Caches/new-updater" "changed since the scan"
last python "$A2/pkg/__pycache__" >/dev/null; gone "$A2/pkg/__pycache__"; last updaters "$Y/Library/Caches/good-updater" >/dev/null; gone "$Y/Library/Caches/good-updater"
kill "$inside"; chflags nouchg "$A2/stuck/__pycache__/f"; chmod 755 "$A2/closed/__pycache__/in"

# ---- git work in the folders of old Claude sessions: whatever may exist only there stays, and it says why
Z="$C/unsaved"; own="$T/own"; git clone -q "$T/origin.git" "$own" 2>/dev/null; mkdir -p "$Z"
for w in edits unpushed clean gitless late locked; do git -C "$own" worktree add -q "$Z/$w/scratchpad/wt" -b "session-$w"; done
echo mine >>"$Z/edits/scratchpad/wt/Cargo.toml"; git -C "$Z/unpushed/scratchpad/wt" commit -q --allow-empty -m "only here"; git -C "$own" worktree lock "$Z/locked/scratchpad/wt"
git clone -q "$T/origin.git" "$Z/clone/a/b/repo" 2>/dev/null; git clone -q "$T/origin.git" "$Z/hidden/.x/.y/repo" 2>/dev/null; git clone -q "$T/origin.git" "$Z/itself" 2>/dev/null
git init -q --bare "$Z/bare/store"; git init -q --bare "$Z/damaged/store"; rm "$Z/damaged/store/HEAD"
# A checkout whose repository is gone, and a .git file that belongs to no extra checkout.
echo "gitdir: $T/nowhere/.git/worktrees/wt" >"$Z/gitless/scratchpad/wt/.git"; git init -q --separate-git-dir "$T/apart-git" "$Z/separate/repo"
mkdir -p "$Z/plain/scratchpad/objects" "$Z/plain/.hidden"; echo notes >"$Z/plain/scratchpad/HEAD.txt"
old() { find "$@" -exec touch -h -t 202001010000 {} +; }; old "$Z" "$own" "$T/apart-git"
"$J" list agent-temp >"$T/sessions" 2>&1; "$J" clean --dry-run agent-temp >"$T/sessions-dry" 2>&1; "$J" list agents >"$T/sessions-group" 2>&1
for file in sessions sessions-dry sessions-group; do
  while IFS='|' read -r name reason; do
    sed -n '/^These stay/,$p' "$T/$file" | grep -F -- "$reason" | grep -q "/unsaved/$name\$" || { echo "FAIL, $file does not say why $name stays: $reason"; bad=1; }
    sed '/^These stay/,$d' "$T/$file" | grep -q "/unsaved/$name\$" && { echo "FAIL, $file offers $name"; bad=1; }
  done <<END
edits|holds a checkout with uncommitted changes: scratchpad/wt
unpushed|holds a checkout with commits that are only on this Mac: 1: scratchpad/wt
locked|holds a checkout locked: scratchpad/wt
gitless|holds a checkout that git cannot read: scratchpad/wt
clone|holds a git repository: a/b/repo
hidden|holds a git repository: .x/.y/repo
itself|holds a git repository: the folder itself
bare|holds a git repository: store
damaged|holds a git repository: store
separate|holds a git repository: repo
END
  for name in clean plain late; do sed '/^These stay/,$d' "$T/$file" | grep -q "/unsaved/$name\$" || { echo "FAIL, $file does not offer $name"; bad=1; }; done
done
# Work that appears while the question waits, with an old date so that only git can tell.
{ until grep -q "Clear agent-temp" "$T/wait3" 2>/dev/null; do sleep 0.2; done; echo mine >>"$Z/late/scratchpad/wt/Cargo.toml"; old "$Z/late"; printf 'y\ny\n'; } | "$J" clean agent-temp >"$T/wait3" 2>&1
grep -q "skipped, changed since the scan: $Z/late" "$T/wait3" || { echo "FAIL, does not say that late was skipped"; cat "$T/wait3"; bad=1; }
for name in edits unpushed locked gitless late; do kept "$Z/$name/scratchpad/wt/Cargo.toml"; done
kept "$Z/clone/a/b/repo/.git"; kept "$Z/hidden/.x/.y/repo/.git"; kept "$Z/itself/.git"; kept "$Z/bare/store/HEAD"; kept "$Z/damaged/store/objects"; kept "$Z/separate/repo/.git"
gone "$Z/clean"; gone "$Z/plain"; git -C "$own" rev-parse -q --verify session-clean >/dev/null || { echo "FAIL, branch of a session lost"; bad=1; }
# The last look, past every scan; and a folder that cannot be searched.
refuses agent-temp "$Z/edits" "holds a checkout with uncommitted changes: scratchpad/wt"
refuses agent-temp "$Z/late" "holds a checkout with uncommitted changes: scratchpad/wt"
refuses agent-temp "$Z/unpushed" "holds a checkout with commits that are only on this Mac: 1"
refuses agent-temp "$Z/clone" "holds a git repository: a/b/repo"
refuses agent-temp "$Z/bare" "holds a git repository: store"
mkdir -p "$Z/shut/in"; chmod 000 "$Z/shut/in"
HOME="$Y" /bin/bash -c '. "$1"; workspace; session_verdict "$2"' x "$T/library" "$Z/shut" 2>&1 | grep -qx "could not be searched in full" || { echo "FAIL, a folder that cannot be searched may go"; bad=1; }; chmod 755 "$Z/shut/in"

# ---- a folder named venv: only a virtual environment, and by the rules for .venv
P="$T/environments"; for name in real fake nolock saved inner recent; do
  git clone -q "$T/origin.git" "$P/code/$name" 2>/dev/null; echo venv >>"$P/code/$name/.git/info/exclude"; mkdir -p "$P/code/$name/venv/lib/a/__pycache__" "$P/code/$name/venv/lib/a/node_modules"
  [ "$name" = fake ] || touch "$P/code/$name/venv/pyvenv.cfg"; done
git -C "$P/code/nolock" rm -q uv.lock; git -C "$P/code/nolock" commit -qm "no lock"; git -C "$P/code/saved" add -f venv/pyvenv.cfg; git -C "$P/code/saved" commit -qm saved; git init -q "$P/code/inner/venv/src/mine"
git -C "$P/code/fake" worktree add -q "$P/code/extra" -b extra-env; mkdir -p "$P/code/extra/venv"; touch "$P/code/extra/venv/pyvenv.cfg"
old "$P"; touch "$P/code/recent/venv/lib/new.py"
HOME="$P" "$J" clean --yes python >/dev/null 2>&1; kept "$P/code/real/venv/lib/a/__pycache__"
HOME="$P" "$J" list idle-packages >"$T/envs" 2>&1; grep -q '~/code/real/venv$' "$T/envs" || { echo "FAIL, venv is not offered:"; cat "$T/envs"; bad=1; }
grep -qE '(nolock|saved|inner|recent|extra|real)/venv/|(fake|nolock|saved|inner|recent|extra)/venv$' "$T/envs" && { echo "FAIL, offers a venv that must stay:"; cat "$T/envs"; bad=1; }
HOME="$P" "$J" clean --yes idle-packages worktree-packages >/dev/null 2>&1; gone "$P/code/real/venv"; kept "$P/code/real/Cargo.toml"
for name in fake nolock saved inner recent extra; do kept "$P/code/$name/venv"; done

# ---- old usage reports of Claude Code go; the copies of chats that a plugin makes are shown, and nothing can clear them
H="$T/plugin"; R="$H/.config/superpowers/conversation-archive"; mkdir -p "$H/.claude/telemetry" "$R/p" "$H/Library/Caches"; touch "$H/.claude/telemetry/old.json" "$H/.claude/telemetry/new.json"
git init -q "$R/p"; echo target >"$R/p/.gitignore"; mkdir -p "$R/p/target/debug"; touch "$R/p/Cargo.toml" "$R/p/target/debug/a.d"; mkfile 3m "$R/p/chat.jsonl"; old "$H"; touch "$H/.claude/telemetry/new.json"
HOME="$H" "$J" scan >"$T/copies" 2>/dev/null; grep -qE '^  ◆ chat-copies +[3-4] MB   copies of your chats by the Episodic Memory plugin' "$T/copies" || { echo "FAIL, does not show the copies of chats"; bad=1; }
[ "$(grep -c 'chat-copies' "$T/copies")" = 1 ] && grep -qE '^  Total +- +< 2\.5 GB +< 8\.7 GB$' "$T/copies" || { echo "FAIL, the copies of chats count as something to clear:"; tail -4 "$T/copies"; bad=1; }
all=$("$J" help areas | awk '/^  [•◦]/ {print $2}'); HOME="$H" JANITOR_ROOTS="$R" "$J" clean --yes $all >/dev/null 2>&1; kept "$R/p/chat.jsonl"; kept "$R/p/target/debug/a.d"
gone "$H/.claude/telemetry/old.json"; kept "$H/.claude/telemetry/new.json"
mv "$R" "$T/moved"; HOME="$H" "$J" scan 2>/dev/null | grep -q chat-copies && { echo "FAIL, shows copies of chats that are not there"; bad=1; }

# Names that mean something to a shell are only names.
for name in "a b" "it's" '$(touch started)' '*' '[a]' '-rf' '`id`' 'x;y'; do mkdir -p "$A2/odd/$name/__pycache__"; done; mkdir -p "$A2/odd/a"; touch "$A2/odd/a/keep"; mkdir -p "$A2/odd/line${nl}break/__pycache__"; find "$A2/odd" -exec touch -h -t 202001010000 {} +
HOME="$Y" "$J" clean --yes python >/dev/null; for name in "a b" "it's" '$(touch started)' '*' '[a]' '-rf' '`id`' 'x;y'; do gone "$A2/odd/$name/__pycache__"; done; kept "$A2/odd/a/keep"; kept "$A2/odd/line${nl}break/__pycache__"

# When it cannot see what runs, it deletes nothing at all.
mkdir -p "$A2/pkg/__pycache__"; touch -t 202001010000 "$A2/pkg/__pycache__"
for broken in 'lsof() { return 1; }' 'ps() { return 1; }'; do patched "$broken" >"$T/broken"; chmod +x "$T/broken"
  HOME="$Y" "$T/broken" clean --yes python >"$T/said" 2>&1; [ $? = 1 ] && grep -q "so I stop here" "$T/said" || { echo "FAIL, goes on although it cannot see what runs: $broken"; bad=1; }; kept "$A2/pkg/__pycache__"; done

# Every editor, browser and app: open, its caches stay; closed, they go. Only made-up apps count here, not yours.
patched "ps() { /bin/ps \"\$@\" | /usr/bin/grep -F '$T'; }" >"$T/apart"; chmod +x "$T/apart"
while IFS='|' read -r area app support _ cache; do
  O="$T/apps-$area"; if [ -n "$support" ]; then where="$O/Library/Application Support/$support/GPUCache"; else where="$O/Library/Caches/$cache"; fi
  mkdir -p "$where"; touch "$where/x"; [ -z "$support" ] || { mkdir -p "$O/Library/Application Support/$support/User"; touch "$O/Library/Application Support/$support/User/settings.json"; }
  (cd "$T" && exec -a "$T/${app%%;*}.app/Contents/MacOS/x" sleep 60) >/dev/null 2>&1 & open=$!; disown "$open"; sleep 0.3
  HOME="$O" "$T/apart" clean --yes "$area" >"$T/said" 2>&1; kept "$where/x"; grep -q "quit ${app%%;*} first" "$T/said" || { echo "FAIL, does not say that ${app%%;*} is open"; bad=1; }
  kill "$open"; sleep 0.3; HOME="$O" "$T/apart" clean --yes "$area" >/dev/null 2>&1; gone "$where"; [ -z "$support" ] || kept "$O/Library/Application Support/$support/User/settings.json"
done < <(sed -n '/^EDITORS="/,/"$/p' "$J" | sed 's/^EDITORS="//; s/"$//')
O="$T/apps-cursor"; mkdir -p "$O/Library/Application Support/Cursor/snapshots/a"; HOME="$O" "$T/apart" clean --yes ides >/dev/null 2>&1; kept "$O/Library/Application Support/Cursor/snapshots/a"; HOME="$O" "$T/apart" clean --yes cursor-history >/dev/null 2>&1; gone "$O/Library/Application Support/Cursor/snapshots"

# Docker's build cache goes with its group, images do not; git has the last word on a checkout.
truncate -s 0 "$T/calls"; "$J" clean --yes containers >/dev/null; grep -q "docker builder prune -f" "$T/calls" && ! grep -q "docker image prune" "$T/calls" || { echo "FAIL, wrong part of Docker cleared"; bad=1; }
git -C "$A2" worktree add -q "$Y/code/extra" -b extra; find "$Y/code/extra" "$A2/.git/worktrees" -exec touch -h -t 202001010000 {} +; chflags uchg "$Y/code/extra/Cargo.toml"
HOME="$Y" "$J" clean --yes worktrees >"$T/said" 2>&1; kept "$Y/code/extra/Cargo.toml"; grep -q "git refused" "$T/said" || { echo "FAIL, does not say that git refused"; cat "$T/said"; bad=1; }; chflags nouchg "$Y/code/extra/Cargo.toml"

# Stopped in the middle of many: the rest stays, nothing goes on in the background.
for i in $(seq 60); do mkdir -p "$A2/s$i/__pycache__"; done; find "$A2" -path '*/s*/__pycache__' -exec touch -t 202001010000 {} +
patched 'rm() { case "$*" in *__pycache__*) sleep 1 ;; esac; /bin/rm "$@"; }' >"$T/slowly"; chmod +x "$T/slowly"
HOME="$Y" perl -e 'setpgrp; $SIG{INT} = "DEFAULT"; exec @ARGV' "$T/slowly" clean --yes python >"$T/said" 2>&1 & run=$!
for i in $(seq 150); do [ "$(ls -d "$A2"/s*/__pycache__ 2>/dev/null | wc -l)" -ge 60 ] || break; sleep 0.1; done; kill -INT -"$run"; wait "$run"; [ $? = 130 ] || { echo "FAIL, no exit code 130 when many are cleared"; bad=1; }
left=$(ls -d "$A2"/s*/__pycache__ | wc -l); [ "$left" -gt 20 ] || { echo "FAIL, went on after Ctrl-C, $left left"; bad=1; }; sleep 2; [ "$(ls -d "$A2"/s*/__pycache__ | wc -l)" = "$left" ] || { echo "FAIL, still clearing after Ctrl-C"; bad=1; }

# ---- likely duplicates: same name and size, in different places; only shown
U="$HOME/Movies/d"; mkdir -p "$U/a" "$U/b" "$U/c" "$D/private/d"
mkfile 3m "$U/a/twin model.bin" "$U/b/twin model.bin" "$U/a/other.bin" "$U/a/linked.bin" "$D/private/d/twin model.bin"; mkfile 4m "$U/b/other.bin"; ln "$U/a/linked.bin" "$U/b/linked.bin"; ln -s "$U/a/other.bin" "$U/c/other.bin"
JANITOR_BIG_MB=2 "$J" list duplicates >"$T/twins"
[ "$(grep -c '◆' "$T/twins")" = 1 ] && grep -q '◆ 2 copies .* twin model.bin$' "$T/twins" && grep -q 'Movies/d/b/twin model.bin$' "$T/twins" || { echo "FAIL, wrong duplicates:"; cat "$T/twins"; bad=1; }
grep -q private "$T/twins" && { echo "FAIL, duplicates in an excluded folder"; bad=1; }
JANITOR_BIG_MB=2 "$J" scan 2>/dev/null >"$T/scan4"; grep -q "^Likely duplicates  *4 MB" "$T/scan4" || { echo "FAIL, the scan shows no duplicates"; bad=1; }
"$J" clean --yes duplicates >/dev/null 2>&1; [ $? = 2 ] || { echo "FAIL, clean takes duplicates"; bad=1; }; kept "$U/a/twin model.bin"; kept "$U/b/twin model.bin"

# ---- the broom: only on a screen
"$J" help | grep -q "🧹" && { echo "FAIL, a broom in a file"; bad=1; }
grep -q "🧹" "$T/scan" && { echo "FAIL, a broom in a file"; bad=1; }
"$J" --version | grep -qx "janitor [0-9.]*" || { echo "FAIL, --version"; bad=1; }
grep -q "🧹" "$HOME/.local/state/janitor/audit.tsv" && { echo "FAIL, a broom in the log"; bad=1; }
mkdir "$T/tmp"
screen() { env -u NO_COLOR TERM=xterm-256color TMPDIR="$T/tmp" "$@"; }
screen script -q /dev/null "$J" list xcode </dev/null >"$T/broom"; screen NO_COLOR=1 script -q /dev/null "$J" list xcode </dev/null >"$T/no-broom"
screen TERM=dumb script -q /dev/null "$J" list xcode </dev/null >"$T/dumb"; "$J" list xcode >"$T/piped" 2>&1
grep -q "🧹 · · · · ·  Scanning" "$T/broom" || { echo "FAIL, no broom while it scans"; bad=1; }
[ "$(grep -o "$esc\[?25l" "$T/broom" | wc -l)" = "$(grep -o "$esc\[?25h" "$T/broom" | wc -l)" ] || { echo "FAIL, the cursor stays hidden"; bad=1; }
for file in no-broom dumb; do
  grep -q "🧹" "$T/$file" && { echo "FAIL, an animation in $file"; bad=1; }
  [ "$(grep -o Scanning "$T/$file" | wc -l | tr -d ' ')" = 1 ] || { echo "FAIL, not one plain line in $file"; bad=1; }
done
grep -q "$esc\|Scanning" "$T/piped" && { echo "FAIL, the waiting line went into a file"; bad=1; }
# Ctrl-C in the middle: the exit code, the cursor, and nothing left behind.
# When this test runs in the background, Ctrl-C is ignored, so perl sets that back.
# A tool that takes long, so that the scan cannot be over before the key is pressed.
mkdir "$T/long"; printf '#!/bin/bash\nexec sleep 30\n' >"$T/long/docker"; chmod +x "$T/long/docker"
{ for i in $(seq 100); do ! grep -q Scanning "$T/stopped" 2>/dev/null || break; sleep 0.1; done; sleep 0.5; printf '\003'; sleep 4; } | screen PATH="$T/long:$PATH" perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV' script -q /dev/null "$J" scan >"$T/stopped"; status=${PIPESTATUS[1]}
[ "$status" = 130 ] || { echo "FAIL, exit code $status after Ctrl-C"; bad=1; }
tr -d '\r' <"$T/stopped" | grep -q "Stopped. Nothing was deleted" || { echo "FAIL, does not say that it stopped"; bad=1; }
# Shown again after it was hidden for the last time. More can follow: where SIGPIPE is ignored, tools complain when they are stopped.
perl -0777 -ne 'exit !(rindex($_, "\e[?25h") > rindex($_, "\e[?25l"))' "$T/stopped" \
  || { echo "FAIL, the cursor stays hidden after Ctrl-C:"; tail -c 1500 "$T/stopped" | cat -v; bad=1; }
[ -z "$(ls "$T/tmp")" ] || { echo "FAIL, left behind: $(ls "$T/tmp")"; bad=1; }
ps -axo command= | grep -F "$J scan" | grep -v grep && { echo "FAIL, still running after Ctrl-C"; bad=1; }
[ "$bad" = 0 ] && echo "all checks passed"
exit "$bad"
