/-
  Ports for chrome components (header, footer, skip link, …).

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/components_chrome.py.
-/

import Govuk.Params
import Govuk.Nunjucks
import Govuk.Attributes
import Govuk.Components.Button

namespace Govuk.Components.Chrome

open Govuk Govuk.Nunjucks Govuk.Attributes
open Govuk.Components.Button (renderButton)

def logoCrown : String := "    <g>\n      <circle cx=\"20\" cy=\"17.6\" r=\"3.7\"/>\n      <circle cx=\"10.2\" cy=\"23.5\" r=\"3.7\"/>\n      <circle cx=\"3.7\" cy=\"33.2\" r=\"3.7\"/>\n      <circle cx=\"31.7\" cy=\"30.6\" r=\"3.7\"/>\n      <circle cx=\"43.3\" cy=\"17.6\" r=\"3.7\"/>\n      <circle cx=\"53.2\" cy=\"23.5\" r=\"3.7\"/>\n      <circle cx=\"59.7\" cy=\"33.2\" r=\"3.7\"/>\n      <circle cx=\"31.7\" cy=\"30.6\" r=\"3.7\"/>\n      <path d=\"M33.1,9.8c.2-.1.3-.3.5-.5l4.6,2.4v-6.8l-4.6,1.5c-.1-.2-.3-.3-.5-.5l1.9-5.9h-6.7l1.9,5.9c-.2.1-.3.3-.5.5l-4.6-1.5v6.8l4.6-2.4c.1.2.3.3.5.5l-2.6,8c-.9,2.8,1.2,5.7,4.1,5.7h0c3,0,5.1-2.9,4.1-5.7l-2.6-8ZM37,37.9s-3.4,3.8-4.1,6.1c2.2,0,4.2-.5,6.4-2.8l-.7,8.5c-2-2.8-4.4-4.1-5.7-3.8.1,3.1.5,6.7,5.8,7.2,3.7.3,6.7-1.5,7-3.8.4-2.6-2-4.3-3.7-1.6-1.4-4.5,2.4-6.1,4.9-3.2-1.9-4.5-1.8-7.7,2.4-10.9,3,4,2.6,7.3-1.2,11.1,2.4-1.3,6.2,0,4,4.6-1.2-2.8-3.7-2.2-4.2.2-.3,1.7.7,3.7,3,4.2,1.9.3,4.7-.9,7-5.9-1.3,0-2.4.7-3.9,1.7l2.4-8c.6,2.3,1.4,3.7,2.2,4.5.6-1.6.5-2.8,0-5.3l5,1.8c-2.6,3.6-5.2,8.7-7.3,17.5-7.4-1.1-15.7-1.7-24.5-1.7h0c-8.8,0-17.1.6-24.5,1.7-2.1-8.9-4.7-13.9-7.3-17.5l5-1.8c-.5,2.5-.6,3.7,0,5.3.8-.8,1.6-2.3,2.2-4.5l2.4,8c-1.5-1-2.6-1.7-3.9-1.7,2.3,5,5.2,6.2,7,5.9,2.3-.4,3.3-2.4,3-4.2-.5-2.4-3-3.1-4.2-.2-2.2-4.6,1.6-6,4-4.6-3.7-3.7-4.2-7.1-1.2-11.1,4.2,3.2,4.3,6.4,2.4,10.9,2.5-2.8,6.3-1.3,4.9,3.2-1.8-2.7-4.1-1-3.7,1.6.3,2.3,3.3,4.1,7,3.8,5.4-.5,5.7-4.2,5.8-7.2-1.3-.2-3.7,1-5.7,3.8l-.7-8.5c2.2,2.3,4.2,2.7,6.4,2.8-.7-2.3-4.1-6.1-4.1-6.1h10.6,0Z\"/>\n    </g>"

