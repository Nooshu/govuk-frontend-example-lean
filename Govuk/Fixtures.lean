/-
  Fixture loading helpers used by the parity suite.

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/fixtures.py.
-/

import Govuk.Params
import Govuk.Nunjucks

namespace Govuk.Fixtures

open Govuk Govuk.Nunjucks

/-- One entry from a component's fixtures.json. -/
structure Fixture where
  name : String := ""
  options : Params := Params.empty
  hidden : Bool := false
  description : String := ""
  html : String := ""
deriving Inhabited, Repr

/-- A component's whole fixtures.json file. -/
structure FixtureSet where
  component : String := ""
  fixtures : Array Fixture := #[]
deriving Inhabited, Repr

private def asString (v : Value) : String :=
  match v with
  | .undef | .null => ""
  | .str s | .safe s | .number s => s
  | .bool true => "true"
  | .bool false => "false"
  | _ => strValue v

/-- Return sorted component names under componentsDir that ship a fixtures.json. -/
def fixtureComponents (componentsDir : System.FilePath) : IO (Array String) := do
  let entries ← try
    componentsDir.readDir
  catch e =>
    throw <| IO.userError s!"govuk: reading {componentsDir}: {e}"
  let mut names : Array String := #[]
  for entry in entries do
    let isDir ← entry.path.isDir
    if isDir then
      let fixtures := entry.path / "fixtures.json"
      let hasFile ← fixtures.pathExists
      let fixturesIsDir ← fixtures.isDir
      if hasFile && !fixturesIsDir then
        names := names.push entry.fileName
  return names.qsort (· < ·)

private def parseFixtureItem (item : Value) : Option Fixture :=
  match item with
  | .obj entries =>
    let p : Params := { entries }
    let options :=
      match p.get "options" with
      | .obj e => ({ entries := e } : Params)
      | _ => Params.empty
    let hidden :=
      match p.get "hidden" with
      | .bool b => b
      | _ => false
    some {
      name := asString (p.get "name")
      options
      hidden
      description := asString (p.get "description")
      html := asString (p.get "html")
    }
  | _ => none

/-- Read one component's fixtures.json; options stay as Params. -/
def loadFixtures (componentsDir : System.FilePath) (component : String) : IO FixtureSet := do
  let path := componentsDir / component / "fixtures.json"
  let raw ← try
    IO.FS.readFile path
  catch e =>
    throw <| IO.userError s!"govuk: reading {path}: {e}"
  let data ← match parseJsonValue raw with
    | .ok v => pure v
    | .error msg => throw <| IO.userError s!"govuk: parsing {path}: {msg}"
  let root ← match data with
    | .obj entries => pure ({ entries } : Params)
    | _ => throw <| IO.userError s!"govuk: parsing {path}: expected a JSON object"
  let componentName :=
    match root.get "component" with
    | .undef | .null => component
    | v => asString v
  let mut fixtures : Array Fixture := #[]
  for item in items (root.get "fixtures") do
    if let some fx := parseFixtureItem item then
      fixtures := fixtures.push fx
  return { component := componentName, fixtures }

/-- Resolve `node_modules/govuk-frontend/dist/govuk/components` from cwd or ancestors. -/
partial def componentsRoot : IO System.FilePath := do
  let cwd ← IO.currentDir
  let rec loop (dir : System.FilePath) : IO System.FilePath := do
    let candidate :=
      dir / "node_modules" / "govuk-frontend" / "dist" / "govuk" / "components"
    if ← candidate.isDir then
      return candidate
    let package := dir / "package.json"
    let policy := dir / "baseline" / "policy.json"
    if (← package.pathExists) && (← policy.pathExists) then
      throw <| IO.userError
        "GOV.UK Frontend is not installed; run `npm install` at the repository root"
    match dir.parent with
    | some parent =>
      if parent == dir then
        throw <| IO.userError "repository root not found"
      else
        loop parent
    | none =>
      throw <| IO.userError "repository root not found"
  loop cwd

end Govuk.Fixtures
