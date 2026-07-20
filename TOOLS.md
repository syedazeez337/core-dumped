# Toolchain checklist

Two supported platforms, no WSL. Every exercise in this book runs on both.

Check each box as you install. Tier 1 is required before chapter 2. Tier 2 is
required before chapter 6. Tier 3 is optional.

## The pairing table

Read this first. It is the argument that the course works on Windows.

| Job | Linux | Windows |
| --- | --- | --- |
| Interactive debugger | GDB | GDB (MinGW binaries), WinDbg (PDB binaries) |
| Record and replay | rr | WinDbg Time Travel Debugging |
| Memory errors, no rebuild | Valgrind Memcheck | Dr. Memory |
| ASan, UBSan | GCC or Clang, built in | MSYS2 CLANG64 compiler-rt |
| TSan, data races | GCC or Clang, Helgrind | **nothing. see below** |
| LSan, leaks | built in, or Valgrind | Dr. Memory |
| MSan, uninitialized reads | Clang, or Valgrind | Dr. Memory |
| Heap profiling | heaptrack | Dr. Memory, UMDH |
| Crash capture | core dumps, coredumpctl | WER LocalDumps, ProcDump |
| Heap corruption checks | Valgrind, ASan | Application Verifier, PageHeap |
| Sampling profiler | perf | Windows Performance Toolkit (WPR/WPA) |
| Shared library inspection | ldd, objdump, nm | Dependencies, llvm-objdump, llvm-nm |
| Static analysis | clang-tidy, cppcheck, -fanalyzer | clang-tidy, cppcheck, -fanalyzer |
| Benchmarking | hyperfine | hyperfine |
| Coverage-guided fuzzing | libFuzzer, AFL++ | libFuzzer via clang, WinAFL |

Jobs with no equal Windows answer, stated plainly rather than papered over:

- **Data races. There is no detector on native Windows.** Tested and
  confirmed, not inferred. CLANG64's driver refuses the flag outright:
  `clang++: error: unsupported option '-fsanitize=thread' for target
  'x86_64-w64-windows-gnu'`. Same refusal for `-fsanitize=leak` and
  `-fsanitize=memory`. MSVC has never shipped TSan. Helgrind is Linux only.
  Intel Inspector was discontinued in January 2025. Chapter 7 therefore
  teaches race detection on Linux and race *reasoning* on Windows, and says
  so in the chapter opening.
- **rr against TTD.** TTD records and replays and steps backward, so it does
  the same job. It costs 10x to 20x runtime overhead and multi-gigabyte
  traces, and it needs administrator rights. rr costs about 1.2x.
- **AFL++.** Windows support is partial. Use libFuzzer or WinAFL instead.

This is why Dr. Memory is not optional on Windows. With LSan and MSan both
unavailable, it is the only tool that finds leaks and uninitialized reads.

## Windows

### The critical fact about sanitizers

Your MinGW-w64 GCC 16.1.0 **cannot run any sanitizer**. GCC's libsanitizer has
never been ported to the MinGW target, so `-fsanitize=address` fails at link
time with `cannot find -lasan`. UBSan fails the same way. This is upstream, not
a packaging problem, and it will not be fixed by reinstalling.

MSYS2's CLANG64 environment solves half of it. That environment ships Clang
22.1.8, LLD, and `compiler-rt`, and gives working **ASan and UBSan** against
MinGW-ABI binaries. Verified on this machine: both produce symbolized stack
traces with file and line.

It does **not** give TSan, LSan, or MSan. Those are not missing files, they
are refused by the driver for the `x86_64-w64-windows-gnu` target. No install
fixes that. Dr. Memory covers leaks and uninitialized reads instead. Nothing
covers data races.

You therefore run two Windows toolchains side by side:

- **UCRT64 GCC 16.1** for C++26 language exercises. It has the widest C++26
  coverage of any compiler shipping today.
- **CLANG64** for every sanitizer exercise.

The exercises declare which one they need.

### Tier 1, required

- [x] **MSYS2** — installed 2026-07-20, version 20260611, at `C:\msys64`.
      `winget install --id MSYS2.MSYS2 -e`
