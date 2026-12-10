/-
  Process entry for the GOV.UK Frontend Lean example server (`govuk-example`).
-/

import Std.Http
import GovukExample.App
import GovukExample.Config

open Std Async Http Server

private def parseIPv4 (host : String) : Option Net.IPv4Addr :=
  let parts := host.splitOn "."
  if parts.length != 4 then none
  else
    match parts[0]!.toNat?, parts[1]!.toNat?, parts[2]!.toNat?, parts[3]!.toNat? with
    | some a, some b, some c, some d =>
      if a ≤ 255 && b ≤ 255 && c ≤ 255 && d ≤ 255 then
        some (.ofParts a.toUInt8 b.toUInt8 c.toUInt8 d.toUInt8)
      else none
    | _, _, _, _ => none

private def log (msg : String) : IO Unit := do
  let out ← IO.getStderr
  out.putStrLn msg
  out.flush

def main : IO Unit := do
  let cwd ← IO.currentDir
  log s!"boot: cwd={cwd}"
  let app ← GovukExample.App.boot cwd
  log "boot: app ready"
  let host := app.settings.host
  let port := app.settings.port
  let addr : Net.SocketAddress ←
    match parseIPv4 host with
    | some ip => pure (.v4 ⟨ip, port⟩)
    | none =>
      throw <| IO.userError
        s!"govuk-example: HOST must be an IPv4 address (got {host}); use 0.0.0.0 for Cloud Run"
  log s!"boot: binding {host}:{port}"
  Async.block do
    let server ← Server.serve addr app
    log s!"Listening on http://{host}:{port}"
    server.waitShutdown