def logoLogotype : String := "    <circle class=\"govuk-logo-dot\" cx=\"226\" cy=\"36\" r=\"7.3\"/>\n    <path d=\"M93.94 41.25c.4 1.81 1.2 3.21 2.21 4.62 1 1.4 2.21 2.41 3.61 3.21s3.21 1.2 5.22 1.2 3.61-.4 4.82-1c1.4-.6 2.41-1.4 3.21-2.41.8-1 1.4-2.01 1.61-3.01s.4-2.01.4-3.01v.14h-10.86v-7.02h20.07v24.08h-8.03v-5.56c-.6.8-1.38 1.61-2.19 2.41-.8.8-1.81 1.2-2.81 1.81-1 .4-2.21.8-3.41 1.2s-2.41.4-3.81.4a18.56 18.56 0 0 1-14.65-6.63c-1.6-2.01-3.01-4.41-3.81-7.02s-1.4-5.62-1.4-8.83.4-6.02 1.4-8.83a20.45 20.45 0 0 1 19.46-13.65c3.21 0 4.01.2 5.82.8 1.81.4 3.61 1.2 5.02 2.01 1.61.8 2.81 2.01 4.01 3.21s2.21 2.61 2.81 4.21l-7.63 4.41c-.4-1-1-1.81-1.61-2.61-.6-.8-1.4-1.4-2.21-2.01-.8-.6-1.81-1-2.81-1.4-1-.4-2.21-.4-3.61-.4-2.01 0-3.81.4-5.22 1.2-1.4.8-2.61 1.81-3.61 3.21s-1.61 2.81-2.21 4.62c-.4 1.81-.6 3.71-.6 5.42s.8 5.22.8 5.22Zm57.8-27.9c3.21 0 6.22.6 8.63 1.81 2.41 1.2 4.82 2.81 6.62 4.82S170.2 24.39 171 27s1.4 5.62 1.4 8.83-.4 6.02-1.4 8.83-2.41 5.02-4.01 7.02-4.01 3.61-6.62 4.82-5.42 1.81-8.63 1.81-6.22-.6-8.63-1.81-4.82-2.81-6.42-4.82-3.21-4.41-4.01-7.02-1.4-5.62-1.4-8.83.4-6.02 1.4-8.83 2.41-5.02 4.01-7.02 4.01-3.61 6.42-4.82 5.42-1.81 8.63-1.81Zm0 36.73c1.81 0 3.61-.4 5.02-1s2.61-1.81 3.61-3.01 1.81-2.81 2.21-4.41c.4-1.81.8-3.61.8-5.62 0-2.21-.2-4.21-.8-6.02s-1.2-3.21-2.21-4.62c-1-1.2-2.21-2.21-3.61-3.01s-3.21-1-5.02-1-3.61.4-5.02 1c-1.4.8-2.61 1.81-3.61 3.01s-1.81 2.81-2.21 4.62c-.4 1.81-.8 3.61-.8 5.62 0 2.41.2 4.21.8 6.02.4 1.81 1.2 3.21 2.21 4.41s2.21 2.21 3.61 3.01c1.4.8 3.21 1 5.02 1Zm36.32 7.96-12.24-44.15h9.83l8.43 32.77h.4l8.23-32.77h9.83L200.3 58.04h-12.24Zm74.14-7.96c2.18 0 3.51-.6 3.51-.6 1.2-.6 2.01-1 2.81-1.81s1.4-1.81 1.81-2.81a13 13 0 0 0 .8-4.01V13.9h8.63v28.15c0 2.41-.4 4.62-1.4 6.62-.8 2.01-2.21 3.61-3.61 5.02s-3.41 2.41-5.62 3.21-4.62 1.2-7.02 1.2-5.02-.4-7.02-1.2c-2.21-.8-4.01-1.81-5.62-3.21s-2.81-3.01-3.61-5.02-1.4-4.21-1.4-6.62V13.9h8.63v26.95c0 1.61.2 3.01.8 4.01.4 1.2 1.2 2.21 2.01 2.81.8.8 1.81 1.4 2.81 1.81 0 0 1.34.6 3.51.6Zm34.22-36.18v18.92l15.65-18.92h10.82l-15.03 17.32 16.03 26.83h-10.21l-11.44-20.21-5.62 6.22v13.99h-8.83V13.9\"/>"

def footerLicenceLogo : String := "<svg\n            aria-hidden=\"true\"\n            focusable=\"false\"\n            class=\"govuk-footer__licence-logo\"\n            xmlns=\"http://www.w3.org/2000/svg\"\n            viewBox=\"0 0 483.2 195.7\"\n            height=\"17\"\n            width=\"41\"\n          >\n            <path\n              fill=\"currentColor\"\n              d=\"M421.5 142.8V.1l-50.7 32.3v161.1h112.4v-50.7zm-122.3-9.6A47.12 47.12 0 0 1 221 97.8c0-26 21.1-47.1 47.1-47.1 16.7 0 31.4 8.7 39.7 21.8l42.7-27.2A97.63 97.63 0 0 0 268.1 0c-36.5 0-68.3 20.1-85.1 49.7A98 98 0 0 0 97.8 0C43.9 0 0 43.9 0 97.8s43.9 97.8 97.8 97.8c36.5 0 68.3-20.1 85.1-49.7a97.76 97.76 0 0 0 149.6 25.4l19.4 22.2h3v-87.8h-80l24.3 27.5zM97.8 145c-26 0-47.1-21.1-47.1-47.1s21.1-47.1 47.1-47.1 47.2 21 47.2 47S123.8 145 97.8 145\"\n            />\n          </svg>"

