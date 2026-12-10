/-
  Fishing rod licence journey: steps, validation, saving answers, and component options.
-/

import Govuk.Params

namespace GovukExample.Service

def stepLicenceLength : String := "licence-length"
def stepName : String := "name"
def stepDateOfBirth : String := "date-of-birth"
def stepWhereYouWillFish : String := "where-you-will-fish"
def stepEmail : String := "email"

structure OptionItem where
  value : String
  text : String
deriving Repr, BEq, Inhabited

structure FeeRow where
  text : String
  fee : String
deriving Repr, BEq, Inhabited

structure Step where
  id : String
  path : String
  heading : String
deriving Repr, BEq, Inhabited

structure Application where
  licenceLength : String := ""
  fullName : String := ""
  day : String := ""
  month : String := ""
  year : String := ""
  country : String := ""
  email : String := ""
  submitted : Bool := false
  reference : String := ""
  completed : Array String := #[]
deriving Repr, Inhabited, BEq

structure FieldError where
  field : String
  href : String
  text : String
deriving Repr, BEq, Inhabited

def countries : Array OptionItem := #[
  { value := "England", text := "England" },
  { value := "Wales", text := "Wales" },
  { value := "Scotland", text := "Scotland" }
]

def licenceLengths : Array OptionItem := #[
  { value := "1-day", text := "1 day" },
  { value := "8-days", text := "8 days" },
  { value := "12-months", text := "12 months" }
]

def licenceFees : Array FeeRow := #[
  { text := "1 day", fee := "£7.10" },
  { text := "8 days", fee := "£14.20" },
  { text := "12 months", fee := "£36.80" }
]

def steps : Array Step := #[
  { id := stepLicenceLength, path := "/licence-length", heading := "How long do you need the licence for?" },
  { id := stepName, path := "/name", heading := "What is your full name?" },
  { id := stepDateOfBirth, path := "/date-of-birth", heading := "What is your date of birth?" },
  { id := stepWhereYouWillFish, path := "/where-you-will-fish", heading := "Where will you fish?" },
  { id := stepEmail, path := "/email", heading := "What is your email address?" }
]

def labelFor (options : Array OptionItem) (value : String) : String :=
  match options.find? (·.value == value) with
  | some o => o.text
  | none => value

def stepById (id : String) : Option Step :=
  steps.find? (·.id == id)

def stepByPath (path : String) : Option Step :=
  steps.find? (·.path == path)

def nextStep (id : String) : Option Step :=
  match steps.findIdx? (·.id == id) with
  | none => none
  | some i =>
    if i + 1 < steps.size then some steps[i + 1]! else none

def previousStep (id : String) : Option Step :=
  match steps.findIdx? (·.id == id) with
  | none => none
  | some i => if i = 0 then none else some steps[i - 1]!

def newApplication : Application := {}

def isCompleted (application : Application) (id : String) : Bool :=
  application.completed.any (· == id)

def firstIncompleteStep (application : Application) : Option Step :=
  steps.find? fun s => !isCompleted application s.id

def clean (value : String) : String :=
  value.trimAscii.copy

private def mkError (field href text : String) : FieldError :=
  { field, href, text }

def validateLicenceLength (value : String) : Array FieldError :=
  if licenceLengths.any (·.value == value) then #[]
  else #[mkError "licence-length" "#licence-length" "Select how long you need the licence for"]

def validateName (fullName : String) : Array FieldError :=
  let length := (clean fullName).length
  if length < 2 then #[mkError "full-name" "#full-name" "Enter your full name"]
  else if length > 100 then #[mkError "full-name" "#full-name" "Full name must be 100 characters or fewer"]
  else #[]

private def isLeap (year : Nat) : Bool :=
  (year % 4 == 0 && year % 100 != 0) || year % 400 == 0

private def daysInMonth (year month : Nat) : Nat :=
  if month == 2 then if isLeap year then 29 else 28
  else if month == 4 || month == 6 || month == 9 || month == 11 then 30
  else 31

private def compareDates (l r : Nat × Nat × Nat) : Int :=
  if l.1 != r.1 then (l.1 : Int) - (r.1 : Int)
  else if l.2.1 != r.2.1 then (l.2.1 : Int) - (r.2.1 : Int)
  else (l.2.2 : Int) - (r.2.2 : Int)

private def ageOn (born today : Nat × Nat × Nat) : Nat :=
  let age := today.1 - born.1
  let monthDelta : Int := (today.2.1 : Int) - (born.2.1 : Int)
  if monthDelta < 0 || (monthDelta == 0 && today.2.2 < born.2.2) then age - 1 else age

