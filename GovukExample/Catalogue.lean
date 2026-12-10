/-
  Component catalogue descriptions and fixture selection helpers.
-/

import Govuk.Params
import Lean.Data.Json
import Std.Data.HashMap

namespace GovukExample.Catalogue

open Lean
open Std

def designSystem : String := "https://design-system.service.gov.uk/components"
def labelsGuide : String := "https://design-system.service.gov.uk/get-started/labels-legends-headings/"

structure ComponentInfo where
  name : String
  title : String
  description : String
  url : String
deriving Repr, Inhabited

structure Fixture where
  name : String
  html : String
  options : Params
  hidden : Bool := false
deriving Inhabited

private def details : Array (String × String × String × Option String) := #[
  ("accordion", "Accordion", "Lets users show and hide sections of related content.", none),
  ("back-link", "Back link", "Link to the previous page in a journey.", none),
  ("breadcrumbs", "Breadcrumbs", "Helps users move between levels of a section.", none),
  ("button", "Button", "Starts or continues an action.", none),
  ("character-count", "Character count", "Shows how many characters are left in a textarea.", none),
  ("checkboxes", "Checkboxes", "Lets users select one or more options.", none),
  ("cookie-banner", "Cookie banner", "Asks users to accept or reject analytics cookies.", none),
  ("date-input", "Date input", "Asks users for a date they already know.", none),
  ("details", "Details", "Hides content that only some users need.", none),
  ("error-message", "Error message", "Tells users how to fix a field that failed validation.", none),
  ("error-summary", "Error summary", "Summarises form errors at the top of the page.", none),
  ("exit-this-page", "Exit this page",
    "Lets users leave a page quickly. For services where someone may be in danger.", none),
  ("feedback", "Feedback", "Asks users what they think of a page. Trial component in Frontend 6.5.", none),
  ("fieldset", "Fieldset", "Groups related form fields, such as an address.", none),
  ("file-upload", "File upload", "Lets users select a file to upload.", none),
  ("footer", "Footer", "Page footer with Open Government Licence and Crown copyright.", none),
  ("generic-header", "Generic header",
    "Header for services that are not branded as GOV.UK. Shown in the catalogue only.",
    some "https://design-system.service.gov.uk/styles/page-template/"),
  ("header", "Header", "The GOV.UK masthead.", none),
  ("hint", "Hint",
    "Extra help for a form field. Form controls include it; the catalogue shows it on its own.",
    some labelsGuide),
  ("input", "Text input", "Lets users enter a single line of text.",
    some (designSystem ++ "/text-input/")),
  ("inset-text", "Inset text", "Draws attention to important content on the page.", none),
  ("label", "Label",
    "Labels a form field. Form controls include it; the catalogue shows it on its own.",
    some labelsGuide),
  ("language-navigation", "Language navigation",
    "Lets users switch between languages. Trial component in Frontend 6.5.", none),
  ("notification-banner", "Notification banner",
    "Tells users about something that affects the whole service.", none),
  ("pagination", "Pagination", "Splits a long list across pages.", none),
  ("panel", "Panel", "Confirms a transaction is complete.", none),
  ("password-input", "Password input",
    "Lets users enter a password, with a control to show or hide it.", none),
  ("phase-banner", "Phase banner", "Shows users that the service is still being tried out.", none),
  ("radios", "Radios", "Lets users select one option from a list.", none),
  ("select", "Select", "Lets users choose one option from a long list.", none),
  ("service-navigation", "Service navigation", "Shows the service name under the GOV.UK masthead.", none),
  ("skip-link", "Skip link", "Lets keyboard users skip to the main content.", none),
  ("summary-list", "Summary list", "Summarises answers so users can check them.", none),
  ("table", "Table", "Shows information in rows and columns.", none),
  ("tabs", "Tabs",
    "Lets users switch between related views. Content stays in the page without JavaScript.", none),
  ("tag", "Tag", "Shows a short status, such as on a task list.", none),
  ("task-list", "Task list", "Shows the tasks in an application and whether they are done.", none),
  ("textarea", "Textarea",
    "Lets users enter more than one line of text. This service uses character count, which includes a textarea.",
    none),
  ("warning-text", "Warning text", "Tells users about something important before they continue.", none)
]

