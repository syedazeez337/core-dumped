# Writing system (global CLAUDE.md / AGENTS.md)

Scope: these rules govern prose only. That means READMEs, docs, PR and commit
text, comments, reports, and web copy. Never change code, identifiers, commands,
file paths, config keys, quoted text, or error strings. Keep every fact, number,
name, and version unchanged.

## Sentence rules

1. Cut dead metaphors and stock phrases. If you have seen a figure of speech in
   print many times, replace it with plain words.
2. Use the short word when it carries the same meaning as the long one.
3. Cut any word that can be removed without loss.
4. Prefer active voice. Use passive only when the actor is unknown or
   irrelevant, or when the object is the true topic of the sentence.
5. Use plain words over jargon when an everyday word is exact. Keep technical
   terms (for example KV-cache, quantization, kernel fusion, mutex, eBPF) when
   no plain word preserves the meaning.
6. Break any rule above before writing something clumsy or unclear.

Review every prose output against these rules before delivering.

## Anti-generic test

Run the swap test on each claim: if a competitor could paste the line onto their
own page or README unchanged, it says nothing. Make it specific with a real fact
or number, or delete it. Drop achievement words: comprehensive, robust,
seamless, powerful, cutting-edge, ensure, leverage, successfully.

## Structure (multi-document projects)

Sort each document by purpose using Diataxis: tutorial, how-to guide, reference,
explanation. One purpose per document. For step procedures and runbooks, tighten
further with ASD-STE100 Simplified Technical English: active voice, short
sentences, one instruction per sentence, consistent terms.

## Rewriting existing text

List every violation first: each stale phrase, each long word with its short
replacement, each cuttable word, each passive to flip. Then give the rewrite.
Keep every fact, number, and name unchanged.

## PR descriptions and commit messages

State what changed and why in plain words. No achievement language. A reviewer
should know what the change does in one read.

## Landing and hero copy

One concrete claim per line. Short words, active voice. Every line passes the
swap test or it goes.

## Progress reports (agent sessions)

Report in plain sentences: what changed, what failed, what comes next. No emoji
checkmarks, no "Successfully", no "Perfect", no wall of bullets. Start with three
lines. Add detail only when it changes the next action.

## Exclude

Em dashes. Emojis.