/-- UTC calendar date from Unix epoch seconds. -/
def utcYmd (epoch : Nat) : Nat × Nat × Nat :=
  -- Algorithm from civil_from_days (Howard Hinnant), days since 1970-01-01.
  let z : Nat := (epoch / 86400) + 719468
  let era : Nat := z / 146097
  let doe : Nat := z - era * 146097
  let yoe : Nat := (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
  let y : Nat := yoe + era * 400
  let doy : Nat := doe - (365 * yoe + yoe / 4 - yoe / 100)
  let mp : Nat := (5 * doy + 2) / 153
  let d : Nat := doy - (153 * mp + 2) / 5 + 1
  let m : Nat := if mp < 10 then mp + 3 else mp - 9
  let y' : Nat := if m ≤ 2 then y + 1 else y
  (y', m, d)

def validateDateOfBirth (day month year : String) (now : Nat) : Array FieldError :=
  let fail (text : String) := #[mkError "date-of-birth" "#date-of-birth-day" text]
  let day := clean day
  let month := clean month
  let year := clean year
  if day == "" || month == "" || year == "" then
    fail "Enter your date of birth"
  else
    match day.toNat?, month.toNat?, year.toNat? with
    | some d, some m, some y =>
      if !(day.all Char.isDigit && day.length ≤ 2) ||
         !(month.all Char.isDigit && month.length ≤ 2) ||
         !(year.all Char.isDigit && year.length == 4) then
        fail "Enter a real date of birth"
      else if m < 1 || m > 12 || d < 1 || d > daysInMonth y m then
        fail "Enter a real date of birth"
      else
        let today := utcYmd now
        let born := (y, m, d)
        if compareDates born today > 0 then
          fail "Date of birth must be in the past"
        else if ageOn born today < 13 then
          fail "You must be at least 13 to use this example"
        else #[]
    | _, _, _ => fail "Enter a real date of birth"

def validateCountry (country : String) : Array FieldError :=
  if countries.any (·.value == country) then #[]
  else #[mkError "country" "#country" "Select where you will fish"]

private def isAsciiWs (c : Char) : Bool :=
  c == ' ' || c == '\t' || c == '\n' || c == '\x0c' || c == '\r'

private def emailOk (email : String) : Bool :=
  let s := clean email
  match s.splitOn "@" with
  | [localPart, rest] =>
    match rest.splitOn "." with
    | domain :: (_ :: _) =>
      let bad (t : String) := t.isEmpty || t.any fun c => isAsciiWs c || c == '@'
      !bad localPart && !bad domain && !(rest.any fun c => isAsciiWs c || c == '@')
    | _ => false
  | _ => false

def validateEmail (email : String) : Array FieldError :=
  if emailOk email then #[]
  else #[mkError "email" "#email" "Enter an email address in the correct format, like name@example.com"]

def validateCookieChoice (value : String) : Array FieldError :=
  if value == "yes" || value == "no" then #[]
  else #[mkError "analytics" "#analytics" "Select yes if you want to accept analytics cookies"]

def asLicenceLength (value : String) : String :=
  if licenceLengths.any (·.value == value) then value else ""

private def finish (completed : Array String) (id : String) (valid : Bool) : Array String :=
  let others := completed.filter (· != id)
  if !valid then others
  else if others.size == completed.size then completed.push id else completed

private def save (application : Application) (id : String) (valid : Bool)
    (update : Application → Application) : Application :=
  let updated := update application
  { updated with completed := finish application.completed id valid }

def saveLicence (application : Application) (value : String) (valid : Bool) : Application :=
  save application stepLicenceLength valid fun a => { a with licenceLength := asLicenceLength value }

def saveName (application : Application) (fullName : String) (valid : Bool) : Application :=
  save application stepName valid fun a => { a with fullName := clean fullName }

def saveDate (application : Application) (day month year : String) (valid : Bool) : Application :=
  save application stepDateOfBirth valid fun a =>
    { a with day := clean day, month := clean month, year := clean year }

def saveCountry (application : Application) (country : String) (valid : Bool) : Application :=
  save application stepWhereYouWillFish valid fun a => { a with country := clean country }

def saveEmail (application : Application) (email : String) (valid : Bool) : Application :=
  save application stepEmail valid fun a => { a with email := clean email }

private def messageFor (errors : Array FieldError) (field : String) : Option String :=
  (errors.find? (·.field == field)).map (·.text)

private def withError (params : Params) (errors : Array FieldError) (field : String) : Params :=
  match messageFor errors field with
  | some msg => params.set "errorMessage" (vObj (newParams #[("text", vStr msg)]))
  | none => params

private def pageLegend (text : String) : Value :=
  vObj (newParams #[
    ("legend", vObj (newParams #[
      ("text", vStr text),
      ("isPageHeading", vBool true),
      ("classes", vStr "govuk-fieldset__legend--l")
    ]))
  ])

private def pageLabel (text : String) : Value :=
  vObj (newParams #[
    ("text", vStr text),
    ("isPageHeading", vBool true),
    ("classes", vStr "govuk-label--l")
  ])

private def radioItems (options : Array OptionItem) (id selected : String) : Array Value :=
  options.mapIdx fun i o =>
    let base := newParams #[
      ("value", vStr o.value),
      ("text", vStr o.text),
      ("checked", vBool (selected == o.value))
    ]
    let p := if i == 0 then base.set "id" (vStr id) else base
    vObj p

