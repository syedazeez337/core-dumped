# Solution: the plausible zero

## The bug in one sentence

`RetryPolicy::base_delay_ms` is never assigned, so the schedule starts from a
value nobody chose, and `delay *= 2` propagates it through every attempt.

## The hunt

### Observation

```
$ g++ -std=c++26 -Og -g3 -fno-omit-frame-pointer -D_GLIBCXX_ASSERTIONS \
      -Wall -Wextra broken.cpp -o broken
$ ./broken
retry schedule (5 attempts):
  attempt 1: wait 0 ms
  attempt 2: wait 0 ms
  attempt 3: wait 0 ms
  attempt 4: wait 0 ms
  attempt 5: wait 0 ms
```

Note what did not happen. The build was clean. `-Wall -Wextra` produced
nothing, no sanitizer complained, and the program exited 0. Every value printed
is a legal delay.

The report said the client hammers a downed server. Five zero-millisecond waits
explain that exactly. The symptom and the output agree, which is the moment
most people stop looking and start patching.

### Hypothesis

Two candidates fit the evidence, and they need different fixes:

1. The doubling is broken, so a correct starting delay never grows.
2. The starting delay is 0, and the doubling works fine, because zero doubled
   is still zero.

### Prediction

These make different predictions, which is what makes them worth testing.

If the doubling is broken, the first delay should still be correct and only
later ones wrong. If the starting value is 0, every delay is 0 including the
first, and the doubling is innocent.

The output already shows attempt 1 at 0 ms. That points at hypothesis 2 and
away from hypothesis 1, without running anything.

### Experiment

Where does `base_delay_ms` get its value? Search for every write:

```
$ grep -n "base_delay_ms" broken.cpp
12:    int base_delay_ms;
23:    int delay = p.base_delay_ms;
```

Two lines. One declares it, one reads it. Nothing writes it.
`apply_operator_settings` sets `max_attempts` and `max_delay_ms`, and skips
this one.

### Confirming experiment

If the value is genuinely uninitialized rather than deliberately zero, then it
is not really a value at all, and changing the language standard should change
it. Under C++17 the old rules apply and the memory is left alone:

```
$ g++ -std=c++17 -Og -g3 -Wall -Wextra broken.cpp -o broken17
$ ./broken17
retry schedule (5 attempts):
  attempt 1: wait -480265968 ms
  attempt 2: wait -960531936 ms
  attempt 3: wait -1921063872 ms
  attempt 4: wait 30000 ms
  attempt 5: wait 30000 ms
```

There it is. A negative delay, doubling into signed overflow, until the clamp
against `max_delay_ms` finally catches it at attempt 4.

### Conclusion

`base_delay_ms` is read before it is written. Confirmed.

## Why C++26 made this harder to find

This is the part worth keeping.

C++26 adopted P2795, which reclassified reads of uninitialized automatic
variables. They used to be undefined behaviour, where the compiler may assume
the read never happens and optimize accordingly. They are now **erroneous
behaviour**: the read yields a fixed, implementation-defined value, and
implementations are encouraged to diagnose it. GCC implements this by zeroing
such variables under `-std=c++26`.

That is a genuine improvement. The program no longer leaks whatever the stack
was holding, and the behaviour is reproducible instead of varying by build,
machine, and phase of the moon.

It also made this bug much quieter:

| Standard | Attempt 1 | How it reads |
| --- | --- | --- |
| C++17 | `-480265968 ms` | nobody configured that. obviously a bug |
| C++26 | `0 ms` | a number a person might have typed |

A negative delay of half a billion milliseconds sends you looking immediately.
A zero looks like somebody's deliberate "no delay" setting. The language made
the program safer and the symptom less alarming, and those are not the same
thing.

**Generalize it:** a plausible value is not a correct value. When you cannot
say where a number came from, its reasonableness is not evidence of anything.

## The other thing that did not save you

`-Wall -Wextra` was on and said nothing.

`-Wuninitialized` reasons about code the optimizer can see. Here the write
happens inside `apply_operator_settings`, called through a reference, and GCC
did not connect the missing write to the later read. Move that function into
its own translation unit, or behind a virtual call, and the analysis gets
harder still.

Warnings are worth having. They are not a method. When one fires, take the
gift. When none fires, that is not evidence of correctness.

## The fix

Two options, and the difference matters.

**Patch the symptom:**

```cpp
static void apply_operator_settings(RetryPolicy& p) {
    p.max_attempts = 5;
    p.base_delay_ms = 100;      // added
    p.max_delay_ms = 30000;
}
```

Correct, and it leaves the trap armed for the next field somebody adds.

**Fix the class:**

```cpp
struct RetryPolicy {
    int max_attempts  = 3;
    int base_delay_ms = 100;
    int max_delay_ms  = 30000;
};
```

Now `RetryPolicy p;` is fully initialized whatever any setter forgets, and a
new field cannot reintroduce this bug unless someone actively removes its
initializer. See `fixed.cpp`.

Default member initializers are the fix for a whole family of bugs, not just
this one. Reach for them before you reach for a setter.

## Verify

```
$ g++ -std=c++26 -Og -g3 -D_GLIBCXX_ASSERTIONS -Wall -Wextra fixed.cpp -o fixed
$ ./fixed
retry schedule (5 attempts):
  attempt 1: wait 100 ms
  attempt 2: wait 200 ms
  attempt 3: wait 400 ms
  attempt 4: wait 800 ms
  attempt 5: wait 1600 ms
```

And run it under C++17 as well. If the fix is real, the standard no longer
changes the answer. That is the check that tells you it is fixed rather than
hidden.

## If you are on Windows

MSYS2 CLANG64 will not reproduce the C++26 half of this. Clang has not
implemented P2795 as of mid-2026, so `-std=c++26` still gives you the old
undefined behaviour and you will see garbage in both builds.

That is worth seeing rather than working around. Two compilers can disagree
about what your program means, and a debugging session that assumes otherwise
will waste your afternoon.
