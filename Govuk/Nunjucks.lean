/-
  Nunjucks-parity filters: escape, indent, length, and related helpers.

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/nunjucks.py.
-/

import Govuk.Params

namespace Govuk.Nunjucks

open Govuk

/-- Nunjucks' escape filter for a plain string (backslash included). -/
def escape (text : String) : String :=
  text.foldl
    (fun acc c =>
      acc ++
        match c with
        | '&' => "&amp;"
        | '"' => "&quot;"
        | '\'' => "&#39;"
        | '<' => "&lt;"
        | '>' => "&gt;"
        | '\\' => "&#92;"
        | _ => String.ofList [c])
    ""

/-- Walk a chain of option names; return undef when the chain leaves an object. -/
def get (value : Value) (names : List String) : Value :=
  names.foldl
    (fun cur name =>
      match cur with
      | .obj entries => Params.get { entries } name
      | _ => .undef)
    value

/-- Return value as an array, or `#[]` when it is not an array. -/
def items (value : Value) : Array Value :=
  match value with
  | .arr xs => xs
  | _ => #[]

/-- Return the index'th element of an array option, or undef when out of range. -/
def atIdx (value : Value) (index : Nat) : Value :=
  match (items value)[index]? with
  | some v => v
  | none => .undef

/-- Parse a JSON number spelling into a Float when possible. -/
partial def parseFloat? (text : String) : Option Float :=
  Id.run do
    let mut i : String.Pos.Raw := 0
    let s := text
    let mut neg := false
    if String.Pos.Raw.get? s i == some '-' then
      neg := true
      i := String.Pos.Raw.next s i
    let mut intDigits : Nat := 0
    let mut sawDigit := false
    if String.Pos.Raw.get? s i == some '0' then
      sawDigit := true
      i := String.Pos.Raw.next s i
    else
      while match String.Pos.Raw.get? s i with | some c => '0' ≤ c && c ≤ '9' | none => false do
        sawDigit := true
        let c := (String.Pos.Raw.get? s i).getD '0'
        intDigits := intDigits * 10 + (c.toNat - '0'.toNat)
        i := String.Pos.Raw.next s i
    let mut fracDigits : Nat := 0
    let mut fracLen : Nat := 0
    if String.Pos.Raw.get? s i == some '.' then
      i := String.Pos.Raw.next s i
      while match String.Pos.Raw.get? s i with | some c => '0' ≤ c && c ≤ '9' | none => false do
        sawDigit := true
        let c := (String.Pos.Raw.get? s i).getD '0'
        fracDigits := fracDigits * 10 + (c.toNat - '0'.toNat)
        fracLen := fracLen + 1
        i := String.Pos.Raw.next s i
    if !sawDigit then
      return none
    let mut exp : Int := 0
    let mut expNeg := false
    match String.Pos.Raw.get? s i with
    | some 'e' | some 'E' =>
      i := String.Pos.Raw.next s i
      match String.Pos.Raw.get? s i with
      | some '-' =>
        expNeg := true
        i := String.Pos.Raw.next s i
      | some '+' =>
        i := String.Pos.Raw.next s i
      | _ => pure ()
      let mut sawExp := false
      let mut expAbs : Nat := 0
      while match String.Pos.Raw.get? s i with | some c => '0' ≤ c && c ≤ '9' | none => false do
        sawExp := true
        let c := (String.Pos.Raw.get? s i).getD '0'
        expAbs := expAbs * 10 + (c.toNat - '0'.toNat)
        i := String.Pos.Raw.next s i
      if !sawExp then
        return none
      exp := if expNeg then -Int.ofNat expAbs else Int.ofNat expAbs
    | _ => pure ()
    if i != s.rawEndPos then
      return none
    let mantissa : Nat := intDigits * (Nat.pow 10 fracLen) + fracDigits
    let e : Int := exp - Int.ofNat fracLen
    let f :=
      if e ≥ 0 then
        Float.ofScientific mantissa false e.toNat
      else
        Float.ofScientific mantissa true ((-e).toNat)
    return some (if neg then -f else f)

/-- JavaScript truthiness (empty list/Params are truthy). -/
def truthy (value : Value) : Bool :=
  match value with
  | .null | .undef => false
  | .bool b => b
  | .number spelling =>
    match parseFloat? spelling with
    | some f => f != 0.0
    | none => false
  | .str s => !s.isEmpty
  | .safe s => !s.isEmpty
  | .arr _ | .obj _ => true

def isUndefined (value : Value) : Bool :=
  value.isUndef

/-- Strip trailing `0`s and a trailing `.` from a float rendering. -/
private def stripFloatZeros (text : String) : String :=
  let trimmed :=
    ((text.toSlice.dropEndWhile (· == '0')).dropEndWhile (· == '.')).copy
  if trimmed.isEmpty || trimmed == "-" then "0" else trimmed

/-- Render a JSON number the way JavaScript prints it (fixture parity). -/
def formatNumber (spelling : String) : String :=
  match spelling.toInt? with
  | some n => toString n
  | none =>
    match parseFloat? spelling with
    | some f =>
      -- Match Python `f"{float(text):.16f}".rstrip("0").rstrip(".") or "0"`.
      -- Lean's Float.toString uses a fixed fraction; strip trailing zeros.
      stripFloatZeros f.toString
    | none => spelling

/-- Convert a value to the string JavaScript would produce, before escaping. -/
partial def strValue : Value → String
  | .null | .undef => ""
  | .safe s => s
  | .number spelling => formatNumber spelling
  | .str s => s
  | .bool true => "true"
  | .bool false => "false"
  | .arr items =>
    String.intercalate "," (items.toList.map strValue)
  | .obj _ => "[object Object]"

/-- Alias for call sites that expect a short name. -/
abbrev str_ := strValue

/-- Render a value for a `{{ }}` expression: Safe passes through, else escape. -/
def out (value : Value) : String :=
  match value with
  | .safe s => s
  | _ => escape (strValue value)

/-- Nunjucks' trim filter. -/
def trim (text : String) : String :=
  text.trimAscii.copy

/-- Prefix every line with width spaces, skipping the first unless first is True. -/
def indent (text : String) (width : Nat) (first : Bool) : String :=
  if text.isEmpty then
    ""
  else
    let padding := String.ofList (List.replicate width ' ')
    let lines := text.splitOn "\n"
    String.intercalate "\n"
      (lines.mapIdx fun i line =>
        if i == 0 && !first then line else padding ++ line)

/-- Nunjucks' `default(fallback)`: only when the option is undefined. -/
def def_ (value fallback : Value) : Value :=
  if isUndefined value then fallback else value

/-- Nunjucks' `default(fallback, true)`: also replaces falsy values. -/
def defTruthy (value fallback : Value) : Value :=
  if truthy value then value else fallback

/-- Nunjucks' length filter. -/
def length (value : Value) : Nat :=
  match value with
  | .null | .undef | .bool _ | .number _ => 0
  | .arr xs => xs.size
  | .obj entries => entries.size
  | .safe s | .str s => s.length

private def boolToNumber (b : Bool) : Value :=
  .number (if b then "1" else "0")

private def numeric (text : String) : Float :=
  (parseFloat? text).getD 0.0

private def sameNumber (left right : String) : Bool :=
  let trimmed :=
    let t := trim right
    if t.isEmpty then "0" else t
  match parseFloat? trimmed with
  | some v => numeric left == v
  | none => false

/-- JavaScript `==` for the value kinds the macros compare. -/
partial def looseEq (left right : Value) : Bool :=
  let leftNil := match left with | .null | .undef => true | _ => false
  let rightNil := match right with | .null | .undef => true | _ => false
  if leftNil || rightNil then
    leftNil && rightNil
  else
    match left, right with
    | .bool a, .bool b => a == b
    | .bool a, _ => looseEq (boolToNumber a) right
    | _, .bool b => looseEq left (boolToNumber b)
    | .number a, .number b => numeric a == numeric b
    | .number a, _ => sameNumber a (strValue right)
    | _, .number b => sameNumber b (strValue left)
    | _, _ => strValue left == strValue right

/-- JavaScript `===`. -/
def strictEq (left right : Value) : Bool :=
  if isUndefined left || isUndefined right then
    isUndefined left && isUndefined right
  else
    match left, right with
    | .null, .null => true
    | .null, _ | _, .null => false
    | .number a, .number b => numeric a == numeric b
    | .number _, _ | _, .number _ => false
    | .bool a, .bool b => a == b
    | .str a, .str b => a == b
    | .safe a, .safe b => a == b
    | .arr a, .arr b => a == b
    | .obj a, .obj b => a == b
    | _, _ => false

/-- Nunjucks `in` operator. -/
def contains (needle haystack : Value) : Bool :=
  let n := strValue needle
  match haystack with
  | .safe s => (s.contains n : Bool)
  | .str s => (s.contains n : Bool)
  | .arr xs => xs.any (fun item => strictEq needle item)
  | .obj entries => Params.has { entries } n
  | _ => false

/-- `(" " + option if option)` idiom — missing option contributes nothing. -/
def concatIf (pre : String) (value : Value) : String :=
  if !truthy value then "" else pre ++ strValue value

/-- Render a heading level option, falling back when not set. -/
def heading (level : Value) (fallback : String) : String :=
  if truthy level then strValue level else fallback

/-- Params helpers used by attributes / components. -/
def getParams (p : Params) (names : List String) : Value :=
  get p.toValue names

def truthyParamsKey (p : Params) (key : String) : Bool :=
  truthy (p.get key)

end Govuk.Nunjucks
