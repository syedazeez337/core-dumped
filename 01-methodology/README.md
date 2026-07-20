# 1. Methodology

You already know how to debug badly. Everyone starts there: change a line,
rerun, change another line, rerun, until the symptom goes away. It works often
enough to feel like a method. It is not one, and it fails exactly when the bug
is worth the time.

This chapter replaces it with a loop you can name and repeat.

## Why this chapter exists

Debugging is rarely taught. Perscheid's survey of professional developers found
none of them had been trained in it. They picked it up by accident, which is
why two engineers of equal skill can differ tenfold at finding a bug.

The gap is teachable. Michaeli and Romeike ran a controlled classroom study in
2019: one group was taught an explicit systematic debugging process, the
control group was not. The taught group improved measurably in both debugging
performance and self-efficacy, and afterward needed less time to debug their
own programs. Practice alone did not produce that. Being handed a process did.

So this chapter hands you a process before it hands you a tool.

## The loop

Andreas Zeller calls it scientific debugging, because it is the scientific
method with the subject changed:

```
        Hypothesis
            |
        Prediction        "if this is the cause, then X will happen"
            |
        Experiment        the smallest change that tests the prediction
            |
        Observation       what actually happened
            |
        Conclusion        keep, refine, or discard the hypothesis
            |
        (repeat)
```

Every step matters, but one carries the weight: **prediction**. Say what you
expect to see *before* you run the experiment. If you skip it, any result
confirms whatever you already believed, and you will burn an hour proving
nothing.

The failure mode this prevents has a name. Novices tinker: they change code
speculatively, without a hypothesis, and read the outcome as luck rather than
evidence. Tinkering feels faster because it starts faster. It ends slower.

### What a hypothesis looks like

Not a hypothesis:

> Something is wrong with the config.

You cannot predict anything from that, so you cannot test it.

A hypothesis:

> `timeout_ms` is read before anything writes to it.

That predicts something specific: if I print `timeout_ms` immediately after the
struct is declared and again after `load_defaults` returns, the value will not
change. Now there is an experiment worth running.

## Worked example

Here is the loop against a real program. Build it yourself as you read.

```cpp
#include <cstdio>

struct Config {
    int retries;
    int timeout_ms;
};

void load_defaults(Config& c) {
    c.retries = 3;
}

int main() {
    Config c;
    load_defaults(c);
    printf("retries=%d timeout_ms=%d\n", c.retries, c.timeout_ms);
}
```

Run it on GCC 16.1 with C++26:

```
$ g++ -std=c++26 -O0 -Wall -Wextra config.cpp -o config
$ ./config
retries=3 timeout_ms=0
```

A zero timeout. Suppose the bug report says requests fail instantly. That is
consistent with a zero timeout, so the temptation is to jump straight to fixing
it: set a default, ship it, move on.

Stop and run the loop instead.

**Hypothesis.** `timeout_ms` is never assigned, so the printed 0 is not a value
anyone chose.

**Prediction.** If nothing writes to it, the value does not depend on
`load_defaults` at all. Compiling the same source under an older standard
should therefore produce something other than 0, because the old rules leave
the memory alone.

**Experiment.** One flag changes:

```
$ g++ -std=c++17 -O0 -Wall -Wextra config.cpp -o config17
$ ./config17
retries=3 timeout_ms=32758
```

**Observation.** 32758. Not a timeout anyone configured. It is whatever the
stack happened to hold.

**Conclusion.** Hypothesis holds. The field is read before it is written. The
0 under C++26 was never a default, it was a value the language handed you.

### Why this example and not a simpler one

Because the C++26 result is more dangerous than the C++17 one, and that
inverts what most people expect.

C++26 changed the rules here. Under P2795, reading an uninitialized automatic
variable is no longer undefined behaviour. It is **erroneous behaviour**: the
read produces a fixed, implementation-defined value, and implementations are
encouraged to diagnose it. GCC implements this by effectively zeroing such
variables under `-std=c++26`.

That is a real safety improvement. An attacker can no longer read whatever
your stack was holding. But look at what it did to the symptom:

| Standard | Output | How it reads |
| --- | --- | --- |
| C++17 | `timeout_ms=32758` | obviously garbage, obviously a bug |
| C++26 | `timeout_ms=0` | a plausible value, easy to accept |

The language made the program safer and the bug quieter. 32758 makes you
suspicious. 0 makes you think someone chose it.

**The lesson generalizes past this feature.** A plausible value is not a
correct one. When output looks reasonable, that is not evidence the code is
right, it is only evidence the value is in range. Ask where a value came from,
not whether it looks sensible.

### One warning about compiler warnings

In this program GCC catches it:

```
warning: 'c.Config::timeout_ms' is used uninitialized [-Wuninitialized]
```

