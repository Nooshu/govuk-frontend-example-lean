/-
  Ports for text components (inset-text, warning-text, tag, …).

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/components_text.py.
-/

import Govuk.Params
import Govuk.Nunjucks
import Govuk.Attributes
import Govuk.Components.Button

namespace Govuk.Components.Text

open Govuk Govuk.Nunjucks Govuk.Attributes
open Govuk.Components.Button (renderButton)

def renderBackLink (p : Params) : String :=
  Id.run do
    let mut text := out (defTruthy (p.get "text") (vStr "Back"))
    let html := p.get "html"
    if truthy html then
      text := strValue html
    return ("<a href=\"" ++ out (defTruthy (p.get "href") (vStr "#")) ++
        "\" class=\"govuk-back-link" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ ">" ++ text ++ "</a>")

def renderSkipLink (p : Params) : String :=
  "<a href=\"" ++ out (defTruthy (p.get "href") (vStr "#content")) ++
    "\" class=\"govuk-skip-link" ++ classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++
    " data-module=\"govuk-skip-link\">" ++
    contentParams p "html" "text" ++ "</a>"

def renderHint (p : Params) : String :=
  "<div" ++ attributeIf "id" (p.get "id") ++
    " class=\"govuk-hint" ++ classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++ ">\n  " ++
    contentIndentParams p "html" "text" 2 ++ "\n</div>"

def renderInsetText (p : Params) : String :=
  "<div" ++ attributeIf "id" (p.get "id") ++
    " class=\"govuk-inset-text" ++ classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++ ">\n  " ++
    contentIndentParams p "html" "text" 2 ++ "\n</div>"

def renderTag (p : Params) : String :=
  "<strong class=\"govuk-tag" ++ classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++ ">\n  " ++
    contentIndentParams p "html" "text" 2 ++ "\n</strong>"

def renderWarningText (p : Params) : String :=
  "<div class=\"govuk-warning-text" ++ classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++ ">\n" ++
    "  <span class=\"govuk-warning-text__icon\" aria-hidden=\"true\">!</span>\n" ++
    "  <strong class=\"govuk-warning-text__text\">\n" ++
    "    <span class=\"govuk-visually-hidden\">" ++
    out (defTruthy (p.get "iconFallbackText") (vStr "Warning")) ++
    "</span>\n" ++
    "    " ++ contentParams p "html" "text" ++ "\n" ++
    "  </strong>\n</div>"

def renderErrorMessage (p : Params) : String :=
  Id.run do
    let visuallyHidden := def_ (p.get "visuallyHiddenText") (vStr "Error")
    let message := contentIndentParams p "html" "text" 2
    let mut parts : Array String := #[]
    parts := parts.push
      ("<p" ++ attributeIf "id" (p.get "id") ++
        " class=\"govuk-error-message" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ ">\n")
    if truthy visuallyHidden then
      parts := parts.push
        ("  <span class=\"govuk-visually-hidden\">" ++ out visuallyHidden ++
          ":</span> " ++ message ++ "\n")
    else
      parts := parts.push ("  " ++ message ++ "\n")
    parts := parts.push "</p>"
    return String.join parts.toList

def renderDetails (p : Params) : String :=
  "<details" ++ attributeIf "id" (p.get "id") ++
    " class=\"govuk-details" ++ classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++
    flagIf " open" (p.get "open") ++ ">\n" ++
    "  <summary class=\"govuk-details__summary\">\n" ++
    "    <span class=\"govuk-details__summary-text\">\n" ++
    "      " ++ contentIndentParams p "summaryHtml" "summaryText" 6 ++ "\n" ++
    "    </span>\n  </summary>\n" ++
    "  <div class=\"govuk-details__text\">\n" ++
    "    " ++ contentParams p "html" "text" ++ "\n" ++
    "  </div>\n</details>"

def renderLabel (p : Params) : String :=
  if !truthy (p.get "html") && !truthy (p.get "text") then
    ""
  else
    let label :=
      "<label class=\"govuk-label" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++
        attributeIf "for" (p.get "for") ++ ">\n  " ++
        contentIndentParams p "html" "text" 2 ++ "\n</label>\n"
    if truthy (p.get "isPageHeading") then
      "<h1 class=\"govuk-label-wrapper\">\n  " ++
        indent (trim label) 2 false ++ "\n</h1>\n"
    else
      trim label ++ "\n"

private def panelAction (action : Value) : String :=
  let href := get action ["href"]
  if !truthy href || strValue (get action ["type"]) == "button" then
    renderButton
      (newParams #[
        ("text", get action ["text"]),
        ("type", defTruthy (get action ["type"]) (vStr "button")),
        ("classes",
          vStr ("govuk-button--inverse" ++ concatIf " " (get action ["classes"]))),
        ("href", href),
        ("attributes", get action ["attributes"])
      ])
  else
    "<a class=\"govuk-link govuk-link--inverse" ++
      classesIf (get action ["classes"]) ++ "\" href=\"" ++ out href ++ "\"" ++
      Attributes (get action ["attributes"]) ++ ">" ++
      out (get action ["text"]) ++ "</a>"

