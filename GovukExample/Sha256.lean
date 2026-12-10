/-
  SHA-256 via OpenSSL for asset fingerprints (first 10 hex chars of the digest).

  A pure Lean SHA-256 is too slow on multi-hundred-kilobyte CSS/JS at startup.
-/

namespace GovukExample.Sha256

private def isHexChar (c : Char) : Bool :=
  ('0' ≤ c && c ≤ '9') || ('a' ≤ c && c ≤ 'f') || ('A' ≤ c && c ≤ 'F')

/-- Full lowercase hex SHA-256 digest of the given bytes (via `openssl dgst`). -/
def hex (msg : ByteArray) : IO String := do
  let dir ← IO.FS.createTempDir
  let path := dir / "msg.bin"
  IO.FS.writeBinFile path msg
  let out ← IO.Process.output {
    cmd := "openssl"
    args := #["dgst", "-sha256", "-hex", path.toString]
  }
  try
    IO.FS.removeFile path
    IO.FS.removeDir dir
  catch _ => pure ()
  if out.exitCode != 0 then
    throw <| IO.userError s!"openssl sha256 failed: {out.stderr.trimAscii.copy}"
  let line := out.stdout.trimAscii.copy
  let hexPart :=
    match String.splitOn line "= " with
    | [_, h] => h.trimAscii.copy
    | _ =>
      match String.splitOn line "=" with
      | [_, h] => h.trimAscii.copy
      | _ => line
  let cleaned := String.ofList <| hexPart.toList.filter isHexChar
  let cleaned := cleaned.toLower
  if cleaned.length < 64 then
    throw <| IO.userError s!"openssl sha256 produced unexpected output: {line}"
  return (cleaned.take 64).copy

def hexOfString (s : String) : IO String :=
  hex s.toUTF8

/-- First 10 hex characters of SHA-256, matching sibling asset fingerprints. -/
def fingerprint10 (bytes : ByteArray) : IO String := do
  let h ← hex bytes
  return (h.take 10).copy

def fingerprint10String (s : String) : IO String :=
  fingerprint10 s.toUTF8

end GovukExample.Sha256
