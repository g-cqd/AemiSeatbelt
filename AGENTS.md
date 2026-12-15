# AGENTS.md — AemiSeatbelt

- Swift 6.4 strict concurrency + `.strictMemorySafety()`, typed throws, **zero recursion** (`hygiene.noRecursion = true`), zero force-unwraps, one top-level type per file, files `<= 250` lines.
- Use `AemiLisp`, `AemiRegex`, `AemiJSON`, `AemiText`, `AemiInterner`, and `Contracts`. Never use `Foundation.JSONEncoder` / `JSONDecoder`.