def renderPanel (p : Params) : String :=
  Id.run do
    let classes := p.get "classes"
    let interruption := truthy classes && contains (vStr "govuk-panel--interruption") classes
    let level := heading (p.get "headingLevel") "1"
    let mut parts : Array String := #[]
    parts := parts.push "<div class=\"govuk-panel"
    if !interruption then
      parts := parts.push " govuk-panel--confirmation"
    parts := parts.push
      (classesIf classes ++ "\"" ++ Attributes (p.get "attributes") ++ ">\n")
    parts := parts.push
      ("  <h" ++ level ++ " class=\"govuk-panel__title\">\n    " ++
        contentParams p "titleHtml" "titleText" ++ "\n  </h" ++ level ++ ">\n")
    if truthy (p.get "html") || truthy (p.get "text") then
      parts := parts.push
        ("  <div class=\"govuk-panel__body\">\n    " ++
          contentIndentParams p "html" "text" 4 ++ "\n  </div>\n")
    let actions := p.get "actions"
    if interruption && truthy actions then
      parts := parts.push
        ("  <div class=\"govuk-panel__actions" ++
          classesIf (get actions ["classes"]) ++ "\"" ++
          Attributes (get actions ["attributes"]) ++ ">")
      let entries := items (get actions ["items"])
      if entries.size > 0 then
        parts := parts.push "<div class=\"govuk-button-group\">\n"
        for action in entries do
          parts := parts.push
            ("      " ++ indent (trim (panelAction action)) 6 false ++ "\n")
        parts := parts.push "    </div>"
      parts := parts.push "</div>\n"
    parts := parts.push "</div>"
    return String.join parts.toList

def renderPhaseBanner (p : Params) : String :=
  let tag := p.get "tag"
  let tagHtml := renderTag
    (newParams #[
      ("text", get tag ["text"]),
      ("html", get tag ["html"]),
      ("classes",
        vStr ("govuk-phase-banner__content__tag" ++ concatIf " " (get tag ["classes"])))
    ])
  "<div class=\"govuk-phase-banner govuk-width-container" ++
    classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++ ">\n" ++
    "  <p class=\"govuk-phase-banner__content\">\n" ++
    "    " ++ indent (trim tagHtml) 4 false ++ "\n" ++
    "    <span class=\"govuk-phase-banner__text\">\n" ++
    "      " ++ contentIndentParams p "html" "text" 6 ++ "\n" ++
    "    </span>\n  </p>\n</div>"

def renderFeedback (p : Params) : String :=
  Id.run do
    let level := heading (p.get "headingLevel") "2"
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-feedback govuk-width-container" ++
        classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ ">\n")
    parts := parts.push "  <div class=\"govuk-grid-row\">\n"
    parts := parts.push "    <div class=\"govuk-grid-column-two-thirds\">\n"
    parts := parts.push
      ("      <h" ++ level ++ " class=\"govuk-feedback__title\">\n        " ++
        contentParams p "titleHtml" "titleText" ++ "\n      </h" ++ level ++ ">\n")
    let html := p.get "html"
    let text := p.get "text"
    if truthy html || truthy text then
      parts := parts.push "        <div class=\"govuk-feedback__body\">\n"
      if truthy html then
        parts := parts.push
          ("            " ++ indent (trim (strValue html)) 4 false ++ "\n")
      else if truthy text then
        parts := parts.push "            <p class=\"govuk-body\">\n"
        parts := parts.push
          ("              " ++
            escape (indent (trim (strValue text)) 6 false) ++ "\n")
        parts := parts.push "            </p>\n"
      parts := parts.push "        </div>\n"
    parts := parts.push "    </div>\n  </div>\n</div>"
    return String.join parts.toList

def renderFieldset (p : Params) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<fieldset class=\"govuk-fieldset" ++ classesIf (p.get "classes") ++ "\"" ++
        attributeIf "role" (p.get "role") ++
        attributeIf "aria-describedby" (p.get "describedBy") ++
        Attributes (p.get "attributes") ++ ">\n")
    let legend := p.get "legend"
    if truthy (get legend ["html"]) || truthy (get legend ["text"]) then
      parts := parts.push
        ("  <legend class=\"govuk-fieldset__legend" ++
          classesIf (get legend ["classes"]) ++ "\">\n")
      if truthy (get legend ["isPageHeading"]) then
        parts := parts.push "    <h1 class=\"govuk-fieldset__heading\">\n"
        parts := parts.push
          ("      " ++ contentIndent legend "html" "text" 6 ++ "\n")
        parts := parts.push "    </h1>\n"
      else
        parts := parts.push
          ("    " ++ contentIndent legend "html" "text" 4 ++ "\n")
      parts := parts.push "  </legend>\n"
    let html := p.get "html"
    if truthy html then
      parts := parts.push ("  " ++ strValue html ++ "\n")
    parts := parts.push "</fieldset>"
    return String.join parts.toList

end Govuk.Components.Text
