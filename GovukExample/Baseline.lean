/-
  baseline/policy.json: OWASP security headers, cache policy per response kind, CSP, cookies.
-/

import Lean.Data.Json
import Std.Data.HashMap
import GovukExample.Sha256

namespace GovukExample.Baseline

open Lean
open Std

def kindDocument : String := "document"
def kindSensitiveDocument : String := "sensitive-document"
def kindFingerprintedAsset : String := "fingerprinted-asset"
def kindStaticAsset : String := "static-asset"

def isDocument (kind : String) : Bool :=
  kind == kindDocument || kind == kindSensitiveDocument

structure PreloadLink where
  href : String
  as_ : String
  type? : Option String := none
deriving Repr

structure Policy where
  jsEnabledSnippet : String
  jsEnabledScriptHash : String
  hstsMaxAge : Nat
  hstsIncludeSubDomains : Bool
  headersAll : Array (String × String)
  headersDocument : Array (String × String)
  remove : Array String
  cacheControl : HashMap String String
  contentTypes : HashMap String String
  cspDirectives : Array (String × Array String)
  permissionsPolicy : Array String
  cookieSameSite : String
  cookieSecure : Bool
  cookieHttpOnly : Bool
  cookiePath : String
deriving Inhabited

private def jsonObj (j : Json) : Option (Array (String × Json)) :=
  match j with
  | .obj m => some (m.toArray.map fun ⟨k, v⟩ => (k, v))
  | _ => none

private def jsonStr (j : Json) : Option String :=
  match j with
  | .str s => some s
  | _ => none

private def jsonNat (j : Json) : Option Nat :=
  match j.getNat? with
  | .ok n => some n
  | .error _ =>
    match j.getInt? with
    | .ok i => some i.toNat
    | .error _ => none

private def jsonBool (j : Json) : Bool :=
  match j with
  | .bool b => b
  | _ => false

private def jsonStrArray (j : Json) : Array String :=
  match j with
  | .arr a => a.filterMap jsonStr
  | _ => #[]

private def mapFromObj (j : Json) : HashMap String String := Id.run do
  let mut m : HashMap String String := {}
  match jsonObj j with
  | none => return m
  | some pairs =>
    for (k, v) in pairs do
      match jsonStr v with
      | some s => m := m.insert k s
      | none => pure ()
    return m

def parse (raw : String) : Except String Policy := do
  let document ← Json.parse raw
  let obj ← match jsonObj document with
    | some o => pure o
    | none => throw "baseline: policy must be a JSON object"
  let get (key : String) : Except String Json :=
    match obj.find? (·.1 == key) with
    | some (_, v) => .ok v
    | none => .error s!"baseline: policy has no {key}"
  let jsEnabledSnippet ← (← get "jsEnabledSnippet") |> fun j =>
    match jsonStr j with
    | some s => if s.isEmpty then .error "baseline: policy has no jsEnabledSnippet" else .ok s
    | none => .error "baseline: policy has no jsEnabledSnippet"
  let jsEnabledScriptHash ← (← get "jsEnabledScriptHash") |> fun j =>
    match jsonStr j with
    | some s => if s.isEmpty then .error "baseline: policy has no jsEnabledScriptHash" else .ok s
    | none => .error "baseline: policy has no jsEnabledScriptHash"
  let cacheControl := mapFromObj (← get "cacheControl")
  if cacheControl.isEmpty then throw "baseline: policy has no cacheControl"
  let hsts ← get "hsts"
  let hstsObj ← match jsonObj hsts with
    | some o => pure o
    | none => pure #[]
  let hstsMaxAge :=
    match hstsObj.find? (·.1 == "maxAge") with
    | some (_, v) => jsonNat v |>.getD 0
    | none => 0
  let hstsInclude :=
    match hstsObj.find? (·.1 == "includeSubDomains") with
    | some (_, v) => jsonBool v
    | none => false
  let headers ← get "headers"
  let headersObj ← match jsonObj headers with
    | some o => pure o
    | none => pure #[]
  let headersAll :=
    match headersObj.find? (·.1 == "all") with
    | some (_, v) => (mapFromObj v).toList.toArray
    | none => #[]
  let headersDocument :=
    match headersObj.find? (·.1 == "document") with
    | some (_, v) => (mapFromObj v).toList.toArray
    | none => #[]
  let remove := jsonStrArray (← get "remove")
  let contentTypes := mapFromObj (← get "contentTypes")
  let csp ← get "csp"
  let directives ← match jsonObj csp with
    | none => throw "baseline: policy has no csp.directives"
    | some pairs =>
      match pairs.find? (·.1 == "directives") with
      | none => throw "baseline: policy has no csp.directives"
      | some (_, d) =>
        match jsonObj d with
        | none => throw "baseline: policy has no csp.directives"
        | some dirs =>
          if dirs.isEmpty then throw "baseline: policy has no csp.directives"
          else pure (dirs.map fun (k, v) => (k, jsonStrArray v))
  let permissions := jsonStrArray (← get "permissionsPolicy")
  let cookie ← get "cookie"
  let cookieObj ← match jsonObj cookie with
    | some o => pure o
    | none => pure #[]
  let cookieSameSite :=
    match cookieObj.find? (·.1 == "sameSite") >>= (jsonStr ·.2) with
    | some s => s
    | none => "Lax"
  let cookieSecure :=
    match cookieObj.find? (·.1 == "secure") with
    | some (_, v) => jsonBool v
    | none => true
  let cookieHttpOnly :=
    match cookieObj.find? (·.1 == "httpOnly") with
    | some (_, v) => jsonBool v
    | none => true
  let cookiePath :=
    match cookieObj.find? (·.1 == "path") >>= (jsonStr ·.2) with
    | some s => s
    | none => "/"
  return {
    jsEnabledSnippet
    jsEnabledScriptHash
    hstsMaxAge
    hstsIncludeSubDomains := hstsInclude
    headersAll
    headersDocument
    remove
    cacheControl
    contentTypes
    cspDirectives := directives
    permissionsPolicy := permissions
    cookieSameSite
    cookieSecure
    cookieHttpOnly
    cookiePath
  }

