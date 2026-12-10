/-
  Ports for list-like components (table, task-list, summary-list, …).

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/components_lists.py.
-/

import Govuk.Params
import Govuk.Nunjucks
import Govuk.Attributes
import Govuk.Components.Text

namespace Govuk.Components.Lists

open Govuk Govuk.Nunjucks Govuk.Attributes
open Govuk.Components.Text (renderTag)

private def accordionItem (p : Params) (item : Value) (index : Nat) : String :=
  Id.run do
    let level := heading (p.get "headingLevel") "2"
    let id_ := out (p.get "id")
    let position := toString index
    let itemHeading := get item ["heading"]
    let summary := get item ["summary"]
    let itemContent := get item ["content"]
    let mut parts : Array String := #[]
    parts := parts.push
      ("  <div class=\"govuk-accordion__section" ++
        flagIf " govuk-accordion__section--expanded" (get item ["expanded"]) ++
        "\">" ++ "\n")
    parts := parts.push "    <div class=\"govuk-accordion__section-header\">\n"
    parts := parts.push
      ("      <h" ++ level ++ " class=\"govuk-accordion__section-heading\">\n")
    parts := parts.push
      ("        <span class=\"govuk-accordion__section-button\" id=\"" ++
        id_ ++ "-heading-" ++ position ++ "\">\n")
    parts := parts.push
      ("          " ++ contentIndent itemHeading "html" "text" 8 ++ "\n")
    parts := parts.push ("        </span>\n      </h" ++ level ++ ">\n")
    if truthy (get summary ["html"]) || truthy (get summary ["text"]) then
      parts := parts.push
        ("      <div class=\"govuk-accordion__section-summary govuk-body\" id=\"" ++
          id_ ++ "-summary-" ++ position ++ "\">\n")
      parts := parts.push
        ("        " ++ contentIndent summary "html" "text" 8 ++ "\n")
      parts := parts.push "      </div>\n"
    parts := parts.push "    </div>\n"
    parts := parts.push
      ("    <div id=\"" ++ id_ ++ "-content-" ++ position ++
        "\" class=\"govuk-accordion__section-content\">" ++ "\n")
    let html := get itemContent ["html"]
    let text := get itemContent ["text"]
    if truthy html then
      parts := parts.push
        ("      " ++ indent (trim (strValue html)) 6 false ++ "\n")
    else if truthy text then
      parts := parts.push "      <p class=\"govuk-body\">\n"
      parts := parts.push
        ("        " ++ escape (indent (trim (strValue text)) 8 false) ++ "\n")
      parts := parts.push "      </p>\n"
    parts := parts.push "    </div>\n  </div>\n"
    return String.join parts.toList

def renderAccordion (p : Params) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-accordion" ++ classesIf (p.get "classes") ++
        "\" data-module=\"govuk-accordion\" id=\"" ++ out (p.get "id") ++ "\"" ++
        i18nAttributes "hide-all-sections" (p.get "hideAllSectionsText") .undef ++
        i18nAttributes "hide-section" (p.get "hideSectionText") .undef ++
        i18nAttributes "hide-section-aria-label" (p.get "hideSectionAriaLabelText") .undef ++
        i18nAttributes "show-all-sections" (p.get "showAllSectionsText") .undef ++
        i18nAttributes "show-section" (p.get "showSectionText") .undef ++
        i18nAttributes "show-section-aria-label" (p.get "showSectionAriaLabelText") .undef)
    let remember := p.get "rememberExpanded"
    if !isUndefined remember then
      parts := parts.push
        (" data-remember-expanded=\"" ++ escape (strValue remember) ++ "\"")
    parts := parts.push (Attributes (p.get "attributes") ++ ">\n")
    let accordionItems := items (p.get "items")
    for _h : i in [:accordionItems.size] do
      let item := accordionItems[i]!
      if truthy item then
        parts := parts.push (accordionItem p item (i + 1))
    parts := parts.push "</div>"
    return String.join parts.toList

