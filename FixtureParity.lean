/-
  Fixture HTML parity runner: Lean Render output vs official fixtures.json.
-/

import Govuk.Params
import Govuk.Fixtures
import Govuk.Render

open Govuk Govuk.Fixtures Govuk.Render

/-- First differing line between want and got (1-based), for diagnostics. -/
def firstDifference (want got : String) : String :=
  Id.run do
    let wantLines := want.splitOn "\n"
    let gotLines := got.splitOn "\n"
    let n := Nat.max wantLines.length gotLines.length
    for i in [:n] do
      let wantLine := wantLines[i]?.getD "<missing line>"
      let gotLine := gotLines[i]?.getD "<missing line>"
      if wantLine != gotLine then
        return s!"first difference on line {i + 1}\nwant: {repr wantLine}\ngot:  {repr gotLine}"
    return s!"line-by-line equal but strings differ\nwant: {repr want}\ngot:  {repr got}"

structure Counts where
  ok : Nat := 0
  fail : Nat := 0
deriving Repr

def runParity : IO Counts := do
  let root ← componentsRoot
  let names ← fixtureComponents root
  let mut counts : Counts := {}
  for component in names do
    let set ← loadFixtures root component
    for fx in set.fixtures do
      let got := Render component fx.options
      if got == fx.html then
        counts := { counts with ok := counts.ok + 1 }
      else
        counts := { counts with fail := counts.fail + 1 }
        IO.eprintln s!"FAIL {component}/{fx.name}"
        IO.eprintln (firstDifference fx.html got)
  return counts

def main : IO Unit := do
  let counts ← runParity
  IO.println s!"ok={counts.ok} fail={counts.fail} total={counts.ok + counts.fail}"
  if counts.fail != 0 then
    throw <| IO.userError s!"fixture parity failed: {counts.fail} mismatch(es)"