def footerCopyrightHref : String :=
  "https://www.nationalarchives.gov.uk/information-management/" ++
    "re-using-public-sector-information/uk-government-licensing-framework/crown-copyright/"

def paginationArrowPrevious : String := "  <svg class=\"govuk-pagination__icon govuk-pagination__icon--prev\" xmlns=\"http://www.w3.org/2000/svg\" height=\"13\" width=\"15\" aria-hidden=\"true\" focusable=\"false\" viewBox=\"0 0 15 13\">\n    <path d=\"m6.5938-0.0078125-6.7266 6.7266 6.7441 6.4062 1.377-1.449-4.1856-3.9768h12.896v-2h-12.984l4.2931-4.293-1.414-1.414z\"></path>\n  </svg>"

def paginationArrowNext : String := "  <svg class=\"govuk-pagination__icon govuk-pagination__icon--next\" xmlns=\"http://www.w3.org/2000/svg\" height=\"13\" width=\"15\" aria-hidden=\"true\" focusable=\"false\" viewBox=\"0 0 15 13\">\n    <path d=\"m8.107-0.0078125-1.4136 1.414 4.2926 4.293h-12.986v2h12.896l-4.1855 3.9766 1.377 1.4492 6.7441-6.4062-6.7246-6.7266z\"></path>\n  </svg>"


def renderLogo (p : Params) : String :=
  Id.run do
    let useLogotype := truthy (def_ (p.get "useLogotype") (vBool true))
    let mut width := "32"
    let mut viewBox := "64"
    if useLogotype then
      width := "162"
      viewBox := "324"
    let mut role := "presentation"
    let ariaLabel := p.get "ariaLabelText"
    if truthy ariaLabel then
      role := "img"
    let mut parts : Array String := #[]
    parts := parts.push
      ("\n  <svg\n    focusable=\"false\"\n    role=\"" ++ role ++
        "\"\n    xmlns=\"http://www.w3.org/2000/svg\"\n    viewBox=\"0 0 " ++ viewBox ++
        " 60\"\n    height=\"30\"\n    width=\"" ++ width ++ "\"\n    fill=\"currentcolor\"" ++
        attributeIf "class" (p.get "classes") ++
        attributeIf "aria-label" ariaLabel ++
        Attributes (p.get "attributes") ++
        "\n  >")
    if truthy ariaLabel then
      parts := parts.push ("<title>" ++ out ariaLabel ++ "</title>")
    parts := parts.push ("    " ++ indent (trim logoCrown) 2 false ++ "\n")
    if useLogotype then
      parts := parts.push ("      " ++ indent (trim logoLogotype) 2 false ++ "\n")
    parts := parts.push "  </svg>\n"
    return String.join parts.toList

def renderGenericHeader (p : Params) : String :=
  let ns := out (def_ (p.get "_namespace") (vStr "govuk-generic"))
  "<div class=\"" ++ ns ++ "-header" ++ classesIf (p.get "classes") ++ "\"" ++
    Attributes (p.get "attributes") ++ ">\n" ++
    "  <div class=\"" ++ ns ++ "-header__container " ++
    out (defTruthy (p.get "containerClasses") (vStr "govuk-width-container")) ++
    "\">\n    <div class=\"" ++ ns ++ "-header__logo\">\n      <a href=\"" ++
    out (defTruthy (p.get "url") (vStr "/")) ++ "\" class=\"" ++ ns ++
    "-header__homepage-link\">\n        " ++ contentParams p "logoHtml" "logoText" ++
    "\n      </a>\n    </div>\n  </div>\n</div>"