def renderErrorSummary (p : Params) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-error-summary" ++ classesIf (p.get "classes") ++ "\"")
    let autoFocus := p.get "disableAutoFocus"
    if !isUndefined autoFocus then
      parts := parts.push (" data-disable-auto-focus=\"" ++ out autoFocus ++ "\"")
    parts := parts.push
      (Attributes (p.get "attributes") ++ " data-module=\"govuk-error-summary\">")
    parts := parts.push "\n  <div role=\"alert\">\n"
    parts := parts.push "    <h2 class=\"govuk-error-summary__title\">\n"
    parts := parts.push
      ("      " ++ contentIndentParams p "titleHtml" "titleText" 6 ++ "\n")
    parts := parts.push "    </h2>\n"
    parts := parts.push "    <div class=\"govuk-error-summary__body\">\n"
    if truthy (p.get "descriptionHtml") || truthy (p.get "descriptionText") then
      parts := parts.push
        ("      <p>\n        " ++
          contentIndentParams p "descriptionHtml" "descriptionText" 8 ++
          "\n      </p>\n")
    let errorList := items (p.get "errorList")
    if errorList.size > 0 then
      parts := parts.push "        <ul class=\"govuk-list govuk-error-summary__list\">\n"
      for item in errorList do
        parts := parts.push "          <li>\n"
        let href := get item ["href"]
        if truthy href then
          parts := parts.push
            ("            <a href=\"" ++ out href ++ "\"" ++
              Attributes (get item ["attributes"]) ++ ">" ++
              contentIndent item "html" "text" 12 ++ "</a>\n")
        else
          parts := parts.push
            ("            " ++ contentIndent item "html" "text" 10 ++ "\n")
        parts := parts.push "          </li>\n"
      parts := parts.push "        </ul>\n"
    parts := parts.push "    </div>\n  </div>\n</div>"
    return String.join parts.toList

def renderNotificationBanner (p : Params) : String :=
  Id.run do
    let success := strValue (p.get "type") == "success"
    let typeClass :=
      if success then
        " govuk-notification-banner--" ++ escape (strValue (p.get "type"))
      else
        ""
    let role :=
      if truthy (p.get "role") then
        strValue (p.get "role")
      else if success then
        "alert"
      else
        "region"
    let title :=
      if truthy (p.get "titleHtml") then
        strValue (p.get "titleHtml")
      else if truthy (p.get "titleText") then
        out (p.get "titleText")
      else if success then
        "Success"
      else
        "Important"
    let titleId := out (defTruthy (p.get "titleId") (vStr "govuk-notification-banner-title"))
    let level := out (defTruthy (p.get "titleHeadingLevel") (vStr "2"))
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-notification-banner" ++ typeClass ++ classesIf (p.get "classes") ++
        "\" role=\"" ++ escape role ++ "\" aria-labelledby=\"" ++ titleId ++
        "\" data-module=\"govuk-notification-banner\"")
    let autoFocus := p.get "disableAutoFocus"
    if !isUndefined autoFocus then
      parts := parts.push (" data-disable-auto-focus=\"" ++ out autoFocus ++ "\"")
    parts := parts.push (Attributes (p.get "attributes") ++ ">\n")
    parts := parts.push "  <div class=\"govuk-notification-banner__header\">\n"
    parts := parts.push
      ("    <h" ++ level ++ " class=\"govuk-notification-banner__title\" id=\"" ++
        titleId ++ "\">\n")
    parts := parts.push ("      " ++ title ++ "\n    </h" ++ level ++ ">\n  </div>\n")
    parts := parts.push "  <div class=\"govuk-notification-banner__content\">\n"
    let html := p.get "html"
    let text := p.get "text"
    if truthy html then
      parts := parts.push
        ("    " ++ indent (trim (strValue html)) 4 false ++ "\n")
    else if truthy text then
      parts := parts.push "    <p class=\"govuk-notification-banner__heading\">\n"
      parts := parts.push
        ("      " ++ escape (indent (trim (strValue text)) 6 false) ++ "\n")
      parts := parts.push "    </p>\n"
    parts := parts.push "  </div>\n</div>"
    return String.join parts.toList

private def summaryActionLink (action : Value) (cardTitle : Value) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("  <a class=\"govuk-link" ++ classesIf (get action ["classes"]) ++ "\" href=\"" ++
        out (get action ["href"]) ++ "\"" ++ Attributes (get action ["attributes"]) ++ ">")
    let html := get action ["html"]
    if truthy html then
      parts := parts.push (indent (strValue html) 4 false)
    else
      parts := parts.push (out (get action ["text"]))
    let visuallyHidden := get action ["visuallyHiddenText"]
    if truthy visuallyHidden || truthy cardTitle then
      parts := parts.push "<span class=\"govuk-visually-hidden\">"
      if truthy visuallyHidden then
        parts := parts.push (" " ++ out visuallyHidden)
      if truthy cardTitle then
        let mut title := out (get cardTitle ["text"])
        let titleHtml := get cardTitle ["html"]
        if truthy titleHtml then
          title := indent (strValue titleHtml) 6 false
        parts := parts.push (" (" ++ title ++ ")")
      parts := parts.push "</span>"
    parts := parts.push "</a>\n"
    return String.join parts.toList

