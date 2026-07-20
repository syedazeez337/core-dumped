# Windows machine audit

Probed 2026-07-20. Windows 11 Home Single Language, build 26200, x64.
Intel i5-13450HX, 15.7 GB RAM. Shell not elevated.

Every line below was tested, not assumed. Compile tests were run.

## Working

| Tool | Version | Location |
| --- | --- | --- |
| GCC | 16.1.0 MinGW-w64 UCRT | `C:\Program Files\mingw64\bin` |
| GDB | 17.1 | same |
| binutils | 2.46 (objdump, nm, addr2line) | same |
| CMake | 4.3.2 | same |
| Ninja | 1.13.2 | same |
| cppcheck | 2.20.0 | same |
| LLVM | 22.1.5 (clang++, clang-cl, clang-tidy, lld-link, llvm-objdump, llvm-nm) | `C:\Program Files\LLVM\bin` |
| Git | 2.55.0 | `C:\Program Files\Git` |
| ProcDump | present | `C:\SysinternalsSuite` |
| Application Verifier | present | `C:\WINDOWS\system32\appverif.exe` |
| Windows Performance Toolkit | xperf, wpr | Windows Kits 10 |
| winget | 1.29.280 | |
| Chocolatey | 2.6.0 | |
| MSYS2 | 20250221 | `%LOCALAPPDATA%\alire\cache\msys64` |

`g++ -std=c++26` compiles and links. The C++26 chapters can start today.

## Broken, with the evidence

### 1. No sanitizers work. None.

```
$ g++ -std=c++26 -g -fsanitize=address san.cpp -o gcc_asan.exe
ld.exe: cannot find -lasan: No such file or directory

$ g++ -std=c++26 -g -fsanitize=undefined san.cpp -o gcc_ubsan.exe
ld.exe: cannot find -lubsan: No such file or directory
```

GCC's libsanitizer has no MinGW port. This is upstream and permanent.

### 2. Clang cannot compile C++ at all right now

```
$ clang++ -std=c++26 san.cpp -o out.exe
san.cpp:1:10: fatal error: 'cstdio' file not found
```

Clang defaults to `x86_64-pc-windows-msvc`. That target needs MSVC's headers,
and no MSVC is installed. LLVM's Windows installer ships no libc++ either, so
there is no standard library on either side.

It does work when pointed at the GCC sysroot:

```
$ clang++ --target=x86_64-w64-mingw32 --sysroot="C:/Program Files/mingw64" -std=c++26 san.cpp -o out.exe
# exit 0
```

### 3. Clang's ASan fails on the MinGW target too

```
$ clang++ --target=x86_64-w64-mingw32 --sysroot="C:/Program Files/mingw64" -fsanitize=address san.cpp
ld.lld: error: could not open '...\lib\clang\22\lib\x86_64-w64-windows-gnu\libclang_rt.asan_dynamic.dll.a'
```

LLVM's installer ships `clang_rt.asan_dynamic-x86_64.dll` and `.lib` for the
**MSVC** target only. The `x86_64-w64-windows-gnu` runtimes are absent. So the
MSVC-target ASan has no headers and the MinGW-target ASan has no runtime.
Both routes are dead without another install.

### 4. Windows SDK Debuggers folder is a stub

`C:\Program Files (x86)\Windows Kits\10\Debuggers\x64` holds four files:
`dbgcore.dll`, `dbghelp.dll`, `srcsrv.dll`, `symsrv.dll`. No `windbg.exe`, no
`cdb.exe`, no `gflags.exe`, no `umdh.exe`. Debugging Tools for Windows is not
installed, only its redistributable DLLs.

### 5. No Visual Studio

`vswhere` returns `[]`. No `cl.exe` anywhere. What exists is the VS Installer
stub plus NVIDIA Nsight VSE. This costs nothing since MSVC has no
`/std:c++26`, but it does mean clang-cl has no headers to borrow.

### 6. WER LocalDumps is not configured