- [x] **CLANG64 toolchain with ASan and UBSan** — installed and verified.
      ```
      pacman -Syu
      pacman -S mingw-w64-clang-x86_64-toolchain mingw-w64-clang-x86_64-compiler-rt
      ```
      Gives Clang 22.1.8, lldb, lld, clang-tidy, clang-format, scan-build,
      and the llvm-* binutils. Costs 8.9 GB.
      Run exercises from `C:\msys64\clang64.exe`, or set `MSYSTEM=CLANG64`.
      `libclang_rt.asan_dynamic-x86_64.dll` must be on PATH at run time;
      `/clang64/bin` provides it.
- [ ] **GCC 16.1 UCRT64** — already installed. Confirm with `g++ --version`.
- [ ] **Clang 22.1.5** — already installed, standalone LLVM.
      If missing: `winget install --id LLVM.LLVM -e`
- [ ] **GDB 17.1** — already installed. Debugs the GCC and CLANG64 binaries.
- [ ] **CMake 4.3.2** — already installed.
- [ ] **Ninja** — `winget install --id Ninja-build.Ninja -e`
- [ ] **Git** — already installed, 2.55.0.

### Tier 2, required before chapter 6

- [ ] **Dr. Memory** — the Valgrind Memcheck equivalent. Detects uninitialized
      reads, heap overflow, use-after-free, double free, and Windows handle and
      GDI leaks. Needs no recompilation.
      `choco install drmemory.install`
      or the MSI from `github.com/DynamoRIO/drmemory/releases` (2.6.0).
      It reads DWARF straight out of the PE file, so it works on MinGW GCC
      binaries with no conversion step. This is the single best tool on the
      Windows list.
- [ ] **WinDbg** — the unified version, not the classic one bundled with the
      SDK. Only this one has Time Travel Debugging.
      `winget install --id Microsoft.WinDbg`
      Run it as administrator. TTD requires it.
- [ ] **ProcDump** — capture a dump on crash, hang, or CPU spike.
      `winget install --id Microsoft.Sysinternals.Suite`
- [ ] **WER LocalDumps** — registry only, no install. Set:
      `HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps`
      with `DumpFolder`, `DumpCount`, and `DumpType` set to 2 for full dumps.
      Chapter 2 walks through this.

### The DWARF and PDB problem

WinDbg reads PDB. GCC emits DWARF. WinDbg cannot debug a MinGW GCC binary.

The book handles this by never asking you to. GDB owns the GCC binaries,
WinDbg owns the PDB binaries. Where a chapter needs TTD, it builds with:

```
clang -gcodeview -fuse-ld=lld prog.cpp -o prog.exe -Wl,/pdb:prog.pdb
```

This keeps the MinGW ABI while emitting a real PDB. The tradeoff is that GDB
cannot read that PDB, so you pick one debugger per build. `cv2pdb` can convert
DWARF to PDB after the fact if you prefer, but it needs `.symopt+0x40` in
WinDbg to bypass the signature check.

### Tier 3, optional

- [ ] **Application Verifier** — heap corruption, handle misuse, lock misuse.
      Ships inside the Windows SDK installer, GUI is `appverif.exe`.
- [ ] **gflags PageHeap** — ships with WinDbg.
      `gflags /p /enable myapp.exe /full`
- [ ] **Windows Performance Toolkit** — the `perf` equivalent. Inside the
      Windows ADK, check the Windows Performance Toolkit box during setup.
- [ ] **cppcheck** — `winget install -e --id Cppcheck.Cppcheck`
- [ ] **hyperfine** — `winget install sharkdp.hyperfine`
- [ ] **Dependencies** — the maintained Dependency Walker replacement.
      `winget install -e --id lucasg.Dependencies`
      If the hash check fails, take the zip from the GitHub release instead.
- [ ] **clang-tidy** — comes with the LLVM install above.
- [ ] **WinAFL** — only for the fuzzing chapter. DynamoRIO based.

### Not installed, and why

- **MSVC and Visual Studio Build Tools.** Optional throughout. MSVC has no
  `/std:c++26` flag, so it cannot compile the C++26 chapters at all, and it
  ships ASan but no UBSan and no TSan. The Windows chapter covers it as a
  subject. Nothing else depends on it.
- **`dumpbin`, `_CrtDumpMemoryLeaks`, `/analyze`.** All MSVC only. The book
  uses `llvm-objdump`, `llvm-nm`, Dr. Memory, and clang-tidy instead.