def renderHeader (p : Params) : String :=
  Id.run do
    let logo :=
      renderLogo
        (newParams #[
          ("classes", vStr "govuk-header__logotype"),
          ("ariaLabelText", vStr "GOV.UK")
        ])
    let mut logoContent := "  " ++ trim logo ++ "\n"
    let productName := p.get "productName"
    if truthy productName then
      logoContent :=
        logoContent ++
          ("<span class=\"govuk-header__product-name\">" ++ out productName ++ "</span>")
    return renderGenericHeader
      (newParams #[
        ("_namespace", vStr "govuk"),
        ("logoHtml", safe (indent logoContent 8 false)),
        ("url", defTruthy (p.get "homepageUrl") (vStr "//gov.uk")),
        ("containerClasses", p.get "containerClasses"),
        ("classes", p.get "classes"),
        ("attributes", p.get "attributes")
      ])

def renderFooter (p : Params) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-footer" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ ">\n")
    parts := parts.push
      ("  <div class=\"govuk-width-container" ++ classesIf (p.get "containerClasses") ++ "\">")
    parts := parts.push
      (renderLogo (newParams #[("classes", vStr "govuk-footer__crown"), ("useLogotype", vBool false)]))
    parts := parts.push "\n"
    let navigation := items (p.get "navigation")
    if navigation.size > 0 then
      parts := parts.push "      <div class=\"govuk-footer__navigation\">\n"
      for nav in navigation do
        parts := parts.push
          ("          <div class=\"govuk-footer__section govuk-grid-column-" ++
            out (defTruthy (get nav ["width"]) (vStr "full")) ++ "\">\n")
        parts := parts.push
          ("            <h2 class=\"govuk-footer__heading govuk-heading-m\">" ++
            out (get nav ["title"]) ++ "</h2>\n")
        let links := items (get nav ["items"])
        if links.size > 0 then
          let mut listClasses := ""
          let columns := get nav ["columns"]
          if truthy columns then
            listClasses := " govuk-footer__list--columns-" ++ escape (strValue columns)
          parts := parts.push
            ("              <ul class=\"govuk-footer__list" ++ listClasses ++ "\">\n")
          for link in links do
            if !truthy (get link ["href"]) || !truthy (get link ["text"]) then
              continue
            parts := parts.push
              "                    <li class=\"govuk-footer__list-item\">\n"
            parts := parts.push
              ("                      <a class=\"govuk-footer__link\" href=\"" ++
                out (get link ["href"]) ++ "\"" ++
                Attributes (get link ["attributes"]) ++ ">\n")
            parts := parts.push
              ("                        " ++ out (get link ["text"]) ++ "\n")
            parts := parts.push "                      </a>\n                    </li>\n"
          parts := parts.push "              </ul>\n"
        parts := parts.push "          </div>\n"
      parts := parts.push "      </div>\n"
      parts := parts.push "      <hr class=\"govuk-footer__section-break\">\n"
    parts := parts.push "    <div class=\"govuk-footer__meta\">\n"
    parts := parts.push
      "      <div class=\"govuk-footer__meta-item govuk-footer__meta-item--grow\">\n"
    let footerMeta := p.get "meta"
    if truthy footerMeta then
      parts := parts.push
        ("        <h2 class=\"govuk-visually-hidden\">" ++
          out (defTruthy (get footerMeta ["visuallyHiddenTitle"]) (vStr "Support links")) ++
          "</h2>\n")
      let metaLinks := items (get footerMeta ["items"])
      if metaLinks.size > 0 then
        parts := parts.push "        <ul class=\"govuk-footer__inline-list\">\n"
        for link in metaLinks do
          parts := parts.push
            "          <li class=\"govuk-footer__inline-list-item\">\n"
          parts := parts.push
            ("            <a class=\"govuk-footer__link\" href=\"" ++
              out (get link ["href"]) ++ "\"" ++
              Attributes (get link ["attributes"]) ++ ">\n")
          parts := parts.push
            ("              " ++ out (get link ["text"]) ++ "\n")
          parts := parts.push "            </a>\n          </li>\n"
        parts := parts.push "        </ul>\n"
      if truthy (get footerMeta ["text"]) || truthy (get footerMeta ["html"]) then
        parts := parts.push "        <div class=\"govuk-footer__meta-custom\">\n"
        parts := parts.push
          ("          " ++ contentIndent footerMeta "html" "text" 10 ++ "\n")
        parts := parts.push "        </div>\n"
    let licence := p.get "contentLicence"
    if licence != .null then
      parts := parts.push ("          " ++ footerLicenceLogo ++ "\n")
      parts := parts.push "          <span class=\"govuk-footer__licence-description\">\n"
      if truthy (get licence ["html"]) || truthy (get licence ["text"]) then
        parts := parts.push
          ("            " ++ contentIndent licence "html" "text" 12 ++ "\n")
      else
        parts := parts.push
          ("            All content is available under the\n" ++
            "            <a\n              class=\"govuk-footer__link\"\n" ++
            "              href=\"https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/\"\n" ++
            "              rel=\"license\"\n" ++
            "            >Open Government Licence v3.0</a>, except where otherwise stated\n")
      parts := parts.push "          </span>\n"
    parts := parts.push "      </div>\n"
    parts := parts.push "      <div class=\"govuk-footer__meta-item\">\n"
    parts := parts.push
      ("        <a\n          class=\"govuk-footer__link govuk-footer__copyright-logo\"\n          href=\"" ++
        footerCopyrightHref ++ "\"\n        >\n")
    let copyright_ := p.get "copyright"
    if truthy (get copyright_ ["html"]) || truthy (get copyright_ ["text"]) then
      parts := parts.push
        ("          " ++ contentIndent copyright_ "html" "text" 10 ++ "\n")
    else
      parts := parts.push "          © Crown copyright\n"
    parts := parts.push "        </a>\n      </div>\n"
    parts := parts.push "    </div>\n  </div>\n</div>"
    return String.join parts.toList

def renderBreadcrumbs (p : Params) : String :=
  Id.run do
    let mut classNames := "govuk-breadcrumbs"
    let classes := p.get "classes"
    if truthy classes then
      classNames := classNames ++ " " ++ strValue classes
    if truthy (p.get "collapseOnMobile") then
      classNames := classNames ++ " govuk-breadcrumbs--collapse-on-mobile"
    let mut parts : Array String := #[]
    parts := parts.push
      ("<nav class=\"" ++ escape classNames ++ "\"" ++
        Attributes (p.get "attributes") ++ " aria-label=\"" ++
        out (def_ (p.get "labelText") (vStr "Breadcrumb")) ++ "\">\n")
    parts := parts.push "  <ol class=\"govuk-breadcrumbs__list\">\n"
    for item in items (p.get "items") do
      let href := get item ["href"]
      if truthy href then
        parts := parts.push "    <li class=\"govuk-breadcrumbs__list-item\">\n"
        parts := parts.push
          ("      <a class=\"govuk-breadcrumbs__link\" href=\"" ++ out href ++ "\"" ++
            Attributes (get item ["attributes"]) ++ ">" ++
            content item "html" "text" ++ "</a>\n")
        parts := parts.push "    </li>\n"
      else
        parts := parts.push
          ("    <li class=\"govuk-breadcrumbs__list-item\" aria-current=\"page\">" ++
            content item "html" "text" ++ "</li>\n")
    parts := parts.push "  </ol>\n</nav>"
    return String.join parts.toList

def renderLanguageNavigation (p : Params) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<nav class=\"govuk-language-navigation" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ " aria-label=\"" ++
        out (def_ (p.get "ariaLabel") (vStr "Language")) ++ "\">\n")
    parts := parts.push "  <ul class=\"govuk-language-navigation__list\">\n"
    for item in items (p.get "items") do
      let href := get item ["href"]
      parts := parts.push "    <li class=\"govuk-language-navigation__list-item\">\n"
      if truthy (get item ["current"]) || !truthy href then
        parts := parts.push
          ("      <span class=\"govuk-language-navigation__text" ++
            classesIf (get item ["classes"]) ++
            "\"\n        aria-current=\"true\"" ++
            attributeIf "lang" (get item ["lang"]) ++
            attributeIf "dir" (get item ["dir"]) ++
            Attributes (get item ["attributes"]) ++ ">" ++
            content item "html" "text" ++ "</span>\n")
      else
        let mut hrefLang := get item ["hrefLang"]
        if !truthy hrefLang then
          hrefLang := get item ["lang"]
        parts := parts.push
          ("      <a class=\"govuk-language-navigation__link" ++
            classesIf (get item ["classes"]) ++ "\" href=\"" ++ out href ++
            "\" rel=\"alternate\"" ++
            attributeIf "lang" (get item ["lang"]) ++
            attributeIf "hreflang" hrefLang ++
            attributeIf "dir" (get item ["dir"]) ++
            Attributes (get item ["attributes"]) ++ ">" ++
            content item "html" "text")
        let description := get item ["languageDescriptionText"]
        if truthy description then
          parts := parts.push
            ("<span class=\"govuk-visually-hidden\"> " ++ out description ++ "</span>")
        parts := parts.push "      </a>\n"
      parts := parts.push "    </li>\n"
    parts := parts.push "  </ul>\n</nav>"
    return String.join parts.toList

def renderServiceNavigation (p : Params) : String :=
  Id.run do
    let slots := p.get "slots"
    let menuButtonText := defTruthy (p.get "menuButtonText") (vStr "Menu")
    let navigationId := out (defTruthy (p.get "navigationId") (vStr "navigation"))
    let endSlot := get slots ["end"]
    let endSlotHtml :=
      match endSlot with
      | .str s => .str s
      | _ => get endSlot ["html"]
    let endSlotIsObject := endSlot.isParams
    let endSlotInline :=
      endSlotIsObject && looseEq (get endSlot ["align"]) (vStr "inline")
    let commonAttributes :=
      "class=\"govuk-service-navigation" ++ classesIf (p.get "classes") ++ "\"\n" ++
        "data-module=\"govuk-service-navigation\"" ++
        Attributes (p.get "attributes") ++ "\n"
    let mut inner : Array String := #[]
    inner := inner.push
      ("  <div class=\"govuk-width-container" ++
        flagIf " govuk-service-navigation__inlining-container" (vBool endSlotInline) ++
        "\">\n\n    ")
    let start := get slots ["start"]
    if truthy start then
      inner := inner.push (strValue start)
    inner := inner.push "<div class=\"govuk-service-navigation__container\">\n      \n"
    let serviceName := p.get "serviceName"
    if truthy serviceName then
      inner := inner.push "        <span class=\"govuk-service-navigation__service-name\">\n"
      let serviceUrl := p.get "serviceUrl"
      if truthy serviceUrl then
        inner := inner.push
          ("            <a href=\"" ++ out serviceUrl ++
            "\" class=\"govuk-service-navigation__link\">\n")
        inner := inner.push
          ("              " ++ out serviceName ++ "\n            </a>\n")
      else
        inner := inner.push
          ("            <span class=\"govuk-service-navigation__text\">" ++
            out serviceName ++ "</span>\n")
      inner := inner.push "        </span>\n"
    inner := inner.push "\n      \n"
    let mut navigationItems : Array Value := #[]
    for item in items (p.get "navigation") do
      if truthy item then
        navigationItems := navigationItems.push item
    let collapse :=
      truthy
        (def_ (p.get "collapseNavigationOnMobile")
          (vBool (navigationItems.size > 1)))
    let navigationStart := get slots ["navigationStart"]
    let navigationEnd := get slots ["navigationEnd"]
    if navigationItems.size > 0 || truthy navigationStart || truthy navigationEnd then
      inner := inner.push
        ("        <nav aria-label=\"" ++
          out (defTruthy (p.get "navigationLabel") menuButtonText) ++
          "\" class=\"govuk-service-navigation__wrapper" ++
          classesIf (p.get "navigationClasses") ++ "\">\n")
      if collapse then
        let menuButtonLabel := p.get "menuButtonLabel"
        let mut ariaLabel := ""
        if truthy menuButtonLabel && !looseEq menuButtonLabel menuButtonText then
          ariaLabel := " aria-label=\"" ++ out menuButtonLabel ++ "\""
        inner := inner.push
          ("          <button type=\"button\" class=\"govuk-service-navigation__toggle " ++
            "govuk-js-service-navigation-toggle\" aria-controls=\"" ++ navigationId ++
            "\"" ++ ariaLabel ++
            " hidden aria-hidden=\"true\">\n")
        inner := inner.push
          ("            " ++ out menuButtonText ++ "\n          </button>\n")
      inner := inner.push
        ("\n          <ul class=\"govuk-service-navigation__list\" id=\"" ++ navigationId ++
          "\" >\n\n            ")
      if truthy navigationStart then
        inner := inner.push (strValue navigationStart)
      inner := inner.push "\n"
      for item in navigationItems do
        let active := truthy (get item ["active"]) || truthy (get item ["current"])
        let linkInner :=
          if active then
            "\n                                    \n" ++
              "                  <strong class=\"govuk-service-navigation__active-fallback\">" ++
              content item "html" "text" ++ "</strong>\n"
          else
            "\n                                    \n" ++ content item "html" "text"
        let mut ariaCurrent := ""
        if active then
          let mut value := "true"
          if truthy (get item ["current"]) then
            value := "page"
          ariaCurrent := " aria-current=\"" ++ value ++ "\""
        inner := inner.push "              \n"
        inner := inner.push
          ("              <li class=\"govuk-service-navigation__item" ++
            flagIf " govuk-service-navigation__item--active" (vBool active) ++ "\">\n")
        let href := get item ["href"]
        if truthy href then
          inner := inner.push
            ("                  <a class=\"govuk-service-navigation__link\" href=\"" ++
              out href ++ "\"" ++ ariaCurrent ++
              Attributes (get item ["attributes"]) ++ ">" ++
              linkInner ++ "\n                  </a>\n")
        else if truthy (get item ["html"]) || truthy (get item ["text"]) then
          inner := inner.push
            ("                  <span class=\"govuk-service-navigation__text\"" ++
              ariaCurrent ++ ">" ++ linkInner ++ "\n                  </span>\n")
        inner := inner.push "              </li>\n\n"
      inner := inner.push "            "
      if truthy navigationEnd then
        inner := inner.push (strValue navigationEnd)
      inner := inner.push "</ul>\n        </nav>\n"
    inner := inner.push "    </div>\n\n    "
    if truthy endSlotHtml then
      inner := inner.push (strValue endSlotHtml)
    inner := inner.push "</div>\n"
    let innerStr := String.join inner.toList
    return (if truthy (p.get "serviceName") || truthy start || truthy endSlotHtml then
      "  <section aria-label=\"" ++
        out (def_ (p.get "ariaLabel") (vStr "Service information")) ++
        "\" " ++ commonAttributes ++ ">\n    " ++ innerStr ++ "\n  </section>\n"
    else
      "  <div " ++ commonAttributes ++ ">\n    " ++ innerStr ++ "\n  </div>\n")

private def paginationLinkLabel (link : Value) (fallbackStr : String) : String :=
  let html := get link ["html"]
  let text := get link ["text"]
  if truthy html then
    trim (indent (trim (strValue html)) 8 false)
  else if truthy text then
    out text
  else
    fallbackStr ++ "<span class=\"govuk-visually-hidden\"> page</span>"

private def paginationArrowLink (link : Value) (kindStr : String) (blockLevel : Bool) (label : String) : String :=
  Id.run do
    let mut arrow := paginationArrowNext
    if kindStr == "prev" then
      arrow := paginationArrowPrevious
    let mut parts : Array String := #[]
    parts := parts.push ("  <div class=\"govuk-pagination__" ++ kindStr ++ "\">\n")
    parts := parts.push
      ("    <a class=\"govuk-link govuk-pagination__link\" href=\"" ++
        out (get link ["href"]) ++ "\" rel=\"" ++ kindStr ++ "\"" ++
        Attributes (get link ["attributes"]) ++ ">\n")
    if blockLevel || kindStr == "prev" then
      parts := parts.push (indent arrow 4 true ++ "\n")
    let labelText := get link ["labelText"]
    parts := parts.push
      ("      <span class=\"govuk-pagination__link-title" ++
        flagIf
          " govuk-pagination__link-title--decorated"
          (vBool (blockLevel && !truthy labelText)) ++
        "\">\n        " ++ label ++ "\n      </span>\n")
    if truthy labelText && blockLevel then
      parts := parts.push "      <span class=\"govuk-visually-hidden\">:</span>\n"
      parts := parts.push
        ("      <span class=\"govuk-pagination__link-label\">" ++
          out labelText ++ "</span>\n")
    if !blockLevel && kindStr == "next" then
      parts := parts.push (indent arrow 4 true ++ "\n")
    parts := parts.push "    </a>\n  </div>\n"
    return String.join parts.toList

private def paginationPageItem (item : Value) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<li class=\"govuk-pagination__item" ++
        flagIf " govuk-pagination__item--current" (get item ["current"]) ++
        flagIf " govuk-pagination__item--ellipsis" (get item ["ellipsis"]) ++
        "\">\n")
    if truthy (get item ["ellipsis"]) then
      parts := parts.push "    &ctdot;\n"
    else
      parts := parts.push
        ("    <a class=\"govuk-link govuk-pagination__link\" href=\"" ++
          out (get item ["href"]) ++ "\" aria-label=\"" ++
          out
            (def_ (get item ["visuallyHiddenText"])
              (vStr ("Page " ++ strValue (get item ["number"])))) ++
          "\"" ++
          flagIf " aria-current=\"page\"" (get item ["current"]) ++
          Attributes (get item ["attributes"]) ++ ">\n")
      parts := parts.push
        ("      " ++ out (get item ["number"]) ++ "\n    </a>\n")
    parts := parts.push "  </li>"
    return String.join parts.toList

