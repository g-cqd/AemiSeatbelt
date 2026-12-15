---
status: accepted
date: 2026-12-15
---

# 0001 — Strongly-typed Seatbelt DSL and injection-proof parameterization over AemiLisp

## Context

Hand-concatenated macOS Seatbelt (`.sb`) strings suffer from three recurring defects:
1. Quote/parenthesis injection when file paths are interpolated directly into Scheme strings.
2. Silent runtime mismatch on Darwin symlink prefixes (`/tmp`, `/var`, `/etc` resolving to `/private/...`).
3. Legacy `sbpl-toolchain` dropped TinyScheme v3 control forms (`when`, `unless`, `with-filter`) used by `/System/Library/Sandbox/Profiles/system.sb`.

## Decision

1. Build `AemiSeatbelt` directly on `AemiLisp`'s flat non-recursive arena parser, `AemiRegex`'s linear-time regex validator, `AemiJSON`, and `Contracts` `@Spec` proofs, replacing `sbpl-toolchain` while preserving 100% of its operations, filters, diagnostics, JSON conversion, and `sbpl-lex` / `sbpl-convert` CLIs.
2. Expose a declarative SwiftUI/`AemiCSS`-style `@SeatbeltBuilder` + `@SBFilterBuilder` DSL (`SeatbeltConfig`, `SBParam`, `Allow`, `Deny`, `Subpath`, `Literal`, `Remote`, `RequireAll`, `RequireAny`, `RequireNot`, `WithFilter`, `SeatbeltPreset`) that interns dynamic paths into `-D` parameters and validates every compiled profile before emission.

## Consequences

Applications such as `Ask` and `Sunset` author type-checked, composable Seatbelt policies in pure Swift with zero string concatenation and formal reachability/precedence guarantees.
