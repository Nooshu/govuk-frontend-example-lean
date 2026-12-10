/-
  Ports for form components (input, radios, date-input, …).

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/components_forms.py.
-/

import Govuk.Params
import Govuk.Nunjucks
import Govuk.Attributes
import Govuk.Components.Button
import Govuk.Components.Text

namespace Govuk.Components.Forms

open Govuk Govuk.Nunjucks Govuk.Attributes
open Govuk.Components.Button (renderButton)
open Govuk.Components.Text (renderLabel renderHint renderErrorMessage renderFieldset)

private def spaces (width : Nat) : String :=
  String.ofList (List.replicate width ' ')

def formGroupOpen (p : Params) : String :=
  let formGroup := p.get "formGroup"
  ("<div class=\"govuk-form-group" ++
    flagIf " govuk-form-group--error" (p.get "errorMessage") ++
    classesIf (get formGroup ["classes"]) ++
    "\"" ++
    Attributes (get formGroup ["attributes"]) ++
    ">\n")

def describedByAppend (describedBy id_ : String) : String :=
  if describedBy != "" then describedBy ++ " " ++ id_ else id_

def hintBlock (p : Params) (id_ describedBy : String) (width : Nat) : String × String :=
  let hint := p.get "hint"
  if !truthy hint then ("", describedBy)
  else
    let hintId := id_ ++ "-hint"
    let describedBy' := describedByAppend describedBy hintId
    let html :=
      renderHint
        (newParams #[
          ("id", vStr hintId),
          ("classes", get hint ["classes"]),
          ("attributes", get hint ["attributes"]),
          ("html", get hint ["html"]),
          ("text", get hint ["text"])
        ])
    (spaces width ++ indent (trim html) width false ++ "\n", describedBy')

def errorBlock (p : Params) (id_ describedBy : String) (width : Nat) : String × String :=
  let message := p.get "errorMessage"
  if !truthy message then ("", describedBy)
  else
    let errorId := id_ ++ "-error"
    let describedBy' := describedByAppend describedBy errorId
    let html :=
      renderErrorMessage
        (newParams #[
          ("id", vStr errorId),
          ("classes", get message ["classes"]),
          ("attributes", get message ["attributes"]),
          ("html", get message ["html"]),
          ("text", get message ["text"]),
          ("visuallyHiddenText", get message ["visuallyHiddenText"])
        ])
    (spaces width ++ indent (trim html) width false ++ "\n", describedBy')

def labelBlock (p : Params) (id_ : Value) (width : Nat) : String :=
  let label := p.get "label"
  let html :=
    renderLabel
      (newParams #[
        ("html", get label ["html"]),
        ("text", get label ["text"]),
        ("classes", get label ["classes"]),
        ("isPageHeading", get label ["isPageHeading"]),
        ("attributes", get label ["attributes"]),
        ("for", id_)
      ])
  spaces width ++ indent (trim html) width false ++ "\n"

def slotContent (slot : Value) (width : Nat) (indentFirst : Bool) : String :=
  let html := get slot ["html"]
  if truthy html then indent (trim (strValue html)) width indentFirst
  else out (get slot ["text"])

def componentId (p : Params) : Value :=
  let id_ := p.get "id"
  if truthy id_ then id_ else p.get "name"

private def affixItem (affix : Value) (kind : String) : String :=
  ("  <div class=\"govuk-input__" ++ kind ++
    classesIf (get affix ["classes"]) ++
    "\" aria-hidden=\"true\"" ++
    Attributes (get affix ["attributes"]) ++
    ">" ++
    contentIndent affix "html" "text" 4 ++
    "</div>")

