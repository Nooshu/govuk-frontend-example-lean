/-
  HTTP routing handler mirroring the Perl/Go fishing rod licence example.
-/

import Std.Http
import Std.Data.HashMap
import Govuk.Render
import GovukExample.Assets
import GovukExample.Baseline
import GovukExample.Catalogue
import GovukExample.Chrome
import GovukExample.Config
import GovukExample.Pages
import GovukExample.Service
import GovukExample.Session
import GovukExample.Views

namespace GovukExample.App

open Std Async Http Server
open Std (HashMap)
open GovukExample.Assets (Assets ResolvedAsset load resolve)
open GovukExample.Baseline
  (Policy PreloadLink kindDocument kindSensitiveDocument kindStaticAsset kindFingerprintedAsset
    isDocument strongEtag load applyHeaders setCookie)
open GovukExample.Catalogue
open GovukExample.Chrome (langEn langCy)
open GovukExample.Config
open GovukExample.Pages (Pages View safeLocalPath)
open GovukExample.Service
open GovukExample.Session
open GovukExample.Views
open Govuk.Render (Render)

def robotsTag : String := "noindex, nofollow"

inductive Outcome where
  | view (v : View)
  | redirect (location : String)
  | raw (status : Status) (body : String) (contentType : String) (kind : String)
  | bytes (status : Status) (body : ByteArray) (contentType : String) (kind : String)
deriving Inhabited

structure App where
  settings : Settings
  policy : Policy
  assets : Assets
  pages : Pages
  store : Store
  library : Library

private def pathString (req : Request Body.Stream) : String :=
  toString (RequestTarget.path req.line.uri)

private def queryGet (req : Request Body.Stream) (key : String) : String :=
  (RequestTarget.query req.line.uri).get key |>.getD ""

private def isSecure (req : Request Body.Stream) : Bool :=
  match req.line.headers.get? (Header.Name.ofString! "x-forwarded-proto") with
  | some v =>
    let first := (v.value.splitOn ",").head?.getD v.value |>.trimAscii.copy.toLower
    first == "https"
  | none => false

private def parseCookieHeader (header : String) (name : String) : Option String := Id.run do
  for part in header.splitOn ";" do
    let part := part.trimAscii.copy
    if part.startsWith (name ++ "=") then
      return some (part.drop (name.length + 1) |>.copy)
  none

private def cookieValue (req : Request Body.Stream) (name : String) : Option String :=
  match req.line.headers.get? Header.Name.cookie with
  | none => none
  | some v => parseCookieHeader v.value name

private def openSession (app : App) (req : Request Body.Stream) : IO Session := do
  for name in #[hostCookieName, cookieName] do
    match ← app.store.get (cookieValue req name) with
    | some s => return s
    | none => pure ()
  app.store.createSession

private def sessionCookie (app : App) (req : Request Body.Stream) (session : Session) :
    Except String String :=
  let secure := isSecure req
  setCookie app.policy
    (if secure then hostCookieName else cookieName)
    session.id
    secure
    (some maxAge)
    secure

private def percentDecode (s : String) : String :=
  Id.run do
    let chars := s.toList
    let mut out : List Char := []
    let mut rest := chars
    while true do
      match rest with
      | [] => break
      | '+' :: xs =>
        out := ' ' :: out
        rest := xs
      | '%' :: a :: b :: xs =>
        let hex := String.ofList [a, b]
        match ("0x" ++ hex).toNat? with
        | some n =>
          out := Char.ofNat n :: out
          rest := xs
        | none =>
          out := '%' :: out
          rest := a :: b :: xs
      | c :: xs =>
        out := c :: out
        rest := xs
    return String.ofList out.reverse

private def parseForm (body : String) : HashMap String String :=
  Id.run do
    let mut m : HashMap String String := {}
    for pair in body.splitOn "&" do
      if pair.isEmpty then continue
      let kv := pair.splitOn "="
      let key := percentDecode (kv.head?.getD "")
      let value := percentDecode (if kv.length > 1 then kv[1]! else "")
      -- first value wins (matches Go URL.Query().Get / every_param[0])
      if !m.contains key then
        m := m.insert key value
    return m

