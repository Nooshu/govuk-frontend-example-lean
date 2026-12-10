# Why Lean

This line shows that a **GDS-compliant** GOV.UK Frontend service can be built with **Lean 4** and **Std.Http.Server**, without a JavaScript UI framework, while matching official Frontend HTML fixtures byte-for-byte.

## Fit for this example

| Strength                         | How it shows up here                                                              |
| -------------------------------- | --------------------------------------------------------------------------------- |
| String-oriented HTML generation  | `Govuk.Render` ports Nunjucks macros with explicit escaping and whitespace        |
| Standard-library HTTP            | Lean 4.36 `Std.Http.Server` with `onRequest` handlers                             |
| Strong typing for options        | Ordered `Params` / `Value` for fixture-faithful component options                 |
| Fair comparison                  | Same journey, catalogue, baseline headers, and Frontend **6.5.1** as sibling lines |

## What this is not

- Not an official GDS or departmental product
- Not a recommendation that Lean is required for government services
- Not assessment-ready by itself — see [service-assessment-readiness.md](service-assessment-readiness.md)

## Alternatives considered

| Approach                         | Why not for this line                                                              |
| -------------------------------- | ---------------------------------------------------------------------------------- |
| Rendering Nunjucks from Lean     | Violates the native-HTML contract; Node would own request-time markup              |
| External template engines        | Hard to match Nunjucks whitespace, attribute order, and escape rules for fixtures  |
| Third-party web frameworks       | Heavier than needed; `Std.Http.Server` covers this example’s routes                |

Use Lean when your team already knows it, or when you need to prove Frontend parity from a typed functional language. Prefer the Design System and Frontend release notes over inventing UI.