Turn on `-Wall -Wextra` and read what falls out, always. But do not build your
method on it. `-Wuninitialized` works by looking through the code it can see.
Move `load_defaults` into a separate translation unit, put it behind a virtual
call, or hand the struct to a library, and the warning disappears while the
bug stays. The warning is a gift when it arrives and proves nothing when it
does not.

## The rules

David Agans wrote nine rules in *Debugging* (2002). They have not aged:

1. **Understand the system.** Read the docs before guessing.
2. **Make it fail.** A bug you cannot reproduce is a bug you cannot fix.
3. **Quit thinking and look.** Instrument it. Do not reason about what the code
   probably does.
4. **Divide and conquer.** Halve the search space each time.
5. **Change one thing at a time.** Two changes and a fix teaches you nothing.
6. **Keep an audit trail.** Write down what you tried and what happened.
7. **Check the plug.** Is it the right binary, the right branch, the right
   machine?
8. **Get a fresh view.** Explain it to someone. Often you find it mid-sentence.
9. **If you didn't fix it, it ain't fixed.** A symptom that vanished on its own
   will come back.

Rules 2, 3, and 5 do the most work. Rule 5 is the one people break under
pressure, and it is the one that costs the most when broken.

### Keep the audit trail

Rule 6 deserves more than a line. Zeller recommends a debugging logbook, and
the reason is not tidiness. Once you are eight experiments deep, you will not
remember whether you already tested a hypothesis, and you will either retest it
or, worse, discard the one idea that would have worked because you misremember
having ruled it out.

Two columns are enough:

```
hypothesis                          | experiment            | result
timeout_ms never assigned           | build with -std=c++17 | 32758, not 0. holds.
load_defaults writes the wrong field| grep for timeout_ms   | no writes anywhere. holds.
```

## The debug build

Every exercise in this book builds with these flags unless it says otherwise:

```
-std=c++26 -Og -g3 -fno-omit-frame-pointer -D_GLIBCXX_ASSERTIONS -Wall -Wextra
```

Why each one:

- **`-Og`** is the optimization level for debugging. GCC's manual calls it "the
  optimization level of choice for the standard edit-compile-debug cycle." It
  can give better debug information than `-O0`, because some passes that
  produce good line tables do not run at `-O0` at all.
- **`-g3`** includes macro definitions, so the debugger can expand them. `-g`
  alone stops short of that.
- **`-fno-omit-frame-pointer`** keeps backtraces walkable. Note that on Fedora
  this is already the distro default since Fedora 38, so the textbook claim
  that `-O2` destroys your backtrace is less true there than it used to be.
- **`-D_GLIBCXX_ASSERTIONS`** turns on libstdc++ bounds and null checks.
- **`-Wall -Wextra`** because free bugs are free.

**A trap worth knowing.** Since GCC 15, libstdc++ enables `_GLIBCXX_ASSERTIONS`
automatically when `__OPTIMIZE__` is undefined, which means at `-O0`. `-Og`
counts as optimization and defines `__OPTIMIZE__`. So the moment you switch
from `-O0` to `-Og`, you silently lose the automatic assertions unless you pass
`-D_GLIBCXX_ASSERTIONS` yourself. That is why it is in the list explicitly.

## Platform note

The worked example behaves differently depending on your compiler, and that is
worth knowing before you are confused by it.

GCC implements P2795. Clang, as of mid-2026, does not: its C++26 status page
still lists the paper as unimplemented. So on Fedora with GCC you will see the
deterministic 0. On MSYS2 CLANG64 you will see the old behaviour, whatever the
stack held, because for Clang this is still plain undefined behaviour.

Same source, same standard flag, different semantics. Two compilers disagreeing
about what a program means is not a hypothetical, and noticing it is a debugging
skill in itself.

## Exercises

| Exercise | What it teaches |
| --- | --- |
| [01-plausible-zero](./exercises/01-plausible-zero/) | Run the loop on a value that looks correct |

Start there. Do not read its `SOLUTION.md` until you have a written hypothesis
and one experiment that tested it.

## Sources

- Michaeli and Romeike, "Improving Debugging Skills in the Classroom", WiPSCE
  2019. https://computingeducation.de/pub/2019_Michaeli-Romeike_WIPSCE19.pdf
- Zeller, *Why Programs Fail: A Guide to Systematic Debugging*.
- Agans, *Debugging: The 9 Indispensable Rules*, 2002.
- P2795R5, erroneous behaviour for uninitialized reads.
  https://open-std.org/jtc1/sc22/wg21/docs/papers/2023/p2795r4.html
- GCC optimize options, on `-Og`.
  https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html
- Clang C++26 status. https://clang.llvm.org/cxx_status.html