def renderPagination (p : Params) : String :=
  Id.run do
    let previous := p.get "previous"
    let next_ := p.get "next"
    let blockLevel := !truthy (p.get "items") && (truthy next_ || truthy previous)
    let mut parts : Array String := #[]
    parts := parts.push
      ("<nav class=\"govuk-pagination" ++
        flagIf " govuk-pagination--block" (vBool blockLevel) ++
        classesIf (p.get "classes") ++ "\" aria-label=\"" ++
        out (defTruthy (p.get "landmarkLabel") (vStr "Pagination")) ++ "\"" ++
        Attributes (p.get "attributes") ++ ">\n")
    if truthy previous && truthy (get previous ["href"]) then
      parts := parts.push
        (paginationArrowLink previous "prev" blockLevel
          (paginationLinkLabel previous "Previous"))
    let entries := p.get "items"
    if truthy entries then
      parts := parts.push "  <ul class=\"govuk-pagination__list\">\n"
      for item in items entries do
        if item == .null || length item == 0 then
          continue
        parts := parts.push
          ("      " ++ indent (paginationPageItem item) 2 false ++ "\n")
      parts := parts.push "  </ul>\n"
    if truthy next_ && truthy (get next_ ["href"]) then
      parts := parts.push
        (paginationArrowLink next_ "next" blockLevel
          (paginationLinkLabel next_ "Next"))
    parts := parts.push "</nav>"
    return String.join parts.toList

