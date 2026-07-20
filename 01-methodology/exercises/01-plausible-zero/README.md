# 01. The plausible zero

## The symptom

A service retries failed downloads with exponential backoff. The schedule is
supposed to grow, so a struggling server gets more room with each attempt.

Operations reports that when the remote server goes down, the client hammers
it. All five attempts fire back to back, and the server never gets a chance to
recover.

Nobody has changed this code in months.

## Build and run

```bash
g++ -std=c++26 -Og -g3 -fno-omit-frame-pointer -D_GLIBCXX_ASSERTIONS \
    -Wall -Wextra broken.cpp -o broken
./broken
```

Or use the preset:

```bash
cmake --preset linux-gcc && cmake --build build/linux-gcc
```

## Your task

Find why the delays do not grow.

Before you change a single line, write down:

1. A hypothesis, phrased so that it could be wrong.
2. A prediction: what you expect to observe if the hypothesis is true.
3. The one experiment that tests it.

Then run the experiment.

## Constraints

- Do not read `HINTS.md` until you have written a hypothesis.
- Do not read `SOLUTION.md` until you have run at least one experiment.
- Change one thing at a time.

## What counts as done

You can state, in one sentence, where the wrong value came from. Making the
output look right is not the same as knowing why it was wrong. If you fixed it
without being able to say why, you did not fix it.

## A note before you start

The output is not obviously broken. Nothing crashes, no sanitizer fires, and
every number printed is a legal number of milliseconds. That is the point of
this exercise. Plenty of bugs never announce themselves, and the skill being
trained here is noticing that a plausible value still needs an explanation.
