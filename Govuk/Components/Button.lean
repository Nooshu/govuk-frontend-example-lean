/-
  Ports for button-related Frontend components.

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/components_button.py.
-/

import Govuk.Params
import Govuk.Nunjucks
import Govuk.Attributes

namespace Govuk.Components.Button

open Govuk Govuk.Nunjucks Govuk.Attributes

/-- The leading newline is part of the upstream macro's output. -/
def startIcon : String :=
  "\n" ++
  "  <svg class=\"govuk-button__start-icon\" xmlns=\"http://www.w3.org/2000/svg\" " ++
  "width=\"17.5\" height=\"19\" viewBox=\"0 0 33 40\" aria-hidden=\"true\" focusable=\"false\">\n" ++
  "    <path fill=\"currentColor\" d=\"M0 0h13l20 20-20 20H0l20-20z\"/>\n" ++
  "  </svg>"

/-- Trailing newline matches the captured `{% set %}` block upstream. -/
def exitThisPageDefaultHtml : String :=
  "  <span class=\"govuk-visually-hidden\">Emergency</span> Exit this page\n"

def renderButton (p : Params) : String :=
  Id.run do
    let mut classNames := "govuk-button"
    let classes := p.get "classes"
    if truthy classes then
      classNames := classNames ++ " " ++ strValue classes
    let startButton := truthy (p.get "isStartButton")
    if startButton then
      classNames := classNames ++ " govuk-button--start"
    let commonAttributes :=
      " class=\"" ++ escape classNames ++ "\" data-module=\"govuk-button\"" ++
        Attributes (p.get "attributes") ++
        attributeIf "id" (p.get "id")
    let html := p.get "html"
    let mut text := out (p.get "text")
    if truthy html && startButton then
      text := "<span>" ++ trim (strValue html) ++ "</span>"
    else if truthy html then
      text := trim (strValue html)
    let mut parts : Array String := #[]
    if truthy (p.get "href") then
      parts := parts.push
        ("<a href=\"" ++ out (p.get "href") ++
          "\" role=\"button\" draggable=\"false\"" ++ commonAttributes ++
          ">\n  " ++ indent text 2 false)
    else
      parts := parts.push
        ("<button type=\"" ++ out (defTruthy (p.get "type") (vStr "submit")) ++ "\"" ++
          attributeIf "value" (p.get "value") ++
          attributeIf "name" (p.get "name") ++
          flagIf " disabled aria-disabled=\"true\"" (p.get "disabled"))
      let preventDoubleClick := p.get "preventDoubleClick"
      if !isUndefined preventDoubleClick then
        parts := parts.push
          (" data-prevent-double-click=\"" ++ out preventDoubleClick ++ "\"")
      parts := parts.push (commonAttributes ++ ">\n  " ++ indent text 2 false)
    if startButton then
      parts := parts.push startIcon
    if truthy (p.get "href") then
      parts := parts.push "\n</a>"
    else
      parts := parts.push "\n</button>"
    return String.join parts.toList

def renderExitThisPage (p : Params) : String :=
  Id.run do
    let html0 := p.get "html"
    let html :=
      if !truthy html0 && !truthy (p.get "text") then
        safe exitThisPageDefaultHtml
      else
        html0
    let button := renderButton
      (newParams #[
        ("html", html),
        ("text", p.get "text"),
        ("classes",
          vStr "govuk-button--warning govuk-exit-this-page__button govuk-js-exit-this-page-button"),
        ("href", defTruthy (p.get "redirectUrl") (vStr "https://www.bbc.co.uk/weather")),
        ("attributes", vObj (newParams #[("rel", vStr "nofollow noreferrer")]))
      ])
    return ("<div" ++ attributeIf "id" (p.get "id") ++
        " class=\"govuk-exit-this-page" ++ classesIf (p.get "classes") ++
        "\" data-module=\"govuk-exit-this-page\"" ++
        Attributes (p.get "attributes") ++
        attributeIf "data-i18n.activated" (p.get "activatedText") ++
        attributeIf "data-i18n.timed-out" (p.get "timedOutText") ++
        attributeIf "data-i18n.press-two-more-times" (p.get "pressTwoMoreTimesText") ++
        attributeIf "data-i18n.press-one-more-time" (p.get "pressOneMoreTimeText") ++
        ">\n  " ++ indent (trim button) 2 false ++ "\n</div>")

end Govuk.Components.Button
