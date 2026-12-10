/-
  Page content builders for the fishing rod licence example.
-/

import Govuk.Params
import GovukExample.Catalogue
import GovukExample.Chrome
import GovukExample.Config
import GovukExample.Pages
import GovukExample.Service
import GovukExample.Session

namespace GovukExample.Views

open GovukExample.Catalogue
open GovukExample.Chrome
open GovukExample.Config
open GovukExample.Pages
open GovukExample.Service
open GovukExample.Session

private def crumbs (current : String) : Params :=
  newParams #[
    ("items", .arr #[
      vObj (newParams #[("text", vStr "Home"), ("href", vStr "/")]),
      vObj (newParams #[("text", vStr current)])
    ])
  ]

private def back (href : String) : Params :=
  newParams #[("text", vStr "Back"), ("href", vStr href)]

def startView (lang : String) : View :=
  let welsh := lang == langCy
  {
    template := "start"
    heading := if welsh then serviceNameCy else serviceName
    lang
    showFeedback := true
    context := newParams #[
      ("lede", vStr (if welsh then
        "Defnyddiwch y gwasanaeth hwn i wneud cais am drwydded i bysgota â gwialen."
        else "Use this service to apply for a licence to fish with a rod.")),
      ("timing", vStr (if welsh then "Mae'n cymryd tua 10 munud." else "Applying takes about 10 minutes.")),
      ("startButton", vObj (newParams #[
        ("text", vStr (if welsh then "Dechrau nawr" else "Start now")),
        ("href", vStr "/licence-length"),
        ("isStartButton", vBool true)
      ])),
      ("notification", vObj (newParams #[
        ("titleText", vStr (if welsh then "Pwysig" else "Important")),
        ("text", vStr (if welsh then
          "Mae trwydded wialen 2026 i 2027 ar gael nawr."
          else "The 2026 to 2027 rod licence is now available."))
      ])),
      ("warning", vObj (newParams #[
        ("text", vStr (if welsh then
          "Mae'n rhaid i chi gael trwydded wialen ddilys cyn i chi bysgota."
          else "You must have a valid rod licence before you fish.")),
        ("iconFallbackText", vStr (if welsh then "Rhybudd" else "Warning"))
      ])),
      ("inset", vObj (newParams #[
        ("text", vStr (if welsh then
          "Mae gweddill yr enghraifft hon yn Saesneg."
          else "You need to be 13 or over. This example does not take payment."))
      ])),
      ("details", vObj (newParams #[
        ("summaryText", vStr (if welsh then "Beth fydd ei angen arnoch" else "What you will need")),
        ("html", vStr (if welsh then
          "<ul class=\"govuk-list govuk-list--bullet\"><li>Hyd y drwydded</li><li>Eich enw llawn</li><li>Eich dyddiad geni</li><li>Y wlad lle byddwch yn pysgota</li><li>Eich cyfeiriad e-bost</li></ul>"
          else
          "<ul class=\"govuk-list govuk-list--bullet\"><li>How long you need the licence</li><li>Your full name</li><li>Your date of birth</li><li>The country where you will fish</li><li>Your email address</li></ul>"))
      ]))
    ]
  }

def stepView (step : Step) (application : Application) (returnTo : String)
    (errors : Array FieldError) : View :=
  let fields :=
    if step.id == stepLicenceLength then licenceFields application errors
    else if step.id == stepName then nameField application errors
    else if step.id == stepDateOfBirth then dateField application errors
    else if step.id == stepWhereYouWillFish then countryFields application errors
    else emailField application errors
  let ctx := Id.run do
    let mut c := fields
    match errorSummary errors with
    | some summary => c := c.set "errorSummary" (vObj summary)
    | none => pure ()
    if returnTo != "" then
      c := c.set "returnTo" (vStr returnTo)
    return c
  let backHref :=
    if returnTo == "check-answers" then "/check-answers"
    else match previousStep step.id with
      | some prev => prev.path
      | none => "/"
  {
    template := step.id
    heading := step.heading
    hasErrors := !errors.isEmpty
    personal := true
    backLink := some (back backHref)
    mainClasses := "govuk-main-wrapper--l"
    context := ctx
  }

def checkAnswersView (application : Application) : View :=
  {
    template := "check-answers"
    heading := "Check your answers"
    personal := true
    backLink := some (back "/email")
    context := newParams #[("rows", .arr (summaryRows application))]
  }

def confirmationView (application : Application) : View :=
  {
    template := "confirmation"
    heading := "Application complete"
    showFeedback := true
    personal := true
    context := newParams #[("panel", vObj (confirmationPanel application.reference))]
  }