def errorSummary (errors : Array FieldError) : Option Params :=
  if errors.isEmpty then none
  else
    some (newParams #[
      ("titleText", vStr "There is a problem"),
      ("errorList", .arr (errors.map fun e =>
        vObj (newParams #[("text", vStr e.text), ("href", vStr e.href)])))
    ])

def licenceFields (application : Application) (errors : Array FieldError) : Params :=
  let radios := newParams #[
    ("idPrefix", vStr "licence-length"),
    ("name", vStr "licence-length"),
    ("fieldset", pageLegend "How long do you need the licence for?"),
    ("items", .arr (radioItems licenceLengths "licence-length" application.licenceLength))
  ]
  newParams #[("radios", vObj (withError radios errors "licence-length"))]

def nameField (application : Application) (errors : Array FieldError) : Params :=
  let input := newParams #[
    ("id", vStr "full-name"),
    ("name", vStr "full-name"),
    ("label", pageLabel "What is your full name?"),
    ("value", vStr application.fullName),
    ("autocomplete", vStr "name")
  ]
  newParams #[("fullName", vObj (withError input errors "full-name"))]

def dateField (application : Application) (errors : Array FieldError) : Params :=
  let date := newParams #[
    ("id", vStr "date-of-birth"),
    ("namePrefix", vStr "date-of-birth"),
    ("fieldset", pageLegend "What is your date of birth?"),
    ("hint", vObj (newParams #[("text", vStr "For example, 31 3 1980")])),
    ("items", .arr #[
      vObj (newParams #[("name", vStr "day"), ("value", vStr application.day)]),
      vObj (newParams #[("name", vStr "month"), ("value", vStr application.month)]),
      vObj (newParams #[("name", vStr "year"), ("value", vStr application.year)])
    ])
  ]
  newParams #[("dateOfBirth", vObj (withError date errors "date-of-birth"))]

def countryFields (application : Application) (errors : Array FieldError) : Params :=
  let radios := newParams #[
    ("idPrefix", vStr "country"),
    ("name", vStr "country"),
    ("fieldset", pageLegend "Where will you fish?"),
    ("hint", vObj (newParams #[("text",
      vStr "This example is fictional. It does not check a real fishing area.")])),
    ("items", .arr (radioItems countries "country" application.country))
  ]
  newParams #[("radios", vObj (withError radios errors "country"))]

def emailField (application : Application) (errors : Array FieldError) : Params :=
  let input := newParams #[
    ("id", vStr "email"),
    ("name", vStr "email"),
    ("label", pageLabel "What is your email address?"),
    ("value", vStr application.email),
    ("type", vStr "email"),
    ("autocomplete", vStr "email"),
    ("spellcheck", vBool false),
    ("hint", vObj (newParams #[("text",
      vStr "This example stores the address in your browser session only.")]))
  ]
  newParams #[("email", vObj (withError input errors "email"))]

def cookieFields (choice : String) (errors : Array FieldError) : Params :=
  let selected := if choice == "accept" then "yes" else if choice == "reject" then "no" else ""
  let radios := newParams #[
    ("idPrefix", vStr "analytics"),
    ("name", vStr "analytics"),
    ("fieldset", pageLegend "Do you want to accept analytics cookies?"),
    ("hint", vObj (newParams #[("text",
      vStr "This example stores your choice. It does not set analytics cookies.")])),
    ("items", .arr (radioItems
      #[{ value := "yes", text := "Yes" }, { value := "no", text := "No" }]
      "analytics" selected))
  ]
  newParams #[("radios", vObj (withError radios errors "analytics"))]

