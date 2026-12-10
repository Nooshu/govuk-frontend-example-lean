/-
  Fingerprinted CSS/JS URLs and safe /assets/* resolution.
-/

import GovukExample.Baseline
import GovukExample.Sha256
import Std.Data.HashMap
import Std.Data.HashSet

namespace GovukExample.Assets

open GovukExample.Baseline
open GovukExample.Sha256
open Std

/-- Find UTF-8 byte substring; indices are String positions via ByteArray offsets. -/
private def findSubstr? (s needle : String) (start : Nat := 0) : Option Nat :=
  Id.run do
    if needle.isEmpty then return some start
    let hay := s.toUTF8
    let ned := needle.toUTF8
    if ned.size == 0 then return some start
    let mut i := start
    -- `start` is treated as a byte offset into UTF-8 (ASCII CSS makes this safe).
    while i + ned.size ≤ hay.size do
      let mut ok := true
      let mut j := 0
      while j < ned.size do
        if hay[i + j]! != ned[j]! then
          ok := false
          break
        j := j + 1
      if ok then return some i
      i := i + 1
    return none

structure FixedAsset where
  body : ByteArray
  contentType : String
deriving Inhabited

structure ResolvedAsset where
  body? : Option ByteArray := none
  file? : Option System.FilePath := none
  contentType : String
  kind : String
deriving Inhabited

structure Assets where
  stylesheetHref : String
  scriptHref : String
  appModuleHref : String
  appBody : String
  fixed : HashMap String FixedAsset
  preloads : Array PreloadLink
  missing : Array String
  govukRoot : System.FilePath
  frontendAssets : System.FilePath
deriving Inhabited

private def contentTypeFor (ext : String) : Option String :=
  match ext with
  | ".css" => some "text/css; charset=utf-8"
  | ".js" | ".mjs" => some "text/javascript; charset=utf-8"
  | ".woff2" => some "font/woff2"
  | ".woff" => some "font/woff"
  | ".svg" => some "image/svg+xml"
  | ".png" => some "image/png"
  | ".ico" => some "image/x-icon"
  | ".json" => some "application/json; charset=utf-8"
  | ".gif" => some "image/gif"
  | ".jpg" | ".jpeg" => some "image/jpeg"
  | _ => none

private def readOptional (file : System.FilePath) (hint : String)
    (missing : Array String) : IO (ByteArray × Array String) := do
  if ← file.pathExists then
    let body ← IO.FS.readBinFile file
    return (body, missing)
  else
    return (ByteArray.empty, missing.push s!"missing {file}, run `{hint}`")

private def utf8String (bytes : ByteArray) : String :=
  match String.fromUTF8? bytes with
  | some s => s
  | none => ""

/-- Collect same-origin `.woff2` font URLs referenced by the stylesheet (Perl `$FONT_URL`). -/
private def fontPreloads (css : String) : Array PreloadLink := Id.run do
  let mut out : Array PreloadLink := #[]
  let mut seen : HashSet String := {}
  let needle := "/assets/fonts/"
  let hay := css.toUTF8
  let mut start := 0
  while start < hay.size do
    match findSubstr? css needle start with
    | none => break
    | some idx =>
      -- Scan to the end of the URL token (quote, paren, whitespace, or CSS delimiter).
      let mut endIdx := idx + needle.toUTF8.size
      while endIdx < hay.size do
        let b := hay[endIdx]!
        if b == '"'.toNat.toUInt8 || b == '\''.toNat.toUInt8 || b == ')'.toNat.toUInt8
            || b == ' '.toNat.toUInt8 || b == '\n'.toNat.toUInt8 || b == '\t'.toNat.toUInt8 then
          break
        endIdx := endIdx + 1
      let href := String.fromUTF8! (hay.extract idx endIdx)
      if href.endsWith ".woff2" && !seen.contains href then
        seen := seen.insert href
        out := out.push { href, as_ := "font", type? := some "font/woff2" }
      start := endIdx
  return out

def load (govukRoot frontendAssets stylesheet : System.FilePath) : IO Assets := do
  let (cssBytes, missing1) ← readOptional stylesheet "npm run build:styles" #[]
  let (scriptBytes, missing2) ←
    readOptional (govukRoot / "govuk-frontend.min.js") "npm ci" missing1
  let cssText := utf8String cssBytes
  let cssFp ← fingerprint10 cssBytes
  let scriptFp ← fingerprint10 scriptBytes
  let cssHref := s!"/assets/application.{cssFp}.css"
  let scriptHref := s!"/assets/govuk-frontend.{scriptFp}.min.js"
  let appBody := s!"import \{ initAll } from '{scriptHref}';\n\ninitAll();\n"
  let appFp ← fingerprint10String appBody
  let appHref := s!"/assets/app.{appFp}.mjs"
  let fixed : HashMap String FixedAsset :=
    ({} : HashMap String FixedAsset)
      |>.insert cssHref { body := cssBytes, contentType := "text/css; charset=utf-8" }
      |>.insert scriptHref { body := scriptBytes, contentType := "text/javascript; charset=utf-8" }
  return {
    stylesheetHref := cssHref
    scriptHref
    appModuleHref := appHref
    appBody
    fixed
    preloads := fontPreloads cssText
    missing := missing2
    govukRoot
    frontendAssets
  }

private def extensionOf (name : String) : String :=
  Id.run do
    match findSubstr? name "." with
    | none => return ""
    | some i =>
      let mut last := i
      let mut j := i + 1
      while j < name.length do
        match findSubstr? name "." j with
        | none => break
        | some k =>
          last := k
          j := k + 1
      return name.drop last |>.copy

private def isInside (root target : System.FilePath) : IO Bool := do
  let root ← IO.FS.realPath root
  let target ← IO.FS.realPath target
  let rootS := root.toString
  let targetS := target.toString
  return targetS == rootS || targetS.startsWith (rootS ++ "/")

private def hashedFont (path : String) : Bool := Id.run do
  if !path.startsWith "fonts/" then return false
  let mut i := 0
  while i < path.length do
    match findSubstr? path "-" i with
    | none => return false
    | some dash =>
      let after := path.drop (dash + 1) |>.copy
      let mut hexLen := 0
      for c in after.toList do
        if ('0' ≤ c && c ≤ '9') || ('a' ≤ c && c ≤ 'f') then hexLen := hexLen + 1
        else break
      if hexLen ≥ 8 && (after.drop hexLen |>.copy).startsWith "-" then return true
      i := dash + 1
  return false

def resolve (self : Assets) (urlPath : String) : IO (Option ResolvedAsset) := do
  unless urlPath.startsWith "/assets/" do return none
  match self.fixed[urlPath]? with
  | some fixed =>
    return some {
      body? := some fixed.body
      contentType := fixed.contentType
      kind := kindFingerprintedAsset
    }
  | none => pure ()
  if urlPath == self.appModuleHref then
    return some {
      body? := some self.appBody.toUTF8
      contentType := "text/javascript; charset=utf-8"
      kind := kindFingerprintedAsset
    }
  if urlPath.contains '\u0000' || urlPath.contains '\\' then return none
  let rel := urlPath.drop "/assets/".length |>.copy
  let segments := ((rel.splitOn "/").filter (· != "")).toArray
  if segments.isEmpty then return none
  if segments.any fun s => s == "." || s == ".." then return none
  let basename := segments[segments.size - 1]!
  let ext := extensionOf basename
  let contentType ← match contentTypeFor ext with
    | some t => pure t
    | none => return none
  let root :=
    if basename == "govuk-frontend.min.js" then self.govukRoot else self.frontendAssets
  let target := segments.foldl (fun acc seg => acc / seg) root
  unless ← target.pathExists do return none
  unless ← isInside root target do return none
  let kind :=
    if hashedFont rel then kindFingerprintedAsset else kindStaticAsset
  return some { file? := some target, contentType, kind }

end GovukExample.Assets
