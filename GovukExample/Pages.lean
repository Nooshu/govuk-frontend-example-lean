/-
  HTML page shell around Govuk.Render components.
-/

import Govuk.Params
import Govuk.Render
import GovukExample.Assets
import GovukExample.Chrome
import GovukExample.Config
import GovukExample.Session

namespace GovukExample.Pages

open Govuk.Render
open GovukExample.Assets
open GovukExample.Chrome
open GovukExample.Config
open GovukExample.Session

structure View where
  template : String
  status : Nat := 200
  heading : String
  hasErrors : Bool := false
  lang : String := langEn
  backLink : Option Params := none
  breadcrumbs : Option Params := none
  mainClasses : String := ""
  showFeedback : Bool := false
  personal : Bool := false
  exitThisPage : Option Params := none
  context : Params := Params.empty
deriving Inhabited

structure Pages where
  assets : Assets
  jsEnabledSnippet : String
  frontendVersion : String
  demosEnabled : Bool

def escapeHtml (text : String) : String :=
  text.replace "&" "&amp;" |>.replace "<" "&lt;" |>.replace ">" "&gt;"
    |>.replace "\"" "&quot;" |>.replace "'" "&#39;"

/-- RFC 3986 query escape (UTF-8 bytes; unreserved characters stay literal). -/
def queryEscape (text : String) : String :=
  Id.run do
    let hex := "0123456789ABCDEF".toList.toArray
    let mut out := ""
    for b in text.toUTF8 do
      let c := Char.ofNat b.toNat
      if ('A' ≤ c && c ≤ 'Z') || ('a' ≤ c && c ≤ 'z') || ('0' ≤ c && c ≤ '9')
          || c == '-' || c == '.' || c == '_' || c == '~' then
        out := out.push c
      else
        let n := b.toNat
        out := out.push '%' |>.push hex[n / 16]! |>.push hex[n % 16]!
    return out

def pageTitle (heading serviceName : String) (hasErrors : Bool) : String :=
  let titlePrefix := if hasErrors then "Error: " else ""
  if heading == serviceName then s!"{titlePrefix}{serviceName} – GOV.UK"
  else s!"{titlePrefix}{heading} – {serviceName} – GOV.UK"

private def containsSubstr (s needle : String) : Bool :=
  Id.run do
    let mut i := 0
    while i + needle.length ≤ s.length do
      if (s.drop i |>.take needle.length |>.copy) == needle then return true
      i := i + 1
    return false

def safeLocalPath (value : String) : String :=
  if value.isEmpty || !value.startsWith "/" || value.startsWith "//" ||
      containsSubstr value "://" || value.contains '\\' ||
      value.contains '\r' || value.contains '\n' then
    "/"
  else value

private def component (name : String) (params : Params := Params.empty) : String :=
  MustRender name params

private def columns (width : String) (parts : Array String) : String :=
  let inner := parts.map (fun p => "        " ++ p)
  String.intercalate "\n"
    (["<div class=\"govuk-grid-row\">",
      s!"      <div class=\"govuk-grid-column-{width}\">"] ++
      inner.toList ++
      ["      </div>", "    </div>"])

private def twoThirds (parts : Array String) : String := columns "two-thirds" parts
private def fullWidth (parts : Array String) : String := columns "full" parts

private def headingHtml (pageHeading : String) : String :=
  s!"<h1 class=\"govuk-heading-l\">{escapeHtml pageHeading}</h1>"

private def bodyP (html : String) : String :=
  s!"<p class=\"govuk-body\">{html}</p>"