private def field (form : HashMap String String) (name : String) : String :=
  form[name]?.getD ""

private def takeErrors (session : Session) (path : String) : Session × Array FieldError :=
  match session.errors with
  | some e =>
    if e.path == path then
      ({ session with errors := none }, e.items)
    else
      ({ session with errors := none }, #[])
  | none => (session, #[])

private def takeNotice (session : Session) (path : String) : Session × String :=
  match session.notice with
  | some n =>
    if n.path == path then
      ({ session with notice := none }, n.text)
    else
      ({ session with notice := none }, "")
  | none => (session, "")

private def statusOf (n : Nat) : Status :=
  match n with
  | 200 => .ok
  | 303 => .seeOther
  | 304 => .notModified
  | 403 => .forbidden
  | 404 => .notFound
  | 405 => .methodNotAllowed
  | 413 => .payloadTooLarge
  | 415 => .unsupportedMediaType
  | 500 => .internalServerError
  | 503 => .serviceUnavailable
  | _ => .ok

private def applyHeaderList (builder : Response.Builder) (headers : Array (String × String)) :
    Response.Builder :=
  Id.run do
    let mut b := builder
    for (k, v) in headers do
      b := b.header! k v
    return b

private def writeText (app : App) (req : Request Body.Stream) (status : Status) (text : String) :
    ContextAsync (Response Body.Any) := do
  let headers ← match applyHeaders app.policy kindStaticAsset (isSecure req) false
      (some "text/plain; charset=utf-8") with
    | .ok h => pure h
    | .error e =>
      return ← (Response.withStatus .internalServerError |>.text e)
  let builder := applyHeaderList (Response.withStatus status) headers
  -- Prefer fromBytes: `.text`/`.html`/`.bytes` append a second Content-Type (breaks nosniff).
  builder.fromBytes text.toUTF8

private def writeRedirect (app : App) (req : Request Body.Stream) (location : String)
    (session : Session) : ContextAsync (Response Body.Any) := do
  let headers ← match applyHeaders app.policy kindDocument (isSecure req) true with
    | .ok h => pure h
    | .error e => return ← (Response.withStatus .internalServerError |>.text e)
  let cookie ← match sessionCookie app req session with
    | .ok c => pure c
    | .error e => return ← (Response.withStatus .internalServerError |>.text e)
  let builder :=
    applyHeaderList (Response.withStatus .seeOther) headers
      |>.header! "Set-Cookie" cookie
      |>.header! "Location" location
  builder.fromBytes ByteArray.empty

private def writePage (app : App) (req : Request Body.Stream) (view : View) (session : Session) :
    ContextAsync (Response Body.Any) := do
  let html := Pages.render app.pages view session (pathString req)
  let kind := if view.personal then kindSensitiveDocument else kindDocument
  let preloads := if kind == kindDocument then app.assets.preloads else #[]
  let headers ← match applyHeaders app.policy kind (isSecure req) true none preloads with
    | .ok h => pure h
    | .error e => return ← (Response.withStatus .internalServerError |>.text e)
  let cookie ← match sessionCookie app req session with
    | .ok c => pure c
    | .error e => return ← (Response.withStatus .internalServerError |>.text e)
  let mut builder :=
    applyHeaderList (Response.withStatus (statusOf view.status)) headers
      |>.header! "X-Robots-Tag" robotsTag
      |>.header! "Set-Cookie" cookie
  if kind == kindDocument then
    let etag ← strongEtag html.toUTF8
    builder := builder.header! "ETag" etag
    match req.line.headers.get? (Header.Name.ofString! "if-none-match") with
    | some v =>
      if v.value == etag then
        return ← (builder |>.status .notModified |>.fromBytes ByteArray.empty)
    | none => pure ()
  builder.fromBytes html.toUTF8

private def writeOutcome (app : App) (req : Request Body.Stream) (outcome : Outcome)
    (session : Session) : ContextAsync (Response Body.Any) := do
  match outcome with
  | .view v => writePage app req v session
  | .redirect loc => writeRedirect app req loc session
  | .raw status body contentType kind =>
    let headers ← match applyHeaders app.policy kind (isSecure req) false (some contentType) with
      | .ok h => pure h
      | .error e => return ← (Response.withStatus .internalServerError |>.text e)
    let mut builder := applyHeaderList (Response.withStatus status) headers
    if isDocument kind then
      builder := builder.header! "X-Robots-Tag" robotsTag
    builder.fromBytes body.toUTF8
  | .bytes status body contentType kind =>
    let headers ← match applyHeaders app.policy kind (isSecure req) false (some contentType) with
      | .ok h => pure h
      | .error e => return ← (Response.withStatus .internalServerError |>.text e)
    let builder := applyHeaderList (Response.withStatus status) headers
    builder.fromBytes body

private def returnToCheckAnswers (req : Request Body.Stream) : String :=
  if queryGet req "return" == "check-answers" then "check-answers" else ""

private def stepGet (step : Step) (session : Session) (req : Request Body.Stream) :
    Session × Outcome :=
  let (session, errors) := takeErrors session step.path
  (session, .view (stepView step session.application (returnToCheckAnswers req) errors))

private def stepPost (step : Step) (session : Session) (form : HashMap String String)
    (now : Nat) : Session × Outcome :=
  let errors :=
    if step.id == stepLicenceLength then validateLicenceLength (field form "licence-length")
    else if step.id == stepName then validateName (field form "full-name")
    else if step.id == stepDateOfBirth then
      validateDateOfBirth (field form "date-of-birth-day") (field form "date-of-birth-month")
        (field form "date-of-birth-year") now
    else if step.id == stepWhereYouWillFish then validateCountry (field form "country")
    else validateEmail (field form "email")
  let valid := errors.isEmpty
  let application :=
    if step.id == stepLicenceLength then
      saveLicence session.application (field form "licence-length") valid
    else if step.id == stepName then
      saveName session.application (field form "full-name") valid
    else if step.id == stepDateOfBirth then
      saveDate session.application (field form "date-of-birth-day") (field form "date-of-birth-month")
        (field form "date-of-birth-year") valid
    else if step.id == stepWhereYouWillFish then
      saveCountry session.application (field form "country") valid
    else
      saveEmail session.application (field form "email") valid
  let returning := field form "returnTo" == "check-answers"
  let session := { session with application }
  if !valid then
    let session := {
      session with
      errors := some { path := step.path, items := errors }
    }
    let loc := step.path ++ (if returning then "?return=check-answers" else "")
    (session, .redirect loc)
  else
    let session := { session with errors := none }
    if returning then
      (session, .redirect "/check-answers")
    else
      match nextStep step.id with
      | some n => (session, .redirect n.path)
      | none => (session, .redirect "/check-answers")

private def handle (app : App) (req : Request Body.Stream) (session : Session)
    (_body : String) (form : HashMap String String) : IO (Session × Outcome) := do
  let method := req.line.method
  let path := pathString req
  -- trailing slash redirect (except / and /assets/)
  if path.length > 1 && path.endsWith "/" && !path.startsWith "/assets/" then
    let location := path.dropEnd 1 |>.copy
    return (session, .redirect location)

  if path == "/health" && (method == .get || method == .head) then
    return (session, .raw .ok "ok" "text/plain; charset=utf-8" kindStaticAsset)
  if path == "/robots.txt" && (method == .get || method == .head) then
    return (session,
      .raw .ok "User-agent: *\nDisallow: /\n" "text/plain; charset=utf-8" kindStaticAsset)

  if path.startsWith "/assets/" && (method == .get || method == .head) then
    match ← resolve app.assets path with
    | none =>
      return (session, .raw .notFound "Not found" "text/plain; charset=utf-8" kindStaticAsset)
    | some (asset : ResolvedAsset) =>
      let bytes ← match asset.body? with
        | some b => pure b
        | none =>
          match asset.file? with
          | some f => IO.FS.readBinFile f
          | none => pure ByteArray.empty
      return (session, .bytes .ok bytes asset.contentType asset.kind)

  let isGet := method == .get || method == .head
  let isPost := method == .post

  if path == "/" && isGet then return (session, .view (startView langEn))
  if path == "/cy" && isGet then return (session, .view (startView langCy))
  if path == "/new-application" && isGet then
    return ({ session with application := newApplication }, .redirect "/")

  if path == "/check-answers" && isGet then
    let application := session.application
    if application.submitted then return (session, .redirect "/confirmation")
    match firstIncompleteStep application with
    | some s => return (session, .redirect s.path)
    | none => return (session, .view (checkAnswersView application))

  if path == "/check-answers" && isPost then
    let application := session.application
    if application.submitted then return (session, .redirect "/confirmation")
    match firstIncompleteStep application with
    | some s => return (session, .redirect s.path)
    | none =>
      let application := {
        application with
        submitted := true
        reference := referenceFor session.id
      }
      return ({ session with application }, .redirect "/confirmation")

  if path == "/confirmation" && isGet then
    if session.application.submitted then
      return (session, .view (confirmationView session.application))
    else
      return (session, .redirect "/")

  for step in steps do
    if path == step.path && isGet then
      return stepGet step session req
    if path == step.path && isPost then
      let now ← nowEpoch
      return stepPost step session form now

  if path == "/fees" && isGet then return (session, .view feesView)
  if path == "/help" && isGet then return (session, .view helpView)
  if path == "/guidance" && isGet then return (session, .view guidanceView)
  if path == "/accessibility" && isGet then return (session, .view accessibilityView)
  if path == "/about" && isGet then return (session, .view aboutView)

  if path == "/updates" && isGet then
    let requested := queryGet req "page"
    if requested != "" && requested != "1" && requested != "2" then
      return (session, .redirect "/updates")
    let page := if requested == "2" then 2 else 1
    return (session, .view (updatesView page))

  if path == "/cookies" && isGet then
    let (session, errors) := takeErrors session "/cookies"
    let (session, notice) := takeNotice session "/cookies"
    return (session, .view (cookiesView session.cookieChoice errors notice))

  if path == "/cookies" && isPost then
    let analytics := field form "analytics"
    let errors := validateCookieChoice analytics
    if !errors.isEmpty then
      return ({
        session with
        errors := some { path := "/cookies", items := errors }
        notice := none
      }, .redirect "/cookies")
    let choice := if analytics == "yes" then choiceAccept else choiceReject
    return ({
      session with
      cookieChoice := choice
      cookieBanner := ""
      errors := none
      notice := some { path := "/cookies", text := "Your cookie settings were saved" }
    }, .redirect "/cookies")

  if path == "/cookie-choices" && isPost then
    let choice := field form "cookies"
    let session :=
      if choice == choiceAccept || choice == choiceReject then
        { session with cookieChoice := choice, cookieBanner := choice }
      else if choice == "hide" then
        { session with cookieBanner := "" }
      else session
    return (session, .redirect (safeLocalPath (field form "returnPath")))

  if app.settings.demosEnabled then
    if path == "/components" && isGet then
      return (session, .view (componentsView app.library.catalogue))
    if path.startsWith "/components/" then
      let rest := path.drop "/components/".length |>.copy
      let parts := rest.splitOn "/"
      let name := parts[0]?.getD ""
      if parts.length == 1 && isGet then
        match ← app.library.fixtureSet name with
        | none => return (session, .view notFoundView)
        | some fixtures =>
          match selectFixture fixtures (some (queryGet req "fixture")) with
          | none => return (session, .view notFoundView)
          | some fixture =>
            let rendered := Render name fixture.options
            let parity := parityBanner (rendered == fixture.html)
            let info := describe name
            return (session, .view (componentView info fixture fixtures rendered parity))
      if parts.length == 2 && parts[1]! == "fixture" && isGet then
        match ← app.library.fixture name (some (queryGet req "fixture")) with
        | none => return (session, .view notFoundView)
        | some fixture =>
          return (session,
            .raw .ok fixture.html "text/html; charset=utf-8" kindDocument)
    if path == "/examples" && isGet then return (session, .view examplesView)
    if path == "/examples/exit-this-page" && isGet then return (session, .view exitThisPageView)
    if path == "/examples/service-unavailable" && isGet then return (session, .view unavailableView)
    if path == "/examples/problem-with-the-service" && isGet then
      return (session, .view (problemView 200))

  if isGet || isPost then
    return (session, .view notFoundView)
  return (session, .raw .methodNotAllowed "Method not allowed" "text/plain; charset=utf-8"
    kindStaticAsset)

private def csrfOk (session : Session) (form : HashMap String String) : Bool :=
  let token := field form "csrf"
  token != "" && session.csrf != "" && token == session.csrf

def onRequest (app : App) (req : Request Body.Stream) : ContextAsync (Response Body.Any) := do
  try
    let session ← openSession app req
    let method := req.line.method
    let body ←
      if method == .post then
        try
          (req.body.readAll (maximumSize := some maxBodyBytes.toUInt64) : ContextAsync String)
        catch _ =>
          return ← writeOutcome app req
            (.raw .payloadTooLarge "Payload too large" "text/plain; charset=utf-8" kindStaticAsset)
            session
      else
        pure ""
    if method == .post && body.toUTF8.size > maxBodyBytes then
      return ← writeOutcome app req
        (.raw .payloadTooLarge "Payload too large" "text/plain; charset=utf-8" kindStaticAsset)
        session
    let form := if method == .post then parseForm body else {}
    if method == .post then
      let ctype :=
        (req.line.headers.get? (Header.Name.ofString! "content-type")
          |>.map (·.value) |>.getD "").toLower
      if body.toUTF8.size > 0 &&
          !(ctype.startsWith "application/x-www-form-urlencoded" ||
            ctype.startsWith "multipart/form-data") then
        return ← writeOutcome app req
          (.raw .unsupportedMediaType "Unsupported media type" "text/plain; charset=utf-8"
            kindStaticAsset) session
      if !csrfOk session form then
        app.store.save session
        return ← writeOutcome app req (.view sessionExpiredView) session
    let (session, outcome) ← handle app req session body form
    app.store.save session
    writeOutcome app req outcome session
  catch _ =>
    let session ← openSession app req
    writeOutcome app req (.view (problemView 500)) session

instance : Handler App where
  onRequest := onRequest

private def bootLog (msg : String) : IO Unit := do
  let out ← IO.getStderr
  out.putStrLn msg
  out.flush

def boot (root : System.FilePath) : IO App := do
  bootLog "boot: load settings"
  let settings ← Config.load root
  bootLog "boot: load policy"
  let policy ← GovukExample.Baseline.load settings.policyFile
  bootLog "boot: load assets"
  let assets ← load settings.govukRoot settings.frontendAssets settings.stylesheet
  for msg in assets.missing do
    IO.eprintln msg
  bootLog "boot: create store"
  let store ← Store.create
  bootLog "boot: load library"
  let library ← Library.load settings.componentsRoot
  bootLog "boot: pages"
  let pages : Pages := {
    assets
    jsEnabledSnippet := policy.jsEnabledSnippet
    frontendVersion := settings.frontendVersion
    demosEnabled := settings.demosEnabled
  }
  bootLog "boot: done"
  return { settings, policy, assets, pages, store, library }

end GovukExample.App
