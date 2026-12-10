/-
  Banners, footer, language navigation and cookie banner options.
-/

import Govuk.Params
import Govuk.Render
import GovukExample.Config
import GovukExample.Session

namespace GovukExample.Chrome

open Govuk.Render
open GovukExample.Config
open GovukExample.Session

def langEn : String := "en"
def langCy : String := "cy"

def serviceNavigation (lang : String) : Params :=
  let welsh := lang == langCy
  let languageNav :=
    if welsh then
      newParams #[
        ("ariaLabel", vStr "Iaith"),
        ("items", .arr #[
          vObj (newParams #[("text", vStr "English"), ("href", vStr "/")]),
          vObj (newParams #[("text", vStr "Cymraeg"), ("current", vBool true)])
        ])
      ]
    else
      newParams #[
        ("ariaLabel", vStr "Language"),
        ("items", .arr #[
          vObj (newParams #[("text", vStr "English"), ("current", vBool true)]),
          vObj (newParams #[("text", vStr "Cymraeg"), ("href", vStr "/cy")])
        ])
      ]
  newParams #[
    ("serviceName", vStr (if welsh then serviceNameCy else serviceName)),
    ("serviceUrl", vStr (if welsh then "/cy" else "/")),
    ("slots", vObj (newParams #[
      ("end", safe (MustRender "language-navigation" languageNav))
    ]))
  ]

def phaseBanner (lang : String) : Params :=
  if lang == langCy then
    newParams #[
      ("tag", vObj (newParams #[("text", vStr "Enghraifft")])),
      ("html", vStr
        "Mae hon yn arddangosiad – nid gwasanaeth llywodraeth byw mohono. Bydd eich <a class=\"govuk-link\" href=\"/about\">adborth</a> yn helpu i wella'r enghraifft.")
    ]
  else
    newParams #[
      ("tag", vObj (newParams #[("text", vStr "Example")])),
      ("html", vStr
        "This is a demonstration – it is not a live government service. Your <a class=\"govuk-link\" href=\"/about\">feedback</a> will help us improve the example.")
    ]

def demoBanner (lang : String) : Params :=
  if lang == langCy then
    newParams #[
      ("classes", vStr "app-demo-banner"),
      ("titleId", vStr "app-demo-banner-title"),
      ("titleText", vStr "Pwysig"),
      ("text", vStr "Mae hwn yn arddangosiad byw. Nid gwasanaeth llywodraeth go iawn mohono.")
    ]
  else
    newParams #[
      ("classes", vStr "app-demo-banner"),
      ("titleId", vStr "app-demo-banner-title"),
      ("titleText", vStr "Important"),
      ("text", vStr "This is a live demo. It is not a real government service.")
    ]

def feedback : Params :=
  newParams #[
    ("titleText", vStr "Help us improve this service"),
    ("html", vStr
      "<p class=\"govuk-body\">This example does not send feedback. <a class=\"govuk-link\" href=\"/help\">Get help with this example</a>.</p>")
  ]

def footer (lang : String) (demosEnabled : Bool) : Params :=
  Id.run do
    let mut metaItems : Array Value := #[
      vObj (newParams #[("href", vStr "/help"), ("text", vStr "Help")]),
      vObj (newParams #[("href", vStr "/fees"), ("text", vStr "Licence fees")]),
      vObj (newParams #[("href", vStr "/updates"), ("text", vStr "Service updates")]),
      vObj (newParams #[("href", vStr "/guidance"), ("text", vStr "Guidance")]),
      vObj (newParams #[("href", vStr "/cookies"), ("text", vStr "Cookies")]),
      vObj (newParams #[("href", vStr "/accessibility"), ("text", vStr "Accessibility")]),
      vObj (newParams #[("href", vStr "/about"), ("text", vStr "About this example")])
    ]
    if demosEnabled then
      metaItems := metaItems.push (vObj (newParams #[("href", vStr "/components"), ("text", vStr "Component catalogue")]))
      metaItems := metaItems.push (vObj (newParams #[("href", vStr "/examples"), ("text", vStr "Example pages")]))
    let mut params := newParams #[("meta", vObj (newParams #[("items", .arr metaItems)]))]
    if lang == langCy then
      params := params
        |>.set "contentLicence" (vObj (newParams #[
          ("html", vStr
            "Mae'r holl gynnwys ar gael dan <a class=\"govuk-footer__link\" href=\"https://www.nationalarchives.gov.uk/doc/open-government-licence-cymraeg/version/3/\" rel=\"license\">Drwydded y Llywodraeth Agored v3.0</a>, ac eithrio lle nodir yn wahanol")
        ]))
        |>.set "copyright" (vObj (newParams #[
          ("html", vStr "<span>Hawlfraint y Goron</span>")
        ]))
    return params

private def confirmation (text : String) : Params :=
  newParams #[
    ("messages", .arr #[vObj (newParams #[
      ("text", vStr text),
      ("role", vStr "alert"),
      ("actions", .arr #[vObj (newParams #[
        ("text", vStr "Hide cookie message"),
        ("type", vStr "submit"),
        ("name", vStr "cookies"),
        ("value", vStr "hide")
      ])])
    ])])
  ]

def cookieBanner (session : Session) : Option Params :=
  if session.cookieBanner == choiceAccept then
    some (confirmation "You have accepted analytics cookies.")
  else if session.cookieBanner == choiceReject then
    some (confirmation "You have rejected analytics cookies.")
  else if session.cookieChoice != "" then
    none
  else
    some (newParams #[
      ("messages", .arr #[vObj (newParams #[
        ("headingText", vStr "Cookies on Apply for a fishing rod licence"),
        ("text", vStr
          "We use analytics cookies to understand how you use this example service. This example does not set analytics cookies."),
        ("actions", .arr #[
          vObj (newParams #[
            ("text", vStr "Accept analytics cookies"),
            ("type", vStr "submit"),
            ("name", vStr "cookies"),
            ("value", vStr choiceAccept)
          ]),
          vObj (newParams #[
            ("text", vStr "Reject analytics cookies"),
            ("type", vStr "submit"),
            ("name", vStr "cookies"),
            ("value", vStr choiceReject)
          ]),
          vObj (newParams #[
            ("text", vStr "View cookies"),
            ("href", vStr "/cookies")
          ])
        ])
      ])])
    ])

end GovukExample.Chrome