private def continueButton : String :=
  component "button" (newParams #[("text", vStr "Continue")])

private def ctxGet (ctx : Params) (key : String) : Params :=
  (ctx.get key).asParams

private def ctxStr (ctx : Params) (key : String) : String :=
  match ctx.get key with
  | .str s => s
  | .safe s => s
  | _ => ""

private def ctxHas (ctx : Params) (key : String) : Bool :=
  !(ctx.get key).isUndef

private def questionForm (csrf : String) (ctx : Params) (fields : Array String) : String :=
  Id.run do
    let mut parts : Array String := #[]
    if ctxHas ctx "errorSummary" then
      parts := parts.push (component "error-summary" (ctxGet ctx "errorSummary"))
    let mut form : Array String := #[
      s!"<input type=\"hidden\" name=\"csrf\" value=\"{escapeHtml csrf}\">"
    ]
    let returnTo := ctxStr ctx "returnTo"
    if returnTo != "" then
      form := form.push
        s!"<input type=\"hidden\" name=\"returnTo\" value=\"{escapeHtml returnTo}\">"
    form := form ++ fields
    parts := parts.push <|
      String.intercalate "\n"
        (["<form method=\"post\" novalidate>"] ++
          (form.map (fun f => "          " ++ f)).toList ++
          ["        </form>"])
    return twoThirds parts

private def startContent (page : View) (demosEnabled : Bool) (_csrf : String) : String :=
  Id.run do
    let ctx := page.context
    let mut parts : Array String := #[
      component "notification-banner" (ctxGet ctx "notification"),
      s!"<h1 class=\"govuk-heading-xl\">{escapeHtml page.heading}</h1>",
      s!"<p class=\"govuk-body-l\">{escapeHtml (ctxStr ctx "lede")}</p>",
      component "button" (ctxGet ctx "startButton"),
      bodyP (escapeHtml (ctxStr ctx "timing")),
      component "warning-text" (ctxGet ctx "warning"),
      component "inset-text" (ctxGet ctx "inset"),
      component "details" (ctxGet ctx "details")
    ]
    if demosEnabled then
      let welsh := page.lang == langCy
      parts := parts.push
        (s!"<h2 class=\"govuk-heading-m\">{if welsh then "Rhagolygon datblygwyr" else "Developer previews"}</h2>")
      parts := parts.push (bodyP
        (if welsh then
          "<a class=\"govuk-link\" href=\"/components\">Rhagolwg o gydrannau GOV.UK</a> — tudalen ar wahân ar gyfer pob cydran, wedi’i rendro gan y llyfrgell Lean."
         else
          "<a class=\"govuk-link\" href=\"/components\">Preview GOV.UK components</a> — a separate page for each component, rendered by this service’s Lean library."))
    return twoThirds parts

