/-
  Attribute and i18n helpers matching Nunjucks macros.

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/attributes.py.
-/

import Govuk.Params
import Govuk.Nunjucks

namespace Govuk.Attributes

open Govuk Govuk.Nunjucks

/-- Render a single entry of the `attributes` option. -/
def attrEntry (name : String) (item : Value) : String :=
  let (value, optional) :=
    match item with
    | .obj entries =>
      let p : Params := { entries }
      let optional := match p.get "optional" with | .bool true => true | _ => false
      (p.get "value", optional)
    | other => (other, false)
  let empty := match value with | .null | .undef => true | _ => false
  let escaped :=
    if empty then ""
    else
      match value with
      | .safe s => s
      | _ => escape (strValue value)
  if optional then
    match value with
    | .bool true => " " ++ escape name
    | .bool false => ""
    | _ =>
      if empty then ""
      else " " ++ escape name ++ "=\"" ++ escaped ++ "\""
  else
    " " ++ escape name ++ "=\"" ++ escaped ++ "\""

/-- Render the `attributes` option like Frontend's private `govukAttributes` macro. -/
def Attributes (value : Value) : String :=
  match value with
  | .safe s => s
  | .str s => s
  | .obj entries =>
    let p : Params := { entries }
    String.join (p.keys.toList.map fun name => attrEntry name (p.get name))
  | _ => ""

/-- Render translated text into `data-i18n.*` attributes. -/
def i18nAttributes (key : String) (message messages : Value) : String :=
  if truthy messages then
    match messages with
    | .obj entries =>
      let p : Params := { entries }
      String.join
        (p.keys.toList.map fun rule =>
          " data-i18n." ++ key ++ "." ++ rule ++ "=\"" ++
            escape (strValue (p.get rule)) ++ "\"")
    | _ => ""
  else if truthy message then
    " data-i18n." ++ key ++ "=\"" ++ escape (strValue message) ++ "\""
  else
    ""

/-- Render ` name="value"` when the option is truthy. -/
def attributeIf (name : String) (value : Value) : String :=
  if !truthy value then ""
  else " " ++ name ++ "=\"" ++ out value ++ "\""

/-- Render ` some-class` when the option is truthy. -/
def classesIf (value : Value) : String :=
  if !truthy value then ""
  else " " ++ out value

/-- Render a literal suffix when the option is truthy. -/
def flagIf (suffix : String) (value : Value) : String :=
  if !truthy value then "" else suffix

/-- Render `x.html | safe if x.html else x.text`. -/
def content (params : Value) (htmlKey textKey : String) : String :=
  let html := get params [htmlKey]
  if truthy html then strValue html
  else out (get params [textKey])

def contentParams (p : Params) (htmlKey textKey : String) : String :=
  content p.toValue htmlKey textKey

/-- Render `x.html | safe | trim | indent(width) if x.html else x.text`. -/
def contentIndent (params : Value) (htmlKey textKey : String) (width : Nat) : String :=
  let html := get params [htmlKey]
  if truthy html then indent (trim (strValue html)) width false
  else out (get params [textKey])

def contentIndentParams (p : Params) (htmlKey textKey : String) (width : Nat) : String :=
  contentIndent p.toValue htmlKey textKey width

end Govuk.Attributes
