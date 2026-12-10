/-
  Repository paths, the GOV.UK Frontend pin, PORT/HOST and the demos switch.
-/

namespace GovukExample.Config

def serviceName : String := "Apply for a fishing rod licence"
def serviceNameCy : String := "Gwneud cais am drwydded bysgota"
def govukFrontendVersion : String := "6.5.1"
def maxBodyBytes : Nat := 1_000_000
def defaultPort : UInt16 := 3000
def defaultHost : String := "0.0.0.0"

structure Settings where
  root : System.FilePath
  govukRoot : System.FilePath
  componentsRoot : System.FilePath
  frontendAssets : System.FilePath
  stylesheet : System.FilePath
  policyFile : System.FilePath
  frontendVersion : String := govukFrontendVersion
  port : UInt16
  host : String
  demosEnabled : Bool
deriving Repr

/-- PORT from the environment; DEFAULT_PORT when unset or empty. -/
def resolvePort (raw : Option String) : Except String UInt16 :=
  match raw with
  | none | some "" => .ok defaultPort
  | some s =>
    match s.toNat? with
    | some n =>
      if n = 0 || n > 65535 then .error s!"config: invalid PORT: {s}"
      else .ok n.toUInt16
    | none => .error s!"config: invalid PORT: {s}"

/-- HOST from the environment; 0.0.0.0 when unset or empty. -/
def resolveHost (raw : Option String) : String :=
  match raw with
  | none | some "" => defaultHost
  | some h => h

/-- DEMOS_ENABLED true/1/yes forces on, false/0/no forces off; otherwise off in production. -/
def demosEnabledFromEnv (demos : Option String) (nodeEnv : Option String) : Bool :=
  match demos.getD "" with
  | "true" | "1" | "yes" => true
  | "false" | "0" | "no" => false
  | _ => nodeEnv.getD "" != "production"

def load (root : System.FilePath) : IO Settings := do
  let govukRoot := root / "node_modules" / "govuk-frontend" / "dist" / "govuk"
  let port ← do
    match resolvePort (← IO.getEnv "PORT") with
    | .ok p => pure p
    | .error e => throw <| IO.userError e
  let host := resolveHost (← IO.getEnv "HOST")
  let demos := demosEnabledFromEnv (← IO.getEnv "DEMOS_ENABLED") (← IO.getEnv "NODE_ENV")
  return {
    root
    govukRoot
    componentsRoot := govukRoot / "components"
    frontendAssets := govukRoot / "assets"
    stylesheet := root / "dist" / "stylesheets" / "application.css"
    policyFile := root / "baseline" / "policy.json"
    port
    host
    demosEnabled := demos
  }

end GovukExample.Config
