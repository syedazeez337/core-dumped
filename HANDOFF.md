# Handoff to the Fedora session

Read this first, then `PLAN.md`, then `TOOLS.md`.

## What this repo is

*Core Dumped: Learn Modern C++ by Debugging It*. A workbook, not a book. Every
topic opens with a program that is already broken. The reader runs it, watches
it fail, and hunts the cause with a named tool. Prose comes after, as the
written solution.

Modeled on `github.com/stas00/the-art-of-debugging` for tone, chapter layout,
and the `SKILL.md` agent file. Not modeled on it for pedagogy: that repo is a
book with demo programs, this one inverts that.

Target standard: C++26, ISO/IEC 14882:2026. WG21 finished technical work in
March 2026.

## Working rules

`CLAUDE.md` in this repo governs all prose. Short words, active voice, no
achievement language, no em dashes, no emoji. Run the swap test on every
claim: if a competitor could paste the line unchanged, cut it or make it
specific.

One rule earned the hard way this session: **probe, do not predict.** A
research pass claimed MSYS2 CLANG64 ships five sanitizers. Testing showed it
ships two. Every tool claim in `TOOLS.md` that says "verified" was compiled
and run. Keep that standard on Fedora.

## Files present

| File | Contents |
| --- | --- |
| `PLAN.md` | 15 chapters in three tiers, exercise format, repo layout, open questions |
| `TOOLS.md` | Linux and Windows tool pairing table, install checklist, verification results |
| `STATUS-WINDOWS.md` | full audit of the Windows machine, with compile-test evidence |
| `CLAUDE.md` | prose rules |
| `.gitignore` | build output, dumps, traces, sanitizer artifacts |

Nothing is committed yet. No chapters written.

## Step 1: push from Windows

Not yet done. From `C:\Users\Azeez\cpplearning\core-dumped`:

```powershell
git init -b main
git add -A
git commit -m "Plan the repo: name, curriculum, verified toolchain audit"
gh repo create core-dumped --private --source=. --remote=origin --push
```

`gh` 2.83.1 is installed. Use `--public` instead of `--private` if you want it
open from the start. Decide the license split first, see open question 1 in
`PLAN.md`.

## Step 2: audit the Fedora machine

Do this before writing any setup script. The Windows audit found four things
that no amount of reading would have surfaced, so repeat the method.

```bash
# what is this machine
cat /etc/os-release
uname -srm
nproc && free -h

# compilers and debuggers
for t in gcc g++ clang clang++ gdb lldb cmake ninja make git \
         valgrind rr perf heaptrack hyperfine cppcheck clang-tidy \
         addr2line objdump nm readelf; do
  if command -v "$t" >/dev/null; then
    printf 'FOUND    %-12s %s\n' "$t" "$(command -v "$t")"
  else
    printf 'MISSING  %s\n' "$t"
  fi
done

# versions that matter
gcc --version | head -1
clang --version | head -1
gdb --version | head -1

# does the compiler do C++26
echo 'int main(){}' > /tmp/t.cpp && g++ -std=c++26 /tmp/t.cpp -o /tmp/t && echo "C++26 OK"

# what is actually in the repos, before assuming
dnf list --available rr heaptrack hyperfine valgrind cppcheck 2>/dev/null
dnf info rr 2>/dev/null || echo "rr not in base repos, needs COPR or source build"

# rr needs this at 1 or lower
cat /proc/sys/kernel/perf_event_paranoid
```

## Step 3: test the sanitizers, do not assume

The whole reason Fedora is the primary platform is that it gives what Windows
cannot. Prove it:

```bash
mkdir -p /tmp/sanchk && cd /tmp/sanchk

cat > race.cpp <<'EOF'
#include <thread>
#include <cstdio>
int g = 0;
int main() {
    std::thread a([]{ for (int i = 0; i < 100000; i++) g++; });
    std::thread b([]{ for (int i = 0; i < 100000; i++) g++; });
    a.join(); b.join();
    printf("%d\n", g);
}
EOF

cat > heap.cpp <<'EOF'
#include <cstdio>
int main() { int* p = new int[4]; p[7] = 1; printf("%d\n", p[7]); delete[] p; }
EOF

cat > leak.cpp <<'EOF'
int main() { new int[100]; }
EOF

g++ -std=c++26 -g -fsanitize=thread    race.cpp -o tsan && ./tsan
g++ -std=c++26 -g -fsanitize=address   heap.cpp -o asan && ./asan
g++ -std=c++26 -g -fsanitize=undefined heap.cpp -o ubsan && ./ubsan
g++ -std=c++26 -g -fsanitize=leak      leak.cpp -o lsan && ./lsan
clang++ -std=c++26 -g -fsanitize=memory heap.cpp -o msan && ./msan
valgrind --leak-check=full ./heap 2>&1 | tail -20
```

Record which pass. TSan passing on Fedora is what makes chapter 7 possible,
since native Windows cannot do it at all.

## Step 4: write `scripts/setup-fedora.sh`

Only after steps 2 and 3. Build it from what the probe actually returned, not
from what the package names ought to be. Then write the matching
`scripts/check-tools.sh` so a reader can verify their own machine.

## What is already settled, do not relitigate

- **Name**: `core-dumped`.
- **Platform**: Linux and native Windows, equal footing, no WSL. The user does
  not want WSL and will not use it.
- **Format**: broken program plus narrated solution. Directory per exercise
  with `README.md`, `broken.cpp`, `check.sh`, `HINTS.md`, `SOLUTION.md`,
  `fixed.cpp`.
- **No clutter**: the user tracks what is installed and why. Do not install
  tools without saying what they cost and what they unblock. An 8.9 GB install
  should be flagged as 8.9 GB before it runs, not after.

## Verified Windows findings, so you do not redo them

| Claim | Evidence |
| --- | --- |
| MinGW GCC 16.1 has no sanitizers | `ld.exe: cannot find -lasan`, same for `-lubsan` |
| Standalone LLVM cannot compile C++ | `fatal error: 'cstdio' file not found`, no libc++, no MSVC headers |
| MSYS2 CLANG64 gives ASan and UBSan | both detect and symbolize, file and line |
| CLANG64 gives no TSan, LSan, MSan | `unsupported option '-fsanitize=thread' for target 'x86_64-w64-windows-gnu'` |
| Native Windows has no race detector | MSVC never shipped TSan, Helgrind is Linux only, Intel Inspector discontinued January 2025 |
| WinDbg cannot read GCC DWARF | needs PDB, use `clang -gcodeview -fuse-ld=lld` or cv2pdb |

Consequence for the book: chapter 7 teaches race detection on Linux and race
reasoning on Windows, and says so in its opening paragraph.

## Windows machine state, for reference

Installed and working: GCC 16.1.0 UCRT, GDB 17.1, binutils 2.46, CMake 4.3.2,
Ninja 1.13.2, cppcheck 2.20.0, LLVM 22.1.5 standalone, MSYS2 20260611 at
`C:\msys64` with CLANG64 at 8.9 GB, ProcDump, Application Verifier, xperf.

Removed this session: Alire with GNAT 15.1.2 and gprbuild 25.0.1, 1.93 GB.

Still missing on Windows: WinDbg and TTD, Dr. Memory, hyperfine, vcpkg,
cv2pdb, Dependencies. Dr. Memory matters most, since it is the only tool that
finds leaks and uninitialized reads there.

Undecided: whether to remove standalone LLVM, 3.84 GB. CLANG64 supersedes it
at 22.1.8, but only inside the CLANG64 shell, not on the native PATH.

## Open questions carried forward

1. License split. CC BY-SA 4.0 for prose, MIT or Apache-2.0 for code.
2. Whether to defer the ebook build pipeline until Tier 1 chapters exist.
3. Exercise count. Four to six per chapter puts Tier 1 near 30 programs.
4. Two platforms means two transcripts per exercise wherever output differs.
   Budget for it.

## First milestone

Ship `00-setup` and `01-methodology` complete, plus two exercises in
`02-reading-a-crash`. That proves the format end to end before scaling it.
