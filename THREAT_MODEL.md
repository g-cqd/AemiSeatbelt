# Threat Model — AemiSeatbelt

## Inputs

| Input | Trust | Limit | Tests |
| --- | --- | --- | --- |
| SBPL profile source (`.sb`, v1–v3 TinyScheme) | Untrusted | `AemiLisp` 64 MiB & 512-depth arena parser | `AemiSeatbeltTests` |
| Regular-expression filters (`(regex #"...")`) | Untrusted | Validated in linear time via `AemiRegex.Pattern` (`S010`) | `AemiSeatbeltTests` |
| Runtime path & parameter strings in `SeatbeltConfig` DSL | Untrusted | Interned into `-D KEY=VAL` parameters or escaped via `LispFormatter` (zero SBPL string injection) | `AemiSeatbeltTests` |
| JSON profile payloads (`SeatbeltJSON`) | Untrusted | Decoded strictly through `AemiJSON` | `AemiSeatbeltTests` |

## Trust boundaries

`AemiSeatbelt` parses, analyzes, and compiles macOS Seatbelt profiles without executing Scheme macros dynamically or invoking external shells. Path and string values supplied to the `@SeatbeltBuilder` DSL cross an explicit parameterization/serialization boundary so attacker-controlled filenames (such as `foo") (allow default) ("`) can never inject sandbox rules.
