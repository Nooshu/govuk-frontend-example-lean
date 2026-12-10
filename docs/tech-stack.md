# Tech stack

**Status: Lean** — this is the Lean specialised line of [govuk-frontend-example](https://github.com/Nooshu/govuk-frontend-example).

Why this language: [why-lean.md](why-lean.md). Package map: [architecture.md](architecture.md). Comment and lint norms: [lean-conventions.md](lean-conventions.md).

Sync shared docs/dotfiles from the language-agnostic template: [syncing-from-template.md](syncing-from-template.md).

## Two layers

| Layer                          | Stack                                                                                               | Notes                                                                                                                                    |
| ------------------------------ | --------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| **GOV.UK Frontend (upstream)** | **Node** package (`govuk-frontend`), **Nunjucks** macros (`template.njk`), official `fixtures.json` | Fixed by GDS. Node is for install, fixtures, Sass, and optional freshness checks — **not** for request-time HTML in this line.           |
| **This line (wrapper)**        | **Lean 4.36**, **Std.Http.Server**                                                                  | Server-side HTML generated **natively in Lean**. Tracks Frontend macros/`template.njk` and proves **backend ≡ every fixture**. No SPA UIs. |

## Prefer Std and Lake

| Concern                         | Prefer                                                                 | Avoid / notes                                                                                   |
| ------------------------------- | ---------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| HTTP server and routing         | `Std.Http.Server` (`Handler` / `onRequest`)                            | External web frameworks unless they keep the same routes and baseline                           |
| Sessions / CSRF                 | In-memory `GovukExample.Session` + form field `csrf`                   | Multi-process hosts with in-memory sessions (each process has its own store)                    |
| Component HTML                  | `Govuk.Render` string builders matching fixtures                       | Shelling out to Node/Nunjucks; incomplete third-party wrappers that skip fixture parity         |
| Text escaping (Nunjucks parity) | `Govuk.Nunjucks` (`&#39;`, `\` → `&#92;`)                              | Relying only on HTML entity helpers that do not match Nunjucks                                  |
| JSON (fixtures, policy)         | Ordered `Params` + `Lean.Data.Json`                                    | Unordered maps into attribute HTML                                                              |
| Tokens / fingerprints           | `Std.Internal.UV.System.random`, pure SHA-256 in `GovukExample.Sha256` | Weak PRNGs for session/CSRF                                                                     |
| Tests                           | `lake test`, `lake exe fixture-parity`                                |                                                                                                 |

### HTML rendering (two layers)

| Layer                          | What it is                                                        | Choice here                                      | Notes                                                                                                    |
| ------------------------------ | ----------------------------------------------------------------- | ------------------------------------------------ | -------------------------------------------------------------------------------------------------------- |
| **Page shell / service pages** | Layout, forms journey, catalogue chrome around components         | `GovukExample.Pages` / `Views` string builders   | Calls `MustRender` for GOV.UK blocks                                                                     |
| **GOV.UK components**          | Every `govuk-*` block; must match official `fixtures.json` `html` | `Govuk/` ports                                   | Source of truth is Frontend `template.njk` + fixtures                                                    |

## Pins

| Package         | Version  |
| --------------- | -------- |
| govuk-frontend  | 6.5.1    |
| Lean            | 4.36.0   |
| Node            | ≥22      |
| Sass            | 1.105.1  |

## Layout

| Path                   | Role                                              |
| ---------------------- | ------------------------------------------------- |
| `Main.lean`            | Process entry (`govuk-example`)                   |
| `GovukExample/App.lean`| Routes, CSRF, response writing                    |
| `GovukExample/*`       | Config, session, baseline, assets, service, pages |
| `Govuk/`               | Native component renderers + fixture loader       |
| `baseline/`            | Shared OWASP / cache / CSP policy                 |
| `styles/`              | Sass entry + overrides                            |
| `tests/`               | Node baseline + Sass tests                        |

## Deploy

Docker multi-stage image → Google Cloud Run. See [deploying-on-cloud-run.md](deploying-on-cloud-run.md).