private def cookieBannerAction (action : Value) : String :=
  let href := get action ["href"]
  if !truthy href || strValue (get action ["type"]) == "button" then
    renderButton
      (newParams #[
        ("text", get action ["text"]),
        ("type", defTruthy (get action ["type"]) (vStr "button")),
        ("name", get action ["name"]),
        ("value", get action ["value"]),
        ("classes", get action ["classes"]),
        ("href", href),
        ("attributes", get action ["attributes"])
      ])
  else
    "<a class=\"govuk-link" ++ classesIf (get action ["classes"]) ++ "\" href=\"" ++
      out href ++ "\"" ++ Attributes (get action ["attributes"]) ++ ">" ++
      out (get action ["text"]) ++ "</a>"

def renderCookieBanner (p : Params) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-cookie-banner" ++ classesIf (p.get "classes") ++
        "\" data-nosnippet role=\"region\" aria-label=\"" ++
        out (defTruthy (p.get "ariaLabel") (vStr "Cookie banner")) ++ "\"" ++
        flagIf " hidden" (p.get "hidden") ++
        Attributes (p.get "attributes") ++ ">\n")
    for message in items (p.get "messages") do
      parts := parts.push
        ("  <div class=\"govuk-cookie-banner__message" ++
          classesIf (get message ["classes"]) ++ " govuk-width-container\"" ++
          attributeIf "role" (get message ["role"]) ++
          Attributes (get message ["attributes"]) ++
          flagIf " hidden" (get message ["hidden"]) ++ ">\n\n")
      parts := parts.push "    <div class=\"govuk-grid-row\">\n"
      parts := parts.push "      <div class=\"govuk-grid-column-two-thirds\">\n"
      if truthy (get message ["headingHtml"]) || truthy (get message ["headingText"]) then
        parts := parts.push
          "        <h2 class=\"govuk-cookie-banner__heading govuk-heading-m\">\n"
        parts := parts.push
          ("          " ++
            contentIndent message "headingHtml" "headingText" 10 ++ "\n")
        parts := parts.push "        </h2>\n"
      parts := parts.push "        <div class=\"govuk-cookie-banner__content\">\n"
      let html := get message ["html"]
      let text := get message ["text"]
      if truthy html then
        parts := parts.push
          ("          " ++ indent (trim (strValue html)) 10 false ++ "\n")
      else if truthy text then
        parts := parts.push
          ("          <p class=\"govuk-body\">" ++ out text ++ "</p>\n")
      parts := parts.push "        </div>\n      </div>\n    </div>\n\n"
      let actions := items (get message ["actions"])
      let rawActions := get message ["actions"]
      if let .arr _ := rawActions then
        parts := parts.push "    <div class=\"govuk-button-group\">\n"
        for action in actions do
          parts := parts.push
            ("      " ++ indent (trim (cookieBannerAction action)) 6 false ++ "\n")
        parts := parts.push "    </div>\n"
      parts := parts.push "\n  </div>\n"
    parts := parts.push "</div>"
    return String.join parts.toList

end Govuk.Components.Chrome