def load (file : System.FilePath) : IO Policy := do
  let raw ← IO.FS.readFile file
  match parse raw with
  | .ok p => return p
  | .error e => throw <| IO.userError e

def contentSecurityPolicy (self : Policy) : String :=
  let parts := self.cspDirectives.map fun (name, sources) =>
    let sources :=
      if name == "script-src" then sources.push s!"'{self.jsEnabledScriptHash}'"
      else sources
    if sources.isEmpty then name
    else String.intercalate " " (name :: sources.toList)
  String.intercalate "; " parts.toList

def permissionsPolicyHeader (self : Policy) : String :=
  String.intercalate ", " (self.permissionsPolicy.map (· ++ "=()")).toList

def strictTransportSecurity (self : Policy) : String :=
  let value := s!"max-age={self.hstsMaxAge}"
  if self.hstsIncludeSubDomains then value ++ "; includeSubDomains" else value

def preloadLinkHeader (links : Array PreloadLink) : Except String String := do
  if links.isEmpty then throw "baseline: preload links must not be empty"
  let mut formatted : Array String := #[]
  for link in links do
    let href := link.href
    if !(href.startsWith "/") || href.startsWith "//" ||
        href.any (fun c => c == ' ' || c == '\t' || c == '"' || c == '<' || c == '>') then
      throw s!"baseline: preload href must be a same-origin path: {href}"
    let as_ := link.as_
    unless #["style", "script", "font", "image", "fetch"].contains as_ do
      throw s!"baseline: unsupported preload as: {as_}"
    let mut parts := #[s!"<{href}>", "rel=preload", s!"as={as_}"]
    match link.type? with
    | some t => parts := parts.push s!"type=\"{t}\""
    | none => pure ()
    if as_ == "font" then parts := parts.push "crossorigin"
    formatted := formatted.push (String.intercalate "; " parts.toList)
  return String.intercalate ", " formatted.toList

private def contentType (self : Policy) (kind : String) (override? : Option String) : String :=
  let chosen := override?.getD (self.contentTypes[kind]?.getD "")
  if chosen.isEmpty then ""
  else if chosen.contains '\r' || chosen.contains '\n' then ""
  else if chosen.toLower.contains "charset=" then chosen
  else if chosen.startsWith "text/" || chosen.contains "json" || chosen.contains "xml" ||
      chosen.contains "javascript" then
    chosen ++ "; charset=utf-8"
  else chosen

/-- Headers for one response as name/value pairs (insertion order). -/
def applyHeaders (self : Policy) (kind : String) (secure setsCookie : Bool)
    (contentTypeOverride : Option String := none)
    (preloads : Array PreloadLink := #[]) : Except String (Array (String × String)) := do
  let cache0 ← match self.cacheControl[kind]? with
    | some c => pure c
    | none => throw s!"baseline: unknown response kind: {kind}"
  let document := isDocument kind
  if setsCookie && !document then
    throw s!"baseline: Set-Cookie belongs on HTML documents, not on {kind}"
  let mut headers : Array (String × String) := #[]
  let ct := contentType self kind contentTypeOverride
  if !ct.isEmpty then headers := headers.push ("Content-Type", ct)
  let cache :=
    if setsCookie && kind == kindDocument then "private, no-cache" else cache0
  headers := headers.push ("Cache-Control", cache)
  for (k, v) in self.headersAll do
    headers := headers.push (k, v)
  if document then
    for (k, v) in self.headersDocument do
      headers := headers.push (k, v)
    headers := headers.push ("Permissions-Policy", permissionsPolicyHeader self)
    headers := headers.push ("Content-Security-Policy", contentSecurityPolicy self)
  if secure then
    headers := headers.push ("Strict-Transport-Security", strictTransportSecurity self)
  headers := headers.push ("Vary", "Accept-Encoding")
  if !preloads.isEmpty then
    let link ← preloadLinkHeader preloads
    headers := headers.push ("Link", link)
  return headers

def setCookie (self : Policy) (name value : String)
    (secure : Bool) (maxAge? : Option Nat) (hostPrefix : Bool) : Except String String := do
  let sameSite := self.cookieSameSite
  let path := self.cookiePath
  let hostPrefixed := name.startsWith "__Host-"
  if hostPrefix && !hostPrefixed then
    throw "baseline: HostPrefix requires a __Host- cookie name"
  if hostPrefixed && !secure then
    throw "baseline: __Host- cookies require Secure"
  if hostPrefixed && path != "/" then
    throw "baseline: __Host- cookies require Path=/"
  let mut parts := #[s!"{name}={value}", s!"Path={path}"]
  match maxAge? with
  | some age => if age > 0 then parts := parts.push s!"Max-Age={age}"
  | none => pure ()
  if self.cookieHttpOnly then parts := parts.push "HttpOnly"
  if secure then parts := parts.push "Secure"
  parts := parts.push s!"SameSite={sameSite}"
  return String.intercalate "; " parts.toList

/-- Strong ETag: hex SHA-256 of body bytes, quoted. -/
def strongEtag (bytes : ByteArray) : IO String := do
  let digest ← GovukExample.Sha256.hex bytes
  return s!"\"{digest}\""

end GovukExample.Baseline