private def summaryCard (card : Value) (body : String) : String :=
  Id.run do
    let title := get card ["title"]
    let level := heading (get title ["headingLevel"]) "2"
    let actions := get card ["actions"]
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-summary-card" ++ classesIf (get card ["classes"]) ++ "\"" ++
        Attributes (get card ["attributes"]) ++ ">\n")
    parts := parts.push "  <div class=\"govuk-summary-card__title-wrapper\">\n"
    if truthy title then
      parts := parts.push
        ("    <h" ++ level ++ " class=\"govuk-summary-card__title" ++
          classesIf (get title ["classes"]) ++ "\">\n      " ++
          contentIndent title "html" "text" 6 ++ "\n    </h" ++ level ++ ">\n")
    let entries := items (get actions ["items"])
    if entries.size > 0 then
      if entries.size == 1 then
        parts := parts.push
          ("    <div class=\"govuk-summary-card__actions" ++
            classesIf (get actions ["classes"]) ++ "\">\n")
        parts := parts.push
          ("      " ++ indent (trim (summaryActionLink entries[0]! title)) 4 false ++ "\n")
        parts := parts.push "    </div>\n"
      else
        parts := parts.push
          ("    <ul class=\"govuk-summary-card__actions" ++
            classesIf (get actions ["classes"]) ++ "\">\n")
        for action in entries do
          parts := parts.push "      <li class=\"govuk-summary-card__action\">\n"
          parts := parts.push
            ("        " ++
              indent (trim (summaryActionLink action title)) 8 false ++ "\n")
          parts := parts.push "      </li>\n"
        parts := parts.push "    </ul>\n"
    parts := parts.push "  </div>\n\n"
    parts := parts.push
      ("  <div class=\"govuk-summary-card__content\">" ++ "\n    " ++ body ++
        "\n  </div>\n</div>\n")
    return String.join parts.toList

def renderSummaryList (p : Params) : String :=
  Id.run do
    let card := p.get "card"
    let cardTitle := get card ["title"]
    let mut anyRowHasActions := false
    for row in items (p.get "rows") do
      if length (get row ["actions", "items"]) > 0 then
        anyRowHasActions := true
    let mut listParts : Array String := #[]
    listParts := listParts.push
      ("<dl class=\"govuk-summary-list" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ ">\n")
    for row in items (p.get "rows") do
      if truthy row then
        let key := get row ["key"]
        let value := get row ["value"]
        let actions := get row ["actions"]
        listParts := listParts.push
          ("  <div class=\"govuk-summary-list__row" ++
            flagIf " govuk-summary-list__row--no-actions"
              (if anyRowHasActions && !truthy (get actions ["items"]) then vBool true else .undef) ++
            classesIf (get row ["classes"]) ++ "\">\n")
        listParts := listParts.push
          ("    <dt class=\"govuk-summary-list__key" ++ classesIf (get key ["classes"]) ++
            "\">\n      " ++ contentIndent key "html" "text" 6 ++ "\n    </dt>\n")
        listParts := listParts.push
          ("    <dd class=\"govuk-summary-list__value" ++ classesIf (get value ["classes"]) ++
            "\">\n      " ++ contentIndent value "html" "text" 6 ++ "\n    </dd>\n")
        let entries := items (get actions ["items"])
        if entries.size > 0 then
          listParts := listParts.push
            ("    <dd class=\"govuk-summary-list__actions" ++
              classesIf (get actions ["classes"]) ++ "\">\n")
          if entries.size == 1 then
            listParts := listParts.push
              (indent (trim (summaryActionLink entries[0]! cardTitle)) 6 true ++ "\n")
          else
            listParts := listParts.push
              "      <ul class=\"govuk-summary-list__actions-list\">\n"
            for action in entries do
              listParts := listParts.push
                "        <li class=\"govuk-summary-list__actions-list-item\">\n"
              listParts := listParts.push
                ("          " ++
                  indent (trim (summaryActionLink action cardTitle)) 8 false ++ "\n")
              listParts := listParts.push "        </li>\n"
            listParts := listParts.push "      </ul>\n"
          listParts := listParts.push "    </dd>\n"
        listParts := listParts.push "  </div>\n"
    listParts := listParts.push "</dl>"
    let joined := String.join listParts.toList
    if truthy card then
      return summaryCard card (indent (trim joined) 4 false)
    else
      return trim joined