def inputElement (p : Params) (classNames : String) (id_ : Value) (describedBy : String) : String :=
  let spellcheck : Value :=
    let flag := p.get "spellcheck"
    if flag.isBool then
      match flag with
      | .bool b => vStr (if b then "true" else "false")
      | _ => .bool false
    else .bool false
  let ariaDescribedBy : Value :=
    if describedBy == "" then .undef else vStr describedBy
  let attributes :=
    newParams #[
      ("class", vStr classNames),
      ("id", id_),
      ("name", p.get "name"),
      ("type", defTruthy (p.get "type") (vStr "text")),
      ("spellcheck", vObj (newParams #[("value", spellcheck), ("optional", vBool true)])),
      ("value", vObj (newParams #[("value", p.get "value"), ("optional", vBool true)])),
      ("disabled", vObj (newParams #[("value", p.get "disabled"), ("optional", vBool true)])),
      ("aria-describedby",
        vObj (newParams #[("value", ariaDescribedBy), ("optional", vBool true)])),
      ("autocomplete", vObj (newParams #[("value", p.get "autocomplete"), ("optional", vBool true)])),
      ("autocapitalize", vObj (newParams #[("value", p.get "autocapitalize"), ("optional", vBool true)])),
      ("pattern", vObj (newParams #[("value", p.get "pattern"), ("optional", vBool true)])),
      ("inputmode", vObj (newParams #[("value", p.get "inputmode"), ("optional", vBool true)]))
    ]
  ("<input" ++ Attributes attributes.toValue ++ Attributes (p.get "attributes") ++ ">")

def appendedAttributes (attributes : Value) : String :=
  match attributes with
  | .obj entries =>
    let p : Params := { entries }
    String.join
      (p.keys.toList.map fun name =>
        " " ++ escape name ++ "=\"" ++ escape (strValue (p.get name)) ++ "\"")
  | _ => ""

private def ifTruthy (condition : Value) (value : String) : Value :=
  if truthy condition then vStr value else .undef

private def dateItemHasError (item : Value) : Bool :=
  if truthy (get item ["error"]) then true
  else
    let classes := get item ["classes"]
    truthy classes && contains (vStr "govuk-input--error") classes

private def capitalise (text : String) : String :=
  if text.isEmpty then ""
  else
    let lowered := text.toLower
    let idx : String.Pos.Raw := 0
    String.ofList [(String.Pos.Raw.get lowered idx).toUpper] ++ lowered.drop 1

private def checkboxItem
    (p : Params) (item : Value) (index : Nat) (idPrefix describedBy : String)
    (hasFieldset : Bool) : String :=
  Id.run do
    let mut itemId := idPrefix
    if index > 1 then
      itemId := itemId ++ "-" ++ toString index
    let supplied := get item ["id"]
    if truthy supplied then
      itemId := strValue supplied
    let mut itemName := p.get "name"
    let suppliedName := get item ["name"]
    if truthy suppliedName then
      itemName := suppliedName
    let conditionalId := "conditional-" ++ itemId
    let divider := get item ["divider"]
    if truthy divider then
      return ("    <div class=\"govuk-checkboxes__divider\">" ++ out divider ++ "</div>\n")
    let mut checked := truthy (get item ["checked"])
    if !checked && truthy (p.get "values") then
      checked :=
        contains (get item ["value"]) (p.get "values") &&
          !looseEq (get item ["checked"]) (vBool false)
    let hint := get item ["hint"]
    let hasHint := truthy (get hint ["text"]) || truthy (get hint ["html"])
    let mut itemHintId := ""
    if hasHint then
      itemHintId := itemId ++ "-item-hint"
    let mut itemDescribedBy := ""
    if !hasFieldset then
      itemDescribedBy := describedBy
    itemDescribedBy := trim (itemDescribedBy ++ " " ++ itemHintId)
    let conditional := get item ["conditional"]
    let label := get item ["label"]
    let mut parts : Array String := #[]
    parts := parts.push "    <div class=\"govuk-checkboxes__item\">\n"
    parts := parts.push
      ("      <input class=\"govuk-checkboxes__input\" id=\"" ++
        escape itemId ++
        "\" name=\"" ++
        out itemName ++
        "\" type=\"checkbox\" value=\"" ++
        out (get item ["value"]) ++
        "\"" ++
        flagIf " checked" (vBool checked) ++
        flagIf " disabled" (get item ["disabled"]) ++
        attributeIf "data-aria-controls" (ifTruthy (get conditional ["html"]) conditionalId) ++
        attributeIf "data-behaviour" (get item ["behaviour"]) ++
        attributeIf "aria-describedby" (if itemDescribedBy == "" then .undef else vStr itemDescribedBy) ++
        Attributes (get item ["attributes"]) ++
        ">\n")
    parts := parts.push
      ("      " ++
        indent
            (trim
              (renderLabel
                (newParams #[
                  ("html", get item ["html"]),
                  ("text", get item ["text"]),
                  ("classes",
                    vStr ("govuk-checkboxes__label" ++ concatIf " " (get label ["classes"]))),
                  ("attributes", get label ["attributes"]),
                  ("for", vStr itemId)
                ])))
          6
          false ++
        "\n")
    if hasHint then
      parts := parts.push
        ("      " ++
          indent
              (trim
                (renderHint
                  (newParams #[
                    ("id", vStr itemHintId),
                    ("classes",
                      vStr ("govuk-checkboxes__hint" ++ concatIf " " (get hint ["classes"]))),
                    ("attributes", get hint ["attributes"]),
                    ("html", get hint ["html"]),
                    ("text", get hint ["text"])
                  ])))
            6
            false ++
          "\n")
    parts := parts.push "    </div>\n"
    let html := get conditional ["html"]
    if truthy html then
      parts := parts.push
        ("    <div class=\"govuk-checkboxes__conditional" ++
          flagIf " govuk-checkboxes__conditional--hidden" (vBool (!checked)) ++
          "\" id=\"" ++
          escape conditionalId ++
          "\">\n      " ++
          trim (strValue html) ++
          "\n    </div>\n")
    return String.join parts.toList

private def radioItem (p : Params) (item : Value) (index : Nat) (idPrefix : String) : String :=
  Id.run do
    let mut itemId := idPrefix
    if index > 1 then
      itemId := itemId ++ "-" ++ toString index
    let supplied := get item ["id"]
    if truthy supplied then
      itemId := strValue supplied
    let conditionalId := "conditional-" ++ itemId
    let divider := get item ["divider"]
    if truthy divider then
      return ("    <div class=\"govuk-radios__divider\">" ++ out divider ++ "</div>\n")
    let mut checked := truthy (get item ["checked"])
    if !checked && truthy (p.get "value") then
      checked :=
        looseEq (get item ["value"]) (p.get "value") &&
          !looseEq (get item ["checked"]) (vBool false)
    let hint := get item ["hint"]
    let hasHint := truthy (get hint ["text"]) || truthy (get hint ["html"])
    let itemHintId := itemId ++ "-item-hint"
    let conditional := get item ["conditional"]
    let label := get item ["label"]
    let mut parts : Array String := #[]
    parts := parts.push "    <div class=\"govuk-radios__item\">\n"
    parts := parts.push
      ("      <input class=\"govuk-radios__input\" id=\"" ++
        escape itemId ++
        "\" name=\"" ++
        out (p.get "name") ++
        "\" type=\"radio\" value=\"" ++
        out (get item ["value"]) ++
        "\"" ++
        flagIf " checked" (vBool checked) ++
        flagIf " disabled" (get item ["disabled"]) ++
        attributeIf "data-aria-controls" (ifTruthy (get conditional ["html"]) conditionalId) ++
        attributeIf "aria-describedby" (ifTruthy (vBool hasHint) itemHintId) ++
        Attributes (get item ["attributes"]) ++
        ">\n")
    parts := parts.push
      ("      " ++
        indent
            (trim
              (renderLabel
                (newParams #[
                  ("html", get item ["html"]),
                  ("text", get item ["text"]),
                  ("classes",
                    vStr ("govuk-radios__label" ++ concatIf " " (get label ["classes"]))),
                  ("attributes", get label ["attributes"]),
                  ("for", vStr itemId)
                ])))
          6
          false ++
        "\n")
    if hasHint then
      parts := parts.push
        ("      " ++
          indent
              (trim
                (renderHint
                  (newParams #[
                    ("id", vStr itemHintId),
                    ("classes",
                      vStr ("govuk-radios__hint" ++ concatIf " " (get hint ["classes"]))),
                    ("attributes", get hint ["attributes"]),
                    ("html", get hint ["html"]),
                    ("text", get hint ["text"])
                  ])))
            6
            false ++
          "\n")
    parts := parts.push "    </div>\n"
    let html := get conditional ["html"]
    if truthy html then
      parts := parts.push
        ("    <div class=\"govuk-radios__conditional" ++
          flagIf " govuk-radios__conditional--hidden" (vBool (!checked)) ++
          "\" id=\"" ++
          escape conditionalId ++
          "\">\n      " ++
          trim (strValue html) ++
          "\n    </div>\n")
    return String.join parts.toList

def fieldsetWrapper
    (p : Params) (inner describedBy : String) (role : Value) (indentFieldset : Bool) : String :=
  Id.run do
    let fieldset := p.get "fieldset"
    let mut body := trim inner
    if truthy fieldset then
      let html :=
        renderFieldset
          (newParams #[
            ("describedBy", if describedBy == "" then .undef else vStr describedBy),
            ("classes", get fieldset ["classes"]),
            ("role", role),
            ("attributes", get fieldset ["attributes"]),
            ("legend", get fieldset ["legend"]),
            ("html", safe body)
          ])
      body := trim html
      if indentFieldset then
        body := indent body 2 false
    return formGroupOpen p ++ "  " ++ body ++ "\n</div>"

/-- Role forced by Python object identity when default day/month/year items are used.
Structural `==` is wrong when those objects only differ by reference (e.g. all `{error: true}`). -/
inductive DateItemRole where
  | day | month | year
deriving DecidableEq, Repr

mutual
  partial def renderInput (p : Params) : String :=
    Id.run do
      let mut classNames := "govuk-input"
      let classes := p.get "classes"
      if truthy classes then
        classNames := classNames ++ " " ++ strValue classes
      if truthy (p.get "errorMessage") then
        classNames := classNames ++ " govuk-input--error"
      let id_ := componentId p
      let mut describedBy := ""
      let supplied := p.get "describedBy"
      if truthy supplied then
        describedBy := strValue supplied
      let formGroup := p.get "formGroup"
      let prefixVal := p.get "prefix"
      let suffixVal := p.get "suffix"
      let beforeInput := get formGroup ["beforeInput"]
      let afterInput := get formGroup ["afterInput"]
      let hasPrefix :=
        truthy prefixVal &&
          (truthy (get prefixVal ["text"]) || truthy (get prefixVal ["html"]))
      let hasSuffix :=
        truthy suffixVal &&
          (truthy (get suffixVal ["text"]) || truthy (get suffixVal ["html"]))
      let hasBefore :=
        truthy beforeInput &&
          (truthy (get beforeInput ["text"]) || truthy (get beforeInput ["html"]))
      let hasAfter :=
        truthy afterInput &&
          (truthy (get afterInput ["text"]) || truthy (get afterInput ["html"]))
      let mut parts : Array String := #[]
      parts := parts.push (formGroupOpen p)
      parts := parts.push (labelBlock p id_ 2)
      let (hint, db1) := hintBlock p (strValue id_) describedBy 2
      describedBy := db1
      parts := parts.push hint
      let (errorMessage, db2) := errorBlock p (strValue id_) describedBy 2
      describedBy := db2
      parts := parts.push errorMessage
      let element := inputElement p classNames id_ describedBy
      if hasPrefix || hasSuffix || hasBefore || hasAfter then
        let wrapper := p.get "inputWrapper"
        parts := parts.push
          ("  <div class=\"govuk-input__wrapper" ++
            classesIf (get wrapper ["classes"]) ++
            "\"" ++
            Attributes (get wrapper ["attributes"]) ++
            ">\n")
        if hasBefore then
          parts := parts.push (slotContent beforeInput 4 true ++ "\n")
        if hasPrefix then
          parts := parts.push (indent (affixItem prefixVal "prefix") 2 true ++ "\n")
        parts := parts.push ("    " ++ element ++ "\n")
        if hasSuffix then
          parts := parts.push (indent (affixItem suffixVal "suffix") 2 true ++ "\n")
        if hasAfter then
          parts := parts.push (slotContent afterInput 4 true ++ "\n")
        parts := parts.push "  </div>\n"
      else
        parts := parts.push ("  " ++ element ++ "\n")
      parts := parts.push "</div>"
      return String.join parts.toList

  partial def renderTextarea (p : Params) : String :=
    Id.run do
      let id_ := componentId p
      let mut describedBy := ""
      let supplied := p.get "describedBy"
      if truthy supplied then
        describedBy := strValue supplied
      let formGroup := p.get "formGroup"
      let mut parts : Array String := #[]
      parts := parts.push (formGroupOpen p)
      parts := parts.push (labelBlock p id_ 2)
      let (hint, db1) := hintBlock p (strValue id_) describedBy 2
      describedBy := db1
      parts := parts.push hint
      let (errorMessage, db2) := errorBlock p (strValue id_) describedBy 2
      describedBy := db2
      parts := parts.push errorMessage
      let before := get formGroup ["beforeInput"]
      if truthy before then
        parts := parts.push ("  " ++ slotContent before 2 false ++ "\n")
      let spellcheck :=
        let flag := p.get "spellcheck"
        if flag.isBool then
          match flag with
          | .bool b => " spellcheck=\"" ++ (if b then "true" else "false") ++ "\""
          | _ => ""
        else ""
      parts := parts.push
        ("  <textarea class=\"govuk-textarea" ++
          flagIf " govuk-textarea--error" (p.get "errorMessage") ++
          classesIf (p.get "classes") ++
          "\" id=\"" ++
          out id_ ++
          "\" name=\"" ++
          out (p.get "name") ++
          "\" rows=\"" ++
          out (defTruthy (p.get "rows") (vStr "5")) ++
          "\"" ++
          spellcheck ++
          flagIf " disabled" (p.get "disabled") ++
          attributeIf "aria-describedby" (if describedBy == "" then .undef else vStr describedBy) ++
          attributeIf "autocomplete" (p.get "autocomplete") ++
          Attributes (p.get "attributes") ++
          ">" ++
          out (p.get "value") ++
          "</textarea>\n")
      let after := get formGroup ["afterInput"]
      if truthy after then
        parts := parts.push ("  " ++ slotContent after 2 false ++ "\n")
      parts := parts.push "</div>"
      return String.join parts.toList

  partial def renderSelect (p : Params) : String :=
    Id.run do
      let id_ := componentId p
      let mut describedBy := ""
      let supplied := p.get "describedBy"
      if truthy supplied then
        describedBy := strValue supplied
      let formGroup := p.get "formGroup"
      let mut parts : Array String := #[]
      parts := parts.push (formGroupOpen p)
      parts := parts.push (labelBlock p id_ 2)
      let (hint, db1) := hintBlock p (strValue id_) describedBy 2
      describedBy := db1
      parts := parts.push hint
      let (errorMessage, db2) := errorBlock p (strValue id_) describedBy 2
      describedBy := db2
      parts := parts.push errorMessage
      let before := get formGroup ["beforeInput"]
      if truthy before then
        parts := parts.push ("  " ++ slotContent before 2 false ++ "\n")
      parts := parts.push
        ("  <select class=\"govuk-select" ++
          classesIf (p.get "classes") ++
          flagIf " govuk-select--error" (p.get "errorMessage") ++
          "\" id=\"" ++
          out id_ ++
          "\" name=\"" ++
          out (p.get "name") ++
          "\"" ++
          flagIf " disabled" (p.get "disabled") ++
          attributeIf "aria-describedby" (if describedBy == "" then .undef else vStr describedBy) ++
          Attributes (p.get "attributes") ++
          ">\n")
      let selected := p.get "value"
      for item in items (p.get "items") do
        if !truthy item then continue
        let value := get item ["value"]
        let effective := def_ value (get item ["text"])
        let mut isSelected := truthy (get item ["selected"])
        if !isSelected && truthy selected then
          isSelected :=
            looseEq effective selected && !looseEq (get item ["selected"]) (vBool false)
        parts := parts.push "    <option"
        if !isUndefined value then
          parts := parts.push (" value=\"" ++ out value ++ "\"")
        parts := parts.push
          (flagIf " selected" (vBool isSelected) ++
            flagIf " disabled" (get item ["disabled"]) ++
            Attributes (get item ["attributes"]) ++
            ">" ++
            out (get item ["text"]) ++
            "</option>\n")
      parts := parts.push "  </select>\n"
      let after := get formGroup ["afterInput"]
      if truthy after then
        parts := parts.push ("  " ++ slotContent after 2 false ++ "\n")
      parts := parts.push "</div>"
      return String.join parts.toList

  partial def renderFileUpload (p : Params) : String :=
    Id.run do
      let id_ := componentId p
      let mut describedBy := ""
      let supplied := p.get "describedBy"
      if truthy supplied then
        describedBy := strValue supplied
      let formGroup := p.get "formGroup"
      let mut parts : Array String := #[]
      parts := parts.push (formGroupOpen p)
      parts := parts.push (labelBlock p id_ 2)
      let (hint, db1) := hintBlock p (strValue id_) describedBy 2
      describedBy := db1
      parts := parts.push hint
      let (errorMessage, db2) := errorBlock p (strValue id_) describedBy 2
      describedBy := db2
      parts := parts.push errorMessage
      let before := get formGroup ["beforeInput"]
      if truthy before then
        parts := parts.push ("  " ++ slotContent before 2 false ++ "\n")
      let javascript := truthy (p.get "javascript")
      if javascript then
        parts := parts.push
          ("  <div\n    class=\"govuk-file-upload-wrapper" ++
            classesIf (p.get "wrapperClasses") ++
            "\"\n    data-module=\"govuk-file-upload\"" ++
            i18nAttributes "choose-files-button" (p.get "chooseFilesButtonText") .undef ++
            i18nAttributes "no-file-chosen" (p.get "noFileChosenText") .undef ++
            i18nAttributes "multiple-files-chosen" .undef (p.get "multipleFilesChosenText") ++
            i18nAttributes "drop-instruction" (p.get "dropInstructionText") .undef ++
            i18nAttributes "entered-drop-zone" (p.get "enteredDropZoneText") .undef ++
            i18nAttributes "left-drop-zone" (p.get "leftDropZoneText") .undef ++
            Attributes (p.get "wrapperAttributes") ++
            "\n  >\n")
      parts := parts.push
        ("  <input class=\"govuk-file-upload" ++
          classesIf (p.get "classes") ++
          flagIf " govuk-file-upload--error" (p.get "errorMessage") ++
          "\" id=\"" ++
          out id_ ++
          "\" name=\"" ++
          out (p.get "name") ++
          "\" type=\"file\"" ++
          flagIf " disabled" (p.get "disabled") ++
          flagIf " multiple" (p.get "multiple") ++
          attributeIf "aria-describedby" (if describedBy == "" then .undef else vStr describedBy) ++
          Attributes (p.get "attributes") ++
          ">\n")
      if javascript then
        parts := parts.push "  </div>\n"
      let after := get formGroup ["afterInput"]
      if truthy after then
        parts := parts.push ("  " ++ slotContent after 2 false ++ "\n")
      parts := parts.push "</div>"
      return String.join parts.toList

  partial def renderCharacterCount (p : Params) : String :=
    Id.run do
      let maxwords := p.get "maxwords"
      let maxlength := p.get "maxlength"
      let hasNoLimit := !truthy maxwords && !truthy maxlength
      let id_ := componentId p
      let descriptionNoLimit : Value :=
        if hasNoLimit then .undef
        else
          let limit := if truthy maxwords then maxwords else maxlength
          let unit := if truthy maxwords then "words" else "characters"
          let description :=
            let supplied := p.get "textareaDescriptionText"
            if truthy supplied then strValue supplied
            else "You can enter up to %{count} " ++ unit
          vStr (description.replace "%{count}" (strValue limit))
      let countMessage := p.get "countMessage"
      let mut countMessageHtml :=
        trim
            (renderHint
              (newParams #[
                ("text", descriptionNoLimit),
                ("id", vStr (strValue id_ ++ "-info")),
                ("classes",
                  vStr
                    ("govuk-character-count__message" ++
                      concatIf " " (get countMessage ["classes"])))
              ])) ++
          "\n"
      let formGroup := p.get "formGroup"
      let after := get formGroup ["afterInput"]
      if truthy after then
        let html := get after ["html"]
        if truthy html then
          countMessageHtml := countMessageHtml ++ trim (strValue html) ++ "\n"
        else
          countMessageHtml := countMessageHtml ++ out (get after ["text"]) ++ "\n"
      let mut attributesHtml :=
        Attributes
          (Params.toValue
            (newParams #[
              ("data-module", vStr "govuk-character-count"),
              ("data-maxlength", vObj (newParams #[("value", maxlength), ("optional", vBool true)])),
              ("data-threshold",
                vObj (newParams #[("value", p.get "threshold"), ("optional", vBool true)])),
              ("data-maxwords", vObj (newParams #[("value", maxwords), ("optional", vBool true)]))
            ]))
      let description := p.get "textareaDescriptionText"
      if hasNoLimit && truthy description then
        attributesHtml :=
          attributesHtml ++
            i18nAttributes "textarea-description" .undef
              (vObj (newParams #[("other", description)]))
      attributesHtml :=
        attributesHtml ++
          i18nAttributes "characters-under-limit" .undef (p.get "charactersUnderLimitText") ++
          i18nAttributes "characters-at-limit" (p.get "charactersAtLimitText") .undef ++
          i18nAttributes "characters-over-limit" .undef (p.get "charactersOverLimitText") ++
          i18nAttributes "words-under-limit" .undef (p.get "wordsUnderLimitText") ++
          i18nAttributes "words-at-limit" (p.get "wordsAtLimitText") .undef ++
          i18nAttributes "words-over-limit" .undef (p.get "wordsOverLimitText")
      attributesHtml := attributesHtml ++ appendedAttributes (get formGroup ["attributes"])
      let label := p.get "label"
      return trim
        (renderTextarea
          (newParams #[
            ("id", id_),
            ("name", p.get "name"),
            ("describedBy", vStr (strValue id_ ++ "-info")),
            ("rows", p.get "rows"),
            ("spellcheck", p.get "spellcheck"),
            ("value", p.get "value"),
            ("formGroup",
              vObj
                (newParams #[
                  ("classes",
                    vStr ("govuk-character-count" ++ concatIf " " (get formGroup ["classes"]))),
                  ("attributes", safe attributesHtml),
                  ("beforeInput", get formGroup ["beforeInput"]),
                  ("afterInput", vObj (newParams #[("html", safe countMessageHtml)]))
                ])),
            ("classes",
              vStr ("govuk-js-character-count" ++ concatIf " " (p.get "classes"))),
            ("label",
              vObj
                (newParams #[
                  ("html", get label ["html"]),
                  ("text", get label ["text"]),
                  ("classes", get label ["classes"]),
                  ("isPageHeading", get label ["isPageHeading"]),
                  ("attributes", get label ["attributes"]),
                  ("for", id_)
                ])),
            ("hint", p.get "hint"),
            ("errorMessage", p.get "errorMessage"),
            ("attributes", p.get "attributes")
          ]))

  partial def renderPasswordInput (p : Params) : String :=
    Id.run do
      let id_ := componentId p
      let formGroup := p.get "formGroup"
      let attributesHtml :=
        " data-module=\"govuk-password-input\"" ++
          i18nAttributes "show-password" (p.get "showPasswordText") .undef ++
          i18nAttributes "hide-password" (p.get "hidePasswordText") .undef ++
          i18nAttributes "show-password-aria-label" (p.get "showPasswordAriaLabelText") .undef ++
          i18nAttributes "hide-password-aria-label" (p.get "hidePasswordAriaLabelText") .undef ++
          i18nAttributes "password-shown-announcement" (p.get "passwordShownAnnouncementText") .undef ++
          i18nAttributes "password-hidden-announcement" (p.get "passwordHiddenAnnouncementText") .undef ++
          appendedAttributes (get formGroup ["attributes"])
      let button := p.get "button"
      let mut buttonHtml :=
        trim
            (renderButton
              (newParams #[
                ("type", vStr "button"),
                ("classes",
                  vStr
                    ("govuk-button--secondary govuk-password-input__toggle govuk-js-password-input-toggle" ++
                      concatIf " " (get button ["classes"]))),
                ("text", def_ (p.get "showPasswordText") (vStr "Show")),
                ("attributes",
                  vObj
                    (newParams #[
                      ("aria-controls", id_),
                      ("aria-label", def_ (p.get "showPasswordAriaLabelText") (vStr "Show password")),
                      ("hidden", vObj (newParams #[("value", vBool true), ("optional", vBool true)]))
                    ]))
              ])) ++
          "\n"
      let after := get formGroup ["afterInput"]
      if truthy after then
        let html := get after ["html"]
        if truthy html then
          buttonHtml := buttonHtml ++ trim (strValue html) ++ "\n"
        else
          buttonHtml := buttonHtml ++ out (get after ["text"]) ++ "\n"
      return trim
        (renderInput
          (newParams #[
            ("formGroup",
              vObj
                (newParams #[
                  ("classes",
                    vStr ("govuk-password-input" ++ concatIf " " (get formGroup ["classes"]))),
                  ("attributes", safe attributesHtml),
                  ("beforeInput", get formGroup ["beforeInput"]),
                  ("afterInput", vObj (newParams #[("html", safe buttonHtml)]))
                ])),
            ("inputWrapper", vObj (newParams #[("classes", vStr "govuk-password-input__wrapper")])),
            ("label", p.get "label"),
            ("hint", p.get "hint"),
            ("classes",
              vStr
                ("govuk-password-input__input govuk-js-password-input-input" ++
                  concatIf " " (p.get "classes"))),
            ("errorMessage", p.get "errorMessage"),
            ("id", id_),
            ("name", p.get "name"),
            ("type", vStr "password"),
            ("spellcheck", vBool false),
            ("autocapitalize", vStr "none"),
            ("autocomplete", defTruthy (p.get "autocomplete") (vStr "current-password")),
            ("value", p.get "value"),
            ("disabled", p.get "disabled"),
            ("describedBy", p.get "describedBy"),
            ("attributes", p.get "attributes")
          ]))

  partial def dateInputItem
      (p : Params) (item : Value) (anyItemHasError : Bool) (day month year : Value)
      (forcedRole : Option DateItemRole := none) : String :=
    Id.run do
      let mut itemName := get item ["name"]
      let mut itemValue := get item ["value"]
      let mut itemWidth := "2"
      let mut itemClasses := ""
      let itemHasError := dateItemHasError item
      let name := get item ["name"]
      if forcedRole == some .day ||
          (forcedRole.isNone &&
            truthy name &&
            contains name (.arr #[vStr "day", get day ["name"]])) then
        itemName := def_ name (vStr "day")
        itemValue := def_ itemValue (get day ["value"])
      else if forcedRole == some .month ||
          (forcedRole.isNone &&
            truthy name &&
            contains name (.arr #[vStr "month", get month ["name"]])) then
        itemName := def_ name (vStr "month")
        itemValue := def_ itemValue (get month ["value"])
      else if forcedRole == some .year ||
          (forcedRole.isNone &&
            truthy name &&
            contains name (.arr #[vStr "year", get year ["name"]])) then
        itemName := def_ name (vStr "year")
        itemValue := def_ itemValue (get year ["value"])
        itemWidth := "4"
      let classes := get item ["classes"]
      let hasErrorClass := truthy classes && contains (vStr "govuk-input--error") classes
      if !hasErrorClass &&
          (itemHasError ||
            (!looseEq (get item ["error"]) (vBool false) &&
              truthy (p.get "errorMessage") &&
              !anyItemHasError)) then
        itemClasses := trim (itemClasses ++ " govuk-input--error")
      if !truthy classes || !contains (vStr "govuk-input--width-") classes then
        itemClasses := trim (itemClasses ++ " govuk-input--width-" ++ itemWidth)
      if truthy classes then
        itemClasses := trim (itemClasses ++ " " ++ strValue classes)
      let mut namePrefix := ""
      let namePrefixOpt := p.get "namePrefix"
      if truthy namePrefixOpt then
        namePrefix := strValue namePrefixOpt ++ "-"
      let mut label := get item ["label"]
      if !truthy label then
        label := vStr (capitalise (strValue itemName))
      let mut id_ := get item ["id"]
      if !truthy id_ then
        id_ := vStr (strValue (p.get "id") ++ "-" ++ strValue itemName)
      let mut value := itemValue
      if isUndefined value then
        value := get (p.get "values") [namePrefix ++ strValue itemName]
      let inputHtml :=
        renderInput
          (newParams #[
            ("label", vObj (newParams #[("text", label), ("classes", vStr "govuk-date-input__label")])),
            ("id", id_),
            ("classes", vStr ("govuk-date-input__input" ++ concatIf " " (vStr itemClasses))),
            ("name", vStr (namePrefix ++ strValue itemName)),
            ("value", value),
            ("type", vStr "text"),
            ("inputmode", defTruthy (get item ["inputmode"]) (vStr "numeric")),
            ("autocomplete", get item ["autocomplete"]),
            ("pattern", get item ["pattern"]),
            ("attributes", get item ["attributes"])
          ])
      return ("<div class=\"govuk-date-input__item\">\n  " ++
        indent (trim inputHtml) 2 false ++
        "\n</div>")

  partial def renderCheckboxes (p : Params) : String :=
    Id.run do
      let mut idPrefix := p.get "idPrefix"
      if !truthy idPrefix then
        idPrefix := p.get "name"
      let fieldset := p.get "fieldset"
      let mut describedBy := ""
      let supplied := p.get "describedBy"
      if truthy supplied then
        describedBy := strValue supplied
      let suppliedFs := get fieldset ["describedBy"]
      if truthy suppliedFs then
        describedBy := strValue suppliedFs
      let hasFieldset := truthy fieldset
      let mut inner : Array String := #[]
      let (hint, db1) := hintBlock p (strValue idPrefix) describedBy 2
      describedBy := db1
      inner := inner.push hint
      let (errorMessage, db2) := errorBlock p (strValue idPrefix) describedBy 2
      describedBy := db2
      inner := inner.push errorMessage
      let formGroup := p.get "formGroup"
      inner := inner.push
        ("  <div class=\"govuk-checkboxes" ++
          classesIf (p.get "classes") ++
          "\"" ++
          Attributes (p.get "attributes") ++
          " data-module=\"govuk-checkboxes\">\n")
      let before := get formGroup ["beforeInputs"]
      if truthy before then
        inner := inner.push ("    " ++ slotContent before 4 false ++ "\n")
      for (item, idx) in (items (p.get "items")).zipIdx do
        if !truthy item then continue
        inner :=
          inner.push (checkboxItem p item (idx + 1) (strValue idPrefix) describedBy hasFieldset)
      let after := get formGroup ["afterInputs"]
      if truthy after then
        inner := inner.push ("    " ++ slotContent after 4 false ++ "\n")
      inner := inner.push "  </div>\n"
      return fieldsetWrapper p (String.join inner.toList) describedBy .undef false

  partial def renderRadios (p : Params) : String :=
    Id.run do
      let mut idPrefix := p.get "idPrefix"
      if !truthy idPrefix then
        idPrefix := p.get "name"
      let fieldset := p.get "fieldset"
      let mut describedBy := ""
      let supplied := get fieldset ["describedBy"]
      if truthy supplied then
        describedBy := strValue supplied
      let mut inner : Array String := #[]
      let (hint, db1) := hintBlock p (strValue idPrefix) describedBy 2
      describedBy := db1
      inner := inner.push hint
      let (errorMessage, db2) := errorBlock p (strValue idPrefix) describedBy 2
      describedBy := db2
      inner := inner.push errorMessage
      let formGroup := p.get "formGroup"
      inner := inner.push
        ("  <div class=\"govuk-radios" ++
          classesIf (p.get "classes") ++
          "\"" ++
          Attributes (p.get "attributes") ++
          " data-module=\"govuk-radios\">\n")
      let before := get formGroup ["beforeInputs"]
      if truthy before then
        inner := inner.push ("    " ++ slotContent before 4 false ++ "\n")
      for (item, idx) in (items (p.get "items")).zipIdx do
        if !truthy item then continue
        inner := inner.push (radioItem p item (idx + 1) (strValue idPrefix))
      let after := get formGroup ["afterInputs"]
      if truthy after then
        inner := inner.push ("    " ++ slotContent after 4 false ++ "\n")
      inner := inner.push "  </div>\n"
      return fieldsetWrapper p (String.join inner.toList) describedBy .undef false

  partial def renderDateInput (p : Params) : String :=
    Id.run do
      let fieldset := p.get "fieldset"
      let mut describedBy := ""
      let supplied := get fieldset ["describedBy"]
      if truthy supplied then
        describedBy := strValue supplied
      let values := p.get "values"
      let day :=
        def_ (p.get "day")
          (vObj
            (newParams #[
              ("name", vStr "day"),
              ("value", get values ["day"]),
              ("classes", vStr "govuk-input--width-2")
            ]))
      let month :=
        def_ (p.get "month")
          (vObj
            (newParams #[
              ("name", vStr "month"),
              ("value", get values ["month"]),
              ("classes", vStr "govuk-input--width-2")
            ]))
      let year :=
        def_ (p.get "year")
          (vObj
            (newParams #[
              ("name", vStr "year"),
              ("value", get values ["year"]),
              ("classes", vStr "govuk-input--width-4")
            ]))
      let suppliedItems := items (p.get "items")
      let useDefaults := suppliedItems.isEmpty
      let dateItems := if useDefaults then #[day, month, year] else suppliedItems
      let mut anyItemHasError := false
      for item in dateItems do
        if dateItemHasError item then
          anyItemHasError := true
      let mut inner : Array String := #[]
      let (hint, db1) := hintBlock p (strValue (p.get "id")) describedBy 2
      describedBy := db1
      inner := inner.push hint
      let (errorMessage, db2) := errorBlock p (strValue (p.get "id")) describedBy 2
      describedBy := db2
      inner := inner.push errorMessage
      let formGroup := p.get "formGroup"
      inner := inner.push
        ("  <div class=\"govuk-date-input" ++
          classesIf (p.get "classes") ++
          "\"" ++
          Attributes (p.get "attributes") ++
          attributeIf "id" (p.get "id") ++
          ">\n")
      let before := get formGroup ["beforeInputs"]
      if truthy before then
        inner := inner.push ("    " ++ slotContent before 4 false ++ "\n")
      if useDefaults then
        for (item, role) in #[(day, DateItemRole.day), (month, .month), (year, .year)] do
          if !truthy item then continue
          inner :=
            inner.push
              (indent
                (trim (dateInputItem p item anyItemHasError day month year (some role)))
                4 true ++ "\n")
      else
        for item in dateItems do
          if !truthy item then continue
          inner :=
            inner.push
              (indent (trim (dateInputItem p item anyItemHasError day month year none)) 4 true ++
                "\n")
      let after := get formGroup ["afterInputs"]
      if truthy after then
        inner := inner.push ("    " ++ slotContent after 4 false ++ "\n")
      inner := inner.push "  </div>\n"
      return fieldsetWrapper p (String.join inner.toList) describedBy (vStr "group") true
end

end Govuk.Components.Forms
