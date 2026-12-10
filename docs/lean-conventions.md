# Lean conventions

Conventions for this Lean 4 + `Govuk.` / `GovukExample.` line. Follow current Lean 4 best practices for the pinned toolchain (`lean-toolchain` → **v4.36.0**).

## Modules

- Application code under `GovukExample/`
- Component ports under `Govuk/`
- Prefer small modules over large “god” files
- Use `Id.run do` for local mutable builders; avoid `mut` outside `do`
- Watch Lean keywords (`meta`, `prefix`, `local`, `matches`, …) when naming bindings

## Value model for components

- Missing options: `.undef`
- JSON `null`: `.null`
- Trusted HTML: `safe html`
- Numbers: `number "1.50"` preserving spelling
- Booleans: `vBool true` / `vBool false`
- Objects: ordered `Params` (never unordered maps for `attributes` when order matters)

## String APIs (Lean 4.36)

- `trimAscii`, `take`, `drop`, `takeEnd`, `dropEnd` return `String.Slice` — use `.copy` when you need a `String`
- Prefer `String.ofList` over deprecated `String.mk`

## Testing

```sh
PATH=$HOME/.elan/bin ELAN_NO_OVERRIDE_NOTICE=1 lake build
PATH=$HOME/.elan/bin ELAN_NO_OVERRIDE_NOTICE=1 lake exe fixture-parity
PATH=$HOME/.elan/bin ELAN_NO_OVERRIDE_NOTICE=1 lake test
```

- Fixture parity compares `Govuk.Render` output to every official fixture `html`
- Do not normalise HTML to make tests pass
- Journey validation messages must stay exact (see `GovukExample.Service`)

## Process model

- Run a **single** `govuk-example` process (`lake exe govuk-example` / `npm start`)
- In-memory sessions are process-local
- Listen on `0.0.0.0:$PORT` (IPv4) for Cloud Run