private def formatClass (classPrefix : String) (format_ : Value) : String :=
  if !truthy format_ then
    ""
  else
    " " ++ classPrefix ++ out format_

def renderTable (p : Params) : String :=
  Id.run do
    let mut parts : Array String := #[]
    parts := parts.push
      ("<table class=\"govuk-table" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ ">\n")
    let caption := p.get "caption"
    if truthy caption then
      parts := parts.push
        ("  <caption class=\"govuk-table__caption" ++ classesIf (p.get "captionClasses") ++
          "\">" ++ out caption ++ "</caption>\n")
    let head := items (p.get "head")
    if truthy (p.get "head") then
      parts := parts.push "  <thead class=\"govuk-table__head\">\n"
      parts := parts.push "    <tr class=\"govuk-table__row\">\n"
      for item in head do
        parts := parts.push
          ("      <th scope=\"col\" class=\"govuk-table__header" ++
            formatClass "govuk-table__header--" (get item ["format"]) ++
            classesIf (get item ["classes"]) ++ "\"" ++
            attributeIf "colspan" (get item ["colspan"]) ++
            attributeIf "rowspan" (get item ["rowspan"]) ++
            Attributes (get item ["attributes"]) ++ ">" ++
            content item "html" "text" ++ "</th>\n")
      parts := parts.push "    </tr>\n  </thead>\n"
    parts := parts.push "  <tbody class=\"govuk-table__body\">\n"
    for row in items (p.get "rows") do
      if truthy row then
        parts := parts.push "    <tr class=\"govuk-table__row\">\n"
        let rowCells := items row
        for _h : index in [:rowCells.size] do
          let cell := rowCells[index]!
          let common :=
            attributeIf "colspan" (get cell ["colspan"]) ++
              attributeIf "rowspan" (get cell ["rowspan"]) ++
              Attributes (get cell ["attributes"])
          if index == 0 && truthy (p.get "firstCellIsHeader") then
            parts := parts.push
              ("      <th scope=\"row\" class=\"govuk-table__header" ++
                classesIf (get cell ["classes"]) ++ "\"" ++ common ++ ">" ++
                content cell "html" "text" ++ "</th>\n")
          else
            parts := parts.push
              ("      <td class=\"govuk-table__cell" ++
                formatClass "govuk-table__cell--" (get cell ["format"]) ++
                classesIf (get cell ["classes"]) ++ "\"" ++ common ++ ">" ++
                content cell "html" "text" ++ "</td>\n")
        parts := parts.push "    </tr>\n"
    parts := parts.push "  </tbody>\n</table>"
    return String.join parts.toList

private def tabPanelId (item : Value) (index : Nat) (idPrefix : String) : String :=
  let id_ := get item ["id"]
  if truthy id_ then
    strValue id_
  else
    idPrefix ++ "-" ++ toString index

private def tabListItem (item : Value) (index : Nat) (idPrefix : String) : String :=
  "<li class=\"govuk-tabs__list-item" ++
    flagIf " govuk-tabs__list-item--selected" (if index == 1 then vBool true else .undef) ++
    "\">\n" ++
    "  <a class=\"govuk-tabs__tab\" href=\"#" ++
    escape (tabPanelId item index idPrefix) ++ "\"" ++
    Attributes (get item ["attributes"]) ++ ">\n    " ++
    out (get item ["label"]) ++ "\n  </a>\n</li>\n"

private def tabPanel (item : Value) (index : Nat) (idPrefix : String) : String :=
  Id.run do
    let panel := get item ["panel"]
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div class=\"govuk-tabs__panel" ++
        flagIf " govuk-tabs__panel--hidden" (if index > 1 then vBool true else .undef) ++
        "\" id=\"" ++ escape (tabPanelId item index idPrefix) ++ "\"" ++
        Attributes (get panel ["attributes"]) ++ ">\n")
    let html := get panel ["html"]
    let text := get panel ["text"]
    if truthy html then
      parts := parts.push ("  " ++ indent (trim (strValue html)) 2 false ++ "\n")
    else if truthy text then
      parts := parts.push ("  <p class=\"govuk-body\">" ++ out text ++ "</p>\n")
    parts := parts.push "</div>\n"
    return String.join parts.toList