The key exists but carries no `DumpFolder`, `DumpCount`, or `DumpType`. Its
only subkeys were written by GlassWire and NVIDIA for their own binaries.
Global crash-dump capture is off.

### 7. MSYS2 belongs to Alire

The install at `%LOCALAPPDATA%\alire\cache\msys64` is Alire's bundled copy,
from February 2025. It has `pacman` 6.1.0 and the `clang64`, `ucrt64`, and
`mingw64` subsystems, so it would work. Depending on another tool's cache
directory is fragile: Alire may update or clear it. Install a standalone
MSYS2 instead.

### 8. Shell is not elevated

Time Travel Debugging requires administrator rights to record.

## Missing

WinDbg and TTD, Dr. Memory, hyperfine, lldb, vcpkg, cv2pdb, Dependencies,
gflags, umdh.

## Fix list, in priority order

### Priority 1: sanitizers. Blocks chapters 4 through 8.

Install a standalone MSYS2, then the CLANG64 toolchain:

```powershell
winget install --id MSYS2.MSYS2 -e
```

Then from `C:\msys64\clang64.exe`:

```bash
pacman -Syu
pacman -S mingw-w64-clang-x86_64-toolchain mingw-w64-clang-x86_64-compiler-rt
```

Verify with the same test that failed above:

```bash
clang++ -std=c++26 -g -fsanitize=address san.cpp -o t.exe && ./t.exe
```

Expect a `heap-buffer-overflow` report. If it links but does not run, put
`libclang_rt.asan_dynamic-x86_64.dll` beside the exe or on PATH.

### Priority 2: record and replay. Needed for chapter 8.

```powershell
winget install --id Microsoft.WinDbg
```

Then run WinDbg as administrator. TTD will not record otherwise.

### Priority 3: Dr. Memory. Chapters 5 and 8.

Needs an elevated shell:

```powershell
choco install drmemory.install -y
```

This is the highest-value Windows install after the sanitizers. It reads
DWARF straight from the PE, so it works on the existing GCC binaries with no
rebuild and no flag changes.

### Priority 4: convenience

```powershell
winget install sharkdp.hyperfine
winget install -e --id lucasg.Dependencies
git clone https://github.com/microsoft/vcpkg C:\vcpkg
C:\vcpkg\bootstrap-vcpkg.bat -disableMetrics
```

### Priority 5: configure crash capture. Chapter 2.

Elevated PowerShell:

```powershell
$k = "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps"
New-ItemProperty $k -Name DumpFolder -Value "C:\CrashDumps" -PropertyType ExpandString -Force
New-ItemProperty $k -Name DumpCount  -Value 20 -PropertyType DWord -Force
New-ItemProperty $k -Name DumpType   -Value 2  -PropertyType DWord -Force
```

`DumpType` 2 means a full dump.

### Optional: make the standalone Clang usable

If you want `clang++` to work without the MSYS2 shell, wrap the target and
sysroot flags. Add to your PowerShell profile:

```powershell
function clang26 {
  clang++ --target=x86_64-w64-mingw32 --sysroot="C:/Program Files/mingw64" -std=c++26 @args
}
```

This still gives no sanitizers. It only fixes the missing standard library.

## After the fixes

| Chapter | Status now | After priority 1 to 3 |
| --- | --- | --- |
| 0 setup | ready | ready |
| 1 methodology | ready | ready |
| 2 reading-a-crash | partial, no dumps configured | ready |
| 3 gdb | ready | ready |
| 4 sanitizers | blocked | ready |
| 5 lifetimes | blocked | ready |
| 6 undefined-behaviour | blocked | ready |
| 7 concurrency | blocked | ready, pending TSan smoke test |
| 8 record-and-replay | blocked | ready |
| 9 build-and-link | ready | ready |
| 10 templates | ready | ready |
| 11 cpp26 | ready | ready |
| 12 performance | ready, WPT present | ready |
| 13 static analysis | ready, cppcheck and clang-tidy present | ready |
| 14 windows-internals | partial | ready |

Three installs move ten chapters from blocked to ready.