def updatesView (page : Nat) : View :=
  let body :=
    if page == 2 then "There are no further fee changes planned in this example."
    else "Example fees for the 2026 to 2027 season are on the fees page."
  let pagination := newParams #[
    ("previous", if page == 2 then
      vObj (newParams #[("href", vStr "/updates")]) else .undef),
    ("next", if page == 1 then
      vObj (newParams #[("href", vStr "/updates?page=2")]) else .undef),
    ("items", .arr #[
      vObj (newParams #[
        ("number", number "1"),
        ("href", vStr "/updates"),
        ("current", vBool (page == 1))
      ]),
      vObj (newParams #[
        ("number", number "2"),
        ("href", vStr "/updates?page=2"),
        ("current", vBool (page == 2))
      ])
    ])
  ]
  {
    template := "updates"
    heading := "Service updates"
    breadcrumbs := some (crumbs "Service updates")
    context := newParams #[
      ("body", vStr body),
      ("pagination", vObj pagination)
    ]
  }

def feesView : View :=
  {
    template := "fees"
    heading := "Licence fees"
    breadcrumbs := some (crumbs "Licence fees")
    context := newParams #[("table", vObj feesTable)]
  }

def helpView : View :=
  {
    template := "help"
    heading := "Help"
    showFeedback := true
    breadcrumbs := some (crumbs "Help")
    context := newParams #[("accordion", vObj helpAccordion)]
  }

def guidanceView : View :=
  {
    template := "guidance"
    heading := "Guidance"
    breadcrumbs := some (crumbs "Guidance")
    context := newParams #[("tabs", vObj guidanceTabs)]
  }

def cookiesView (cookieChoice : String) (errors : Array FieldError) (notice : String) : View :=
  let fields := cookieFields cookieChoice errors
  let ctx := Id.run do
    let mut c := fields
    match errorSummary errors with
    | some summary => c := c.set "errorSummary" (vObj summary)
    | none => pure ()
    if notice != "" then
      c := c.set "notice" (vObj (newParams #[
        ("type", vStr "success"),
        ("titleText", vStr "Success"),
        ("text", vStr notice)
      ]))
    return c
  {
    template := "cookies"
    heading := "Cookies"
    personal := true
    breadcrumbs := some (crumbs "Cookies")
    hasErrors := !errors.isEmpty
    context := ctx
  }

def accessibilityView : View :=
  {
    template := "accessibility"
    heading := "Accessibility statement"
    showFeedback := true
    breadcrumbs := some (crumbs "Accessibility statement")
  }

def aboutView : View :=
  {
    template := "about"
    heading := "About this example"
    showFeedback := true
    breadcrumbs := some (crumbs "About this example")
  }

def componentsView (catalogue : Array ComponentInfo) : View :=
  let components := catalogue.map fun info =>
    vObj (newParams #[
      ("name", vStr info.name),
      ("title", vStr info.title),
      ("description", vStr info.description)
    ])
  {
    template := "components"
    heading := "Component catalogue"
    breadcrumbs := some (crumbs "Component catalogue")
    context := newParams #[("components", .arr components)]
  }

def componentView (info : ComponentInfo) (fixture : Fixture) (fixtures : Array Fixture)
    (rendered : String) (parity : Params) : View :=
  let fixtureLinks := fixtures.map fun f =>
    vObj (newParams #[
      ("name", vStr f.name),
      ("current", .bool (f.name == fixture.name))
    ])
  {
    template := "component"
    heading := info.title
    backLink := some (back "/components")
    context := newParams #[
      ("componentName", vStr info.name),
      ("componentTitle", vStr info.title),
      ("designSystemUrl", vStr info.url),
      ("description", vStr fixture.description),
      ("fixtureName", vStr fixture.name),
      ("fixtures", .arr fixtureLinks),
      ("rendered", safe rendered),
      ("parity", vObj parity)
    ]
  }

def examplesView : View :=
  {
    template := "examples"
    heading := "Example pages"
    breadcrumbs := some (crumbs "Example pages")
  }

def exitThisPageView : View :=
  {
    template := "exit-this-page"
    heading := "Exit this page"
    backLink := some (back "/examples")
    exitThisPage := some (newParams #[
      ("redirectUrl", vStr "https://www.bbc.co.uk/weather")
    ])
  }

def unavailableView : View :=
  {
    template := "unavailable"
    heading := "Sorry, the service is unavailable"
    backLink := some (back "/examples")
  }

def notFoundView : View :=
  {
    template := "not-found"
    status := 404
    heading := "Page not found"
  }

def problemView (status : Nat) : View :=
  {
    template := "problem"
    status
    heading := "Sorry, there is a problem with the service"
  }

def sessionExpiredView : View :=
  {
    template := "session-expired"
    status := 403
    heading := "Sorry, your session has expired"
  }

end GovukExample.Views