private def escapeHtml (text : String) : String :=
  text.replace "&" "&amp;" |>.replace "<" "&lt;" |>.replace ">" "&gt;"
    |>.replace "\"" "&quot;" |>.replace "'" "&#39;"

private def summaryRow (key value href hidden : String) : Value :=
  let shown := if clean value == "" then "Not provided" else value
  vObj (newParams #[
    ("key", vObj (newParams #[("text", vStr key)])),
    ("value", vObj (newParams #[("text", vStr shown)])),
    ("actions", vObj (newParams #[
      ("items", .arr #[vObj (newParams #[
        ("href", vStr (href ++ "?return=check-answers")),
        ("text", vStr "Change"),
        ("visuallyHiddenText", vStr hidden)
      ])])
    ]))
  ])

private def dateOfBirthText (application : Application) : String :=
  let parts := #[clean application.day, clean application.month, clean application.year]
  if parts.any (· == "") then "" else String.intercalate " " parts.toList

def summaryRows (application : Application) : Array Value := #[
  summaryRow "Licence length" (labelFor licenceLengths application.licenceLength)
    "/licence-length" "licence length",
  summaryRow "Name" application.fullName "/name" "name",
  summaryRow "Date of birth" (dateOfBirthText application) "/date-of-birth" "date of birth",
  summaryRow "Where you will fish" application.country "/where-you-will-fish" "where you will fish",
  summaryRow "Email address" application.email "/email" "email address"
]

def feesTable : Params :=
  newParams #[
    ("caption", vStr "Rod licence fees"),
    ("captionClasses", vStr "govuk-table__caption--m"),
    ("firstCellIsHeader", vBool true),
    ("head", .arr #[
      vObj (newParams #[("text", vStr "Licence")]),
      vObj (newParams #[("text", vStr "Fee"), ("format", vStr "numeric")])
    ]),
    ("rows", .arr (licenceFees.map fun row =>
      .arr #[
        vObj (newParams #[("text", vStr row.text)]),
        vObj (newParams #[("text", vStr row.fee), ("format", vStr "numeric")])
      ]))
  ]

def helpAccordion : Params :=
  let item (heading kind content : String) : Value :=
    vObj (newParams #[
      ("heading", vObj (newParams #[("text", vStr heading)])),
      ("content", vObj (newParams #[(kind, vStr content)]))
    ])
  newParams #[
    ("id", vStr "help"),
    ("items", .arr #[
      item "Who can apply" "text"
        "You can apply if you are 13 or over and you will fish with a rod in England, Wales or Scotland.",
      item "What a licence covers" "html"
        "<ul class=\"govuk-list govuk-list--bullet\"><li>Rod and line fishing</li><li>Up to 2 rods where the licence allows it</li><li>The dates printed on your licence</li></ul>",
      item "If you need help to apply" "text"
        "You can ask someone to apply for you. This example service does not offer a phone application line."
    ])
  ]

def guidanceTabs : Params :=
  let tab (label id html : String) : Value :=
    vObj (newParams #[
      ("label", vStr label),
      ("id", vStr id),
      ("panel", vObj (newParams #[("html", vStr html)]))
    ])
  newParams #[
    ("id", vStr "guidance"),
    ("items", .arr #[
      tab "Before you apply" "before-you-apply"
        "<h2 class=\"govuk-heading-l\">Before you apply</h2><p class=\"govuk-body\">You need how long you need the licence, your name, date of birth, the country where you will fish, and your email address.</p>",
      tab "Fees" "fees"
        "<h2 class=\"govuk-heading-l\">Fees</h2><p class=\"govuk-body\">Fees depend on the length of the licence. <a class=\"govuk-link\" href=\"/fees\">See licence fees</a>.</p>",
      tab "After you apply" "after-you-apply"
        "<h2 class=\"govuk-heading-l\">After you apply</h2><p class=\"govuk-body\">This example shows a confirmation page with a reference number. It does not send email and it does not take payment.</p>"
    ])
  ]

def confirmationPanel (reference : String) : Params :=
  newParams #[
    ("titleText", vStr "Application complete"),
    ("html", vStr ("Your example reference number<br><strong>" ++ escapeHtml reference ++ "</strong>"))
  ]

end GovukExample.Service