- **Intel Inspector.** Discontinued. Community support ended January 2025.

## Linux

### Ubuntu 24.04

- [ ] Base tools:
      `sudo apt install build-essential gdb lldb clang clang-tidy cppcheck valgrind heaptrack libdebuginfod-dev hyperfine`
- [ ] **GCC 15 or 16** — not in the default repos. Needs the toolchain PPA:
      ```
      sudo add-apt-repository ppa:ubuntu-toolchain-r/test -y
      sudo apt update && sudo apt install gcc-16 g++-16
      ```
      Noble defaults to GCC 13, which is too old for the C++26 chapters.
- [ ] **rr** — not in the default repos. Take the upstream deb:
      ```
      curl -LO https://github.com/rr-debugger/rr/releases/download/5.9.0/rr-5.9.0-Linux-$(uname -m).deb
      sudo dpkg -i rr-5.9.0-Linux-$(uname -m).deb
      ```
- [ ] **perf** — `sudo apt install linux-tools-common linux-tools-$(uname -r)`
- [ ] Newer Clang than noble ships, if wanted, from `apt.llvm.org`.

### Fedora 42 or newer

Fedora is the smoother path. Fedora 42 ships GCC 15.0.1 in the base repos, so
there is no PPA step.

- [ ] Base tools:
      `sudo dnf install gcc gcc-c++ clang clang-tools-extra lldb gdb valgrind heaptrack cppcheck elfutils-debuginfod-client hyperfine perf`
- [ ] **rr** — check `dnf search rr` first. If absent, build from source or
      take a COPR. Unconfirmed as of this writing.

## Build layer

One `CMakePresets.json` drives every environment. Sanitizer flags live in
`cmake/Sanitizers.cmake` behind a compiler check, never in `CMakeLists.txt`:

```cmake
option(ENABLE_ASAN "Enable AddressSanitizer" OFF)
option(ENABLE_UBSAN "Enable UndefinedBehaviorSanitizer" OFF)

if(ENABLE_ASAN)
  if(MSVC)
    add_compile_options(/fsanitize=address /Zi)
  else()
    add_compile_options(-fsanitize=address -fno-omit-frame-pointer -g)
    add_link_options(-fsanitize=address)
  endif()
endif()

if(ENABLE_UBSAN AND NOT MSVC)   # MSVC has no UBSan
  add_compile_options(-fsanitize=undefined)
  add_link_options(-fsanitize=undefined)
endif()
```

Presets to define:

| Preset | Compiler | Purpose |
| --- | --- | --- |
| `win-gcc` | UCRT64 GCC 16.1 | C++26 language exercises |
| `win-clang-asan` | CLANG64 Clang | sanitizer exercises |
| `win-clang-pdb` | Clang with `-gcodeview -fuse-ld=lld` | WinDbg and TTD exercises |
| `linux-gcc` | GCC 16 | C++26 language exercises |
| `linux-clang-asan` | Clang | sanitizer exercises |

Every exercise names the preset it needs in its README.

## Verify the install

Chapter 0 ships `check-tools.sh` and `check-tools.ps1`. Each prints a table of
what it found, what version, and which chapters are blocked by anything
missing. Run it before starting.

## Verified on this machine, 2026-07-20

Test programs and their output live in `C:\msys64\tmp\sanchk2`.

| Check | Result |
| --- | --- |
| `clang++ -std=c++26` in CLANG64 | compiles |
| ASan, heap-buffer-overflow | detected, `heap.cpp:4:10`, full stack |
| ASan, heap-use-after-free | detected, `uaf.cpp:5:20`, full stack |
| UBSan, signed overflow | detected, `ovf.cpp:4:7` |
| TSan | driver refuses the target |
| LSan | driver refuses the target |
| MSan | driver refuses the target |
| GCC 16.1 any sanitizer | `cannot find -lasan` / `-lubsan` |

## Open items

1. Is `rr` in Fedora's repos, or does it need a COPR?
2. Does TTD record native ARM64 processes, or only x64? Only matters if the
   book targets ARM64 Windows.
3. Does Dr. Memory's uninitialized-read detection hold up against MinGW GCC
   binaries in practice? It is now load-bearing for chapters 5 and 6 on
   Windows, so test it before writing those.
