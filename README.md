# Core Dumped

**Learn Modern C++ by Debugging It**

Status: planning. No chapters written yet. The curriculum, the toolchain
research, and a tested audit of what actually works on Linux and Windows are
in place.

## What this is

A workbook. Every topic opens with a program that is already broken. You run
it, watch it fail, and hunt the cause with a named tool. The prose arrives
afterward, as the written solution.

Each exercise ships as a directory:

```
NN-short-name/
  README.md      the symptom, no diagnosis
  broken.cpp     the program under test
  CMakeLists.txt built with the flags the exercise needs
  check.sh       reproduces the failure, exits non-zero
  HINTS.md       three hints, each revealing more
  SOLUTION.md    the narrated hunt, then the fix
  fixed.cpp      the repaired program
```

Stop at `README.md` and work it alone, or read `SOLUTION.md` as a case study.

## Standard and platforms

Targets C++26, ISO/IEC 14882:2026. WG21 finished technical work in March 2026.

Runs on Linux and native Windows. No WSL. Each exercise names the CMake preset
it needs, and states which tools it depends on.

Tool coverage is not identical across the two, and the book says where it
differs rather than pretending otherwise. One example, tested rather than
assumed: native Windows has no data-race detector. MinGW GCC ships no
sanitizers at all, MSYS2 CLANG64 refuses `-fsanitize=thread` for the
`x86_64-w64-windows-gnu` target, MSVC has never shipped ThreadSanitizer, and
Intel Inspector was discontinued in January 2025. So the concurrency chapter
teaches detection on Linux and reasoning on Windows.

See [TOOLS.md](./TOOLS.md) for the full pairing table and install checklist.

## Chapters

Tier 1 is the spine, Tier 2 extends it, Tier 3 ships last.

**Tier 1**: setup, methodology, reading a crash, gdb, sanitizers, lifetimes

**Tier 2**: undefined behaviour, concurrency, record and replay, build and
link, templates and constexpr

**Tier 3**: C++26 debugging features, performance, finding bugs first,
Windows internals

Full breakdown in [PLAN.md](./PLAN.md).

## Prior art

Modeled on [stas00/the-art-of-debugging](https://github.com/stas00/the-art-of-debugging)
for tone and layout. That repo is a book with demo programs. This one inverts
it: broken programs first, prose second.

## Contributing

Not yet. The format needs proving on the first two chapters before outside
exercises make sense.

## License

To be decided before the first chapter lands. The plan is CC BY-SA 4.0 for
prose and a permissive license for the code, stated per directory.