private def contentFor (self : Pages) (view : View) (csrf : String) : String :=
  let ctx := view.context
  match view.template with
  | "start" => startContent view self.demosEnabled csrf
  | "licence-length" =>
    questionForm csrf ctx #[component "radios" (ctxGet ctx "radios"), continueButton]
  | "name" =>
    questionForm csrf ctx #[component "input" (ctxGet ctx "fullName"), continueButton]
  | "date-of-birth" =>
    questionForm csrf ctx #[component "date-input" (ctxGet ctx "dateOfBirth"), continueButton]
  | "where-you-will-fish" =>
    questionForm csrf ctx #[component "radios" (ctxGet ctx "radios"), continueButton]
  | "email" =>
    questionForm csrf ctx #[component "input" (ctxGet ctx "email"), continueButton]
  | "check-answers" =>
    questionForm csrf ctx #[
      headingHtml view.heading,
      component "summary-list" (newParams #[("rows", ctx.get "rows")]),
      component "button" (newParams #[("text", vStr "Accept and continue")])
    ]
  | "confirmation" =>
    twoThirds #[
      component "panel" (ctxGet ctx "panel"),
      bodyP "This is a fictional example. Nobody will send you a fishing rod licence.",
      bodyP "<a class=\"govuk-link\" href=\"/components\">Back to the component list</a>"
    ]
  | "fees" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "These are example fees for this service. A live service would take payment after you check your answers.",
      component "table" (ctxGet ctx "table")
    ]
  | "help" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "Help for this example service.",
      component "accordion" (ctxGet ctx "accordion")
    ]
  | "guidance" =>
    fullWidth #[headingHtml view.heading, component "tabs" (ctxGet ctx "tabs")]
  | "accessibility" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "This is an example service, not a live government service. It is built with the GOV.UK Design System and GOV.UK Frontend so pages can be used with a keyboard, screen reader, and without JavaScript.",
      bodyP "Using this example does not replace an accessibility audit or an accessibility statement for a real service.",
      bodyP "<a class=\"govuk-link\" href=\"https://design-system.service.gov.uk/accessibility/\">Read about accessibility in the GOV.UK Design System</a>."
    ]
  | "about" =>
    Id.run do
      let mut links : Array (String × String) := #[
        ("/", "Start page"),
        ("/licence-length", "Apply for a fishing rod licence"),
        ("/fees", "Licence fees"),
        ("/help", "Help"),
        ("/guidance", "Guidance")
      ]
      if self.demosEnabled then
        links := links.push ("/components", "Component catalogue")
        links := links.push ("/examples", "Example pages")
      let lis := links.map fun (href, text) =>
        s!"<li><a class=\"govuk-link\" href=\"{href}\">{escapeHtml text}</a></li>"
      return twoThirds #[
        headingHtml view.heading,
        bodyP s!"This is the Lean specialised line of the GDS-compliant GOV.UK Frontend example. Component HTML comes from native Lean renderers that track Frontend macros for version {escapeHtml self.frontendVersion}.",
        bodyP "Node is used only to pin govuk-frontend, compile Sass, and run shared baseline tests — not to render HTML at request time.",
        "<h2 class=\"govuk-heading-m\">In this example</h2>",
        "<ul class=\"govuk-list govuk-list--bullet\">",
        String.intercalate "\n" lis.toList,
        "</ul>"
      ]
  | "updates" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP (escapeHtml (ctxStr ctx "body")),
      component "pagination" (ctxGet ctx "pagination")
    ]
  | "cookies" =>
    let fields := #[
      component "radios" (ctxGet ctx "radios"),
      component "button" (newParams #[("text", vStr "Save cookie settings")])
    ]
    if ctxHas ctx "notice" then
      let notice := component "notification-banner" (ctxGet ctx "notice")
      let form := questionForm csrf ctx (#[headingHtml view.heading] ++ fields)
      twoThirds #[notice] ++ "\n" ++ form
    else
      questionForm csrf ctx (#[headingHtml view.heading] ++ fields)
  | "components" =>
    let items :=
      match ctx.get "components" with
      | .arr arr => arr
      | _ => #[]
    let lis := items.filterMap fun v =>
      match v with
      | .obj entries =>
        let get (k : String) :=
          match entries.find? (·.1 == k) with
          | some (_, .str s) => s
          | _ => ""
        some s!"<li><a class=\"govuk-link\" href=\"/components/{get "name"}\"><strong>{escapeHtml (get "title")}</strong></a> — {escapeHtml (get "description")}</li>"
      | _ => none
    twoThirds #[
      headingHtml view.heading,
      bodyP s!"GOV.UK Frontend {escapeHtml self.frontendVersion} components rendered by this Lean service.",
      bodyP "This page lists links only — each component page shows versions (fixtures) and a live preview.",
      "<ul class=\"govuk-list\">",
      String.intercalate "\n" lis.toList,
      "</ul>"
    ]
  | "component" =>
    Id.run do
      let title := ctxStr ctx "componentTitle"
      let name := ctxStr ctx "componentName"
      let fixtureName := ctxStr ctx "fixtureName"
      let rendered := ctxStr ctx "rendered"
      let designUrl := ctxStr ctx "designSystemUrl"
      let description := ctxStr ctx "description"
      let displayTitle := if title != "" then title else view.heading
      let mut parts : Array String := #[
        headingHtml displayTitle,
        bodyP s!"Preview of the Lean renderer for this component. Choose a version below to compare the Lean HTML with the official fixture from GOV.UK Frontend {escapeHtml self.frontendVersion}.",
        bodyP s!"<a class=\"govuk-link\" href=\"{escapeHtml designUrl}\">{escapeHtml displayTitle} on the GOV.UK Design System</a>",
        s!"<h2 class=\"govuk-heading-m\">Current version: {escapeHtml fixtureName}</h2>",
        component "notification-banner" (ctxGet ctx "parity")
      ]
      if description != "" then
        parts := parts.push (component "inset-text" (newParams #[("text", vStr description)]))
      parts := parts.push <| String.intercalate "\n" [
        "<div class=\"app-component-preview\">",
        "          <h3 class=\"govuk-heading-s\">Component preview</h3>",
        "          <div class=\"app-component-preview__frame\">",
        s!"            {rendered}",
        "          </div>",
        "        </div>"
      ]
      let fixtureItems :=
        match ctx.get "fixtures" with
        | .arr arr => arr
        | _ => #[]
      let versionLinks := fixtureItems.filterMap fun v =>
        match v with
        | .obj entries =>
          let getStr (k : String) :=
            match entries.find? (·.1 == k) with
            | some (_, .str s) => s
            | _ => ""
          let current :=
            match entries.find? (·.1 == "current") with
            | some (_, .bool b) => b
            | _ => false
          let label := escapeHtml (getStr "name")
          let fixtureQ := queryEscape (getStr "name")
          some <|
            if current then
              String.intercalate "\n" [
                "<li>",
                s!"              <strong aria-current=\"true\">{label}</strong>",
                s!"              {component "tag" (newParams #[("text", vStr "Current")])}",
                "            </li>"
              ]
            else
              String.intercalate "\n" [
                "<li>",
                s!"              <a class=\"govuk-link\" href=\"/components/{escapeHtml name}?fixture={escapeHtml fixtureQ}\">{label}</a>",
                "            </li>"
              ]
        | _ => none
      parts := parts.push "<h2 class=\"govuk-heading-m\">Versions (Fixtures)</h2>"
      parts := parts.push <| String.intercalate "\n" ([
        "<nav aria-label=\"Versions\">",
        "          <ul class=\"govuk-list\">"
      ] ++ versionLinks.toList.map (fun l => "            " ++ l) ++ [
        "          </ul>",
        "        </nav>"
      ])
      return fullWidth parts
  | "examples" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "Pages that demonstrate uncommon GOV.UK patterns.",
      "<ul class=\"govuk-list govuk-list--bullet\">",
      "<li><a class=\"govuk-link\" href=\"/examples/exit-this-page\">Exit this page</a></li>",
      "<li><a class=\"govuk-link\" href=\"/examples/problem-with-the-service\">Problem with the service</a></li>",
      "<li><a class=\"govuk-link\" href=\"/examples/service-unavailable\">Service unavailable</a></li>",
      "<li><a class=\"govuk-link\" href=\"/this-page-does-not-exist\">Page not found</a></li>",
      "</ul>"
    ]
  | "exit-this-page" =>
    twoThirds #[
      headingHtml view.heading,
      component "warning-text" (newParams #[
        ("text", vStr "Use this component only on services where someone may be in danger."),
        ("iconFallbackText", vStr "Warning")
      ]),
      component "inset-text" (newParams #[
        ("text", vStr "This example redirects to the BBC Weather homepage.")
      ]),
      bodyP "The Exit this page button is placed first in the body so it is available immediately."
    ]
  | "unavailable" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "You will be able to use the service later.",
      bodyP "We have not saved your answers."
    ]
  | "problem" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "Try again later.",
      bodyP "We have not saved your answers."
    ]
  | "not-found" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "If you typed the web address, check it is correct.",
      bodyP "If you pasted the web address, check you copied the entire address.",
      bodyP "<a class=\"govuk-link\" href=\"/\">Go to the start page</a>."
    ]
  | "session-expired" =>
    twoThirds #[
      headingHtml view.heading,
      bodyP "We have not saved your answers.",
      component "button" (newParams #[
        ("text", vStr "Start again"),
        ("href", vStr "/new-application")
      ])
    ]
  | _ => bodyP "Unknown page."

def render (self : Pages) (view : View) (session : Session) (currentPath : String) : String :=
  Id.run do
    if view.backLink.isSome && view.breadcrumbs.isSome then
      panic! s!"pages: '{view.template}' sets both a back link and breadcrumbs"
    let welsh := view.lang == langCy
    let title := pageTitle view.heading (if welsh then serviceNameCy else serviceName) view.hasErrors
    let content := contentFor self view session.csrf
    let mut body : Array String := #[s!"<script>{self.jsEnabledSnippet}</script>"]
    match view.exitThisPage with
    | some p => body := body.push (component "exit-this-page" p)
    | none => pure ()
    body := body.push (component "skip-link" (newParams #[
      ("href", vStr "#main-content"),
      ("text", vStr (if welsh then "Neidio i'r prif gynnwys" else "Skip to main content"))
    ]))
    match cookieBanner session with
    | some banner =>
      body := body.push <| String.intercalate "\n" [
        "<form method=\"post\" action=\"/cookie-choices\" novalidate>",
        s!"      <input type=\"hidden\" name=\"csrf\" value=\"{escapeHtml session.csrf}\">",
        s!"      <input type=\"hidden\" name=\"returnPath\" value=\"{escapeHtml (safeLocalPath currentPath)}\">",
        "      " ++ component "cookie-banner" banner,
        "    </form>"
      ]
    | none => pure ()
    body := body.push <| String.intercalate "\n" [
      "<header class=\"govuk-template__header\">",
      "      " ++ component "header" (newParams #[("homepageUrl", vStr (if welsh then "/cy" else "/"))]),
      "      " ++ component "service-navigation" (serviceNavigation view.lang),
      "    </header>"
    ]
    let mut width : Array String := #[component "phase-banner" (phaseBanner view.lang)]
    match view.backLink with
    | some p => width := width.push (component "back-link" p)
    | none => pure ()
    match view.breadcrumbs with
    | some p => width := width.push (component "breadcrumbs" p)
    | none => pure ()
    let mainClasses := if view.mainClasses.isEmpty then "" else " " ++ view.mainClasses
    width := width.push <| String.intercalate "\n" [
      s!"<main class=\"govuk-main-wrapper{mainClasses}\" id=\"main-content\">",
      "        " ++ component "notification-banner" (demoBanner view.lang),
      "        " ++ content,
      "      </main>"
    ]
    body := body.push <|
      String.intercalate "\n"
        (["<div class=\"govuk-width-container\">"] ++
          (width.map (fun p => "      " ++ p)).toList ++
          ["    </div>"])
    let mut footerParts : Array String := #[component "footer" (footer view.lang self.demosEnabled)]
    if view.showFeedback then
      footerParts := #[component "feedback" feedback] ++ footerParts
    body := body.push <|
      String.intercalate "\n"
        (["<footer class=\"govuk-template__footer\">"] ++
          (footerParts.map (fun p => "      " ++ p)).toList ++
          ["    </footer>"])
    body := body.push
      s!"<script type=\"module\" src=\"{escapeHtml self.assets.appModuleHref}\"></script>"
    return String.intercalate "\n"
      (["<!DOCTYPE html>",
        s!"<html lang=\"{escapeHtml view.lang}\" class=\"govuk-template\">",
        "  <head>",
        "    <meta charset=\"utf-8\">",
        s!"    <title>{escapeHtml title}</title>",
        "    <meta name=\"viewport\" content=\"width=device-width, initial-scale=1, viewport-fit=cover\">",
        "    <meta name=\"theme-color\" content=\"#1d70b8\">",
        s!"    <link rel=\"stylesheet\" href=\"{escapeHtml self.assets.stylesheetHref}\">",
        "    <meta name=\"robots\" content=\"noindex, nofollow\">",
        "    <link rel=\"icon\" sizes=\"48x48\" href=\"/assets/images/favicon.ico\">",
        "    <link rel=\"icon\" sizes=\"any\" href=\"/assets/images/favicon.svg\" type=\"image/svg+xml\">",
        "    <link rel=\"mask-icon\" href=\"/assets/images/govuk-icon-mask.svg\" color=\"#1d70b8\">",
        "    <link rel=\"apple-touch-icon\" href=\"/assets/images/govuk-icon-180.png\">",
        "    <link rel=\"manifest\" href=\"/assets/manifest.json\">",
        "  </head>",
        "  <body class=\"govuk-template__body\">"] ++
        (body.map (fun p => "    " ++ p)).toList ++
        ["  </body>", "</html>\n"])

end GovukExample.Pages