def titleFromKebab (name : String) : String :=
  String.intercalate " "
    ((name.splitOn "-").map fun part =>
      match part.toList with
      | [] => ""
      | c :: rest => String.ofList (c.toUpper :: rest))

def describe (name : String) : ComponentInfo :=
  match details.find? (·.1 == name) with
  | some (_, title, description, url?) =>
    {
      name
      title
      description
      url := url?.getD (designSystem ++ "/" ++ name ++ "/")
    }
  | none =>
    {
      name
      title := titleFromKebab name
      description := "GOV.UK Frontend component."
      url := designSystem ++ "/" ++ name ++ "/"
    }

def describedNames : Array String :=
  details.map (·.1)

def parityBanner (matched : Bool) : Params :=
  if matched then
    newParams #[
      ("type", vStr "success"),
      ("titleText", vStr "HTML matches the fixture"),
      ("text", vStr "The macro output is the same as the official fixture HTML.")
    ]
  else
    newParams #[
      ("titleText", vStr "HTML does not match the fixture"),
      ("text", vStr "The macro output is different from the official fixture HTML.")
    ]

def selectFixture (fixtures : Array Fixture) (requested : Option String) : Option Fixture :=
  match requested with
  | some name =>
    if name != "" then fixtures.find? (·.name == name)
    else
      match fixtures.find? (!·.hidden) with
      | some f => some f
      | none => fixtures[0]?
  | none =>
    match fixtures.find? (!·.hidden) with
    | some f => some f
    | none => fixtures[0]?

private def validName (name : String) : Bool :=
  !name.isEmpty && name.all fun c =>
    ('a' ≤ c && c ≤ 'z') || ('0' ≤ c && c ≤ '9') || c == '-'

/-- Minimal fixture loader: reads fixtures.json and keeps html + name + hidden. Options stay empty. -/
def loadFixtures (componentsRoot : System.FilePath) (name : String) : IO (Array Fixture) := do
  unless validName name do return #[]
  let file := componentsRoot / name / "fixtures.json"
  unless ← file.pathExists do return #[]
  let raw ← IO.FS.readFile file
  match Json.parse raw with
  | .error _ => return #[]
  | .ok j =>
    match j.getObjVal? "fixtures" with
    | .error _ => return #[]
    | .ok (.arr arr) =>
      return arr.filterMap fun item =>
        match item.getObjValAs? String "name", item.getObjValAs? String "html" with
        | .ok n, .ok html =>
          let hidden :=
            match item.getObjValAs? Bool "hidden" with
            | .ok b => b
            | _ => false
          some { name := n, html, options := Params.empty, hidden }
        | _, _ => none
    | .ok _ => return #[]

structure Library where
  componentsRoot : System.FilePath
  names : Array String
  cache : IO.Ref (HashMap String (Array Fixture))

def Library.load (componentsRoot : System.FilePath) : IO Library := do
  let entries ← componentsRoot.readDir
  let names :=
    (entries.filterMap fun e =>
      if validName e.fileName then some e.fileName else none).qsort (· < ·)
  let cache ← IO.mkRef ({} : HashMap String (Array Fixture))
  return { componentsRoot, names, cache }

def Library.fixtureSet (self : Library) (name : String) : IO (Option (Array Fixture)) := do
  let cache ← self.cache.get
  match cache[name]? with
  | some fs => return some fs
  | none =>
    let fs ← loadFixtures self.componentsRoot name
    if fs.isEmpty then return none
    self.cache.modify (·.insert name fs)
    return some fs

def Library.fixture (self : Library) (name : String) (fixtureName : Option String) :
    IO (Option Fixture) := do
  match ← self.fixtureSet name with
  | none => return none
  | some fs => return selectFixture fs fixtureName

def Library.catalogue (self : Library) : Array ComponentInfo :=
  self.names.map describe

end GovukExample.Catalogue