def renderTabs (p : Params) : String :=
  Id.run do
    let mut idPrefix := ""
    let idPrefixOption := p.get "idPrefix"
    if truthy idPrefixOption then
      idPrefix := strValue idPrefixOption
    let mut parts : Array String := #[]
    parts := parts.push
      ("<div" ++ attributeIf "id" (p.get "id") ++ " class=\"govuk-tabs" ++
        classesIf (p.get "classes") ++ "\"" ++ Attributes (p.get "attributes") ++
        " data-module=\"govuk-tabs\">" ++ "\n")
    parts := parts.push
      ("  <h2 class=\"govuk-tabs__title\">\n    " ++
        out (def_ (p.get "title") (vStr "Contents")) ++ "\n  </h2>\n")
    let entries := items (p.get "items")
    if entries.size > 0 then
      parts := parts.push "  <ul class=\"govuk-tabs__list\">\n"
      for _h : i in [:entries.size] do
        let item := entries[i]!
        if truthy item then
          parts := parts.push (indent (trim (tabListItem item (i + 1) idPrefix)) 4 true ++ "\n")
      parts := parts.push "  </ul>\n"
      for _h : i in [:entries.size] do
        let item := entries[i]!
        if truthy item then
          parts := parts.push (indent (trim (tabPanel item (i + 1) idPrefix)) 2 true ++ "\n")
    parts := parts.push "</div>"
    return String.join parts.toList

private def taskListItem (item : Value) (index : Nat) (idPrefix : String) : String :=
  Id.run do
    let position := toString index
    let hintId := idPrefix ++ "-" ++ position ++ "-hint"
    let statusId := idPrefix ++ "-" ++ position ++ "-status"
    let title := get item ["title"]
    let hint := get item ["hint"]
    let status := get item ["status"]
    let mut parts : Array String := #[]
    parts := parts.push
      ("  <li class=\"govuk-task-list__item" ++
        flagIf " govuk-task-list__item--with-link" (get item ["href"]) ++
        classesIf (get item ["classes"]) ++ "\">\n")
    parts := parts.push "    <div class=\"govuk-task-list__name-and-hint\">\n"
    let href := get item ["href"]
    if truthy href then
      let describedBy :=
        if truthy hint then hintId ++ " " ++ statusId else statusId
      parts := parts.push
        ("      <a class=\"govuk-link govuk-task-list__link" ++
          classesIf (get title ["classes"]) ++ "\" href=\"" ++ out href ++
          "\" aria-describedby=\"" ++ escape describedBy ++ "\">\n")
      parts := parts.push
        ("        " ++ contentIndent title "html" "text" 8 ++ "\n")
      parts := parts.push "      </a>\n"
    else
      parts := parts.push
        ("      <div" ++ attributeIf "class" (get title ["classes"]) ++ ">\n")
      parts := parts.push
        ("        " ++ contentIndent title "html" "text" 8 ++ "\n")
      parts := parts.push "      </div>\n"
    if truthy hint then
      parts := parts.push
        ("      <div id=\"" ++ escape hintId ++ "\" class=\"govuk-task-list__hint\">" ++ "\n")
      parts := parts.push
        ("        " ++ contentIndent hint "html" "text" 8 ++ "\n")
      parts := parts.push "      </div>\n"
    parts := parts.push "    </div>\n"
    parts := parts.push
      ("    <div class=\"govuk-task-list__status" ++ classesIf (get status ["classes"]) ++
        "\" id=\"" ++ escape statusId ++ "\">\n")
    let tag := get status ["tag"]
    if truthy tag then
      let tagParams :=
        match tag with
        | .obj entries => { entries }
        | _ => Params.empty
      parts := parts.push
        ("      " ++ indent (trim (renderTag tagParams)) 6 false ++ "\n")
    else
      parts := parts.push
        ("      " ++ contentIndent status "html" "text" 6 ++ "\n")
    parts := parts.push "    </div>\n  </li>"
    return String.join parts.toList

def renderTaskList (p : Params) : String :=
  Id.run do
    let mut idPrefix := "task-list"
    let idPrefixOption := p.get "idPrefix"
    if truthy idPrefixOption then
      idPrefix := strValue idPrefixOption
    let mut parts : Array String := #[]
    parts := parts.push
      ("<ul class=\"govuk-task-list" ++ classesIf (p.get "classes") ++ "\"" ++
        Attributes (p.get "attributes") ++ ">\n")
    let taskItems := items (p.get "items")
    for _h : i in [:taskItems.size] do
      let item := taskItems[i]!
      if truthy item then
        parts := parts.push (taskListItem item (i + 1) idPrefix ++ "\n")
      else
        parts := parts.push "\n"
    parts := parts.push "</ul>"
    return String.join parts.toList

end Govuk.Components.Lists