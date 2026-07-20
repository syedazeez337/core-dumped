# Core Dumped: build plan

Working title: *Core Dumped: Learn Modern C++ by Debugging It*

Status: planning. No content written yet.

## What this is

A workbook. Every topic starts with a program that is already broken. The
reader runs it, watches it fail, and hunts the cause with a named tool. Prose
arrives after the hunt, as the written solution.

This inverts the reference repo, stas00/the-art-of-debugging, which is a book
with a few demo programs attached. That repo stays the model for tone, chapter
layout, ebook build, and the `SKILL.md` agent file. It is not the model for
pedagogy.

Target standard: C++26, published as ISO/IEC 14882:2026. WG21 finished
technical work in March 2026. Exercises use `-std=c++26` where a feature has
landed and say so explicitly where it has not.

## Decisions made

**Name**: `core-dumped`. The line that opens every C++ debugging session.

**Format**: broken program, plus narrated solution. Each exercise ships:

```
NN-short-name/
  README.md      symptom only, no diagnosis
  broken.cpp     the program under test
  CMakeLists.txt build with the flags the exercise needs
  check.sh       reproduces the failure, exits non-zero
  HINTS.md       three hints, each revealing more
  SOLUTION.md    narrated hunt, terminal transcripts, then the fix
  fixed.cpp      the repaired program
```

The reader can stop at `README.md` and work alone, or read `SOLUTION.md` as a
case study. Both audiences get served by one directory.

**Platform**: Linux and native Windows, equal footing. No WSL anywhere. Every
exercise runs on both, and each one names the CMake preset it needs. See
`TOOLS.md` for the tool pairing table and the install checklist.

## Toolchain reality on this machine

Probed 2026-07-20:

| Tool | Version | Note |
| --- | --- | --- |
| GCC | 16.1.0 MinGW-w64 UCRT | widest C++26 coverage of any compiler |
| Clang | 22.1.5 | no reflection or contracts upstream |
| GDB | 17.1 | current |
| CMake | 4.3.2 | current |
| MSVC | absent | no `/std:c++26` flag exists anyway |

The blocker: MinGW GCC ships **no sanitizers at all**. Not ASan, not UBSan,
not TSan. GCC's libsanitizer was never ported to the MinGW target, so
`-fsanitize=address` fails at link with `cannot find -lasan`. Reinstalling
does not help.

MSYS2's CLANG64 environment fixes it. It ships Clang, LLD, and `compiler-rt`,
which gives working ASan, UBSan, TSan, LSan, and MSan against MinGW-ABI
binaries. That one install makes the Windows path work without WSL and without
MSVC.

Windows therefore runs two toolchains side by side:

1. **UCRT64 GCC 16.1** for the C++26 language exercises. Widest C++26 coverage
   of any shipping compiler.
2. **CLANG64** for every sanitizer exercise.

Plus Dr. Memory in place of Valgrind, and WinDbg Time Travel Debugging in
place of rr. Full checklist in `TOOLS.md`.

## Chapter list

Tier 1 is the spine. Tier 2 extends it. Tier 3 ships once the rest works.

### Tier 1

**0. setup** — WSL2, compilers, CMake presets, the container, how to run any
exercise. One command must reproduce every failure in the book.

**1. methodology** — the debug loop, shrinking to a minimal reproduction,
`git bisect`, changing one thing at a time, keeping an audit trail. Adapted
from Agans's nine rules and the reference repo's methodology chapter.

**2. reading-a-crash** — signals, core dumps, backtraces, symbols, debuginfod,
what `Segmentation fault` actually tells you. The chapter the repo is named
after.

**3. gdb** — breakpoints, watchpoints, TUI, STL pretty printers, `.gdbinit`
user commands, scripting, reverse execution.

**4. sanitizers** — ASan, UBSan, LSan, TSan, MSan. Real flags, real platform
limits: MSan is 64-bit Linux only, HWASan is AArch64 only. Wiring them into
CI.

**5. lifetimes** — dangling references, use-after-free, use-after-move,
iterator invalidation, coroutine frame lifetime. The largest bug family in
C++ and the one ASan catches best.

### Tier 2

**6. undefined-behaviour** — signed overflow, strict aliasing, alignment,
uninitialized reads. Ends on C++26 P2795 erroneous behaviour, which turns the
last of those from undefined into diagnosable.

**7. concurrency** — data races, deadlock, memory ordering, TSan against
Helgrind and DRD.

**8. record-and-replay** — Valgrind Memcheck, Helgrind, and DHAT on Linux,
Dr. Memory on Windows. Then deterministic replay and reverse execution over a
nondeterministic failure: rr on Linux, WinDbg TTD on Windows.

**9. build-and-link** — ODR violations, the static initialization order
fiasco, ABI mismatch, `nm`, `ldd`, `objdump`, undefined and duplicate symbols.
ASan's `detect_odr_violation` and `check_initialization_order` do real work
here.

**10. templates-and-constexpr** — reading a 200-line template error, concepts
diagnostics, `static_assert` with messages, Compiler Explorer as a debugger.

### Tier 3

**11. cpp26-debugging** — contracts (P2900), hardened standard library
(P3471), `<debugging>` and `std::is_debugger_present` (P2546), reflection for
diagnostics (P2996), `#embed`. Each exercise states which compiler ships the
feature today. Several need GCC 16 or a Clang fork.

**12. performance** — `perf`, heaptrack, hyperfine, Cachegrind. Debugging slow
rather than wrong.

**13. finding-bugs-first** — clang-tidy, GCC `-fanalyzer`, cppcheck, the
OpenSSF hardening flags, libFuzzer and AFL++, OSS-Fuzz.

**14. windows-internals** — the Windows-only material that has no Linux
counterpart: WER LocalDumps, ProcDump, Application Verifier, PageHeap,
`!analyze`, and the DWARF-to-PDB question. Optional MSVC section at the end.
Everything before this chapter already runs on Windows, so this is depth, not
a port.

## Repo layout

```
core-dumped/
  README.md            table of contents, what the book teaches
  CLAUDE.md            prose rules, already in place
  SKILL.md             agent-facing debugging skill, mirrors the reference repo
  LICENSE-CC-BY-SA     matches the reference repo's license
  TOOLS.md             per-platform install checklist, tool pairing table
  CMakePresets.json    one preset per environment
  cmake/Sanitizers.cmake
  check-tools.sh       Linux install verifier
  check-tools.ps1      Windows install verifier
  Makefile             html, pdf, epub, link check
  chapters-md.txt      chapter order for the ebook build
  build/               ebook tooling, ported from the reference repo
  00-setup/
  01-methodology/
  ...
  14-windows/
```

Each chapter directory holds a `README.md` and an `exercises/` subdirectory.

## Open questions

1. **License.** The reference repo is CC BY-SA 4.0. That fits prose. It fits
   code badly. Proposal: CC BY-SA 4.0 for the prose, MIT or Apache-2.0 for
   every `.cpp`, stated in the README.
2. **Ebook build.** Porting the reference repo's Prince and pandoc pipeline
   costs a day and only pays off once there are chapters. Proposal: defer to
   after Tier 1.
3. **Exercise count.** Roughly four to six per chapter puts Tier 1 at about
   thirty broken programs. Confirm that scale before writing.
4. **Verification.** Every transcript in `SOLUTION.md` should come from a real
   run, not from memory. Two platforms means two transcripts per exercise
   wherever the output differs. Budget for that.

## First milestone

Ship `00-setup` and `01-methodology` complete, plus two exercises in
`02-reading-a-crash`. That proves the format end to end before scaling it.
