/-
  Ordered Params and JSON decoding for GOV.UK Frontend macro options.

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/params.py.
-/

/-- JSON / macro option value kinds used by the renderers. -/
inductive Value where
  /-- Sentinel for a missing option (distinct from JSON null). -/
  | undef
  /-- JSON `null`. -/
  | null
  | bool (b : Bool)
  /-- JSON number preserving original spelling (JavaScript / fixture parity). -/
  | number (spelling : String)
  | str (s : String)
  /-- Trusted HTML that must be emitted without escaping (Nunjucks SafeString). -/
  | safe (s : String)
  | arr (items : Array Value)
  /-- Object with insertion-ordered entries. -/
  | obj (entries : Array (String × Value))
deriving Inhabited, Repr, BEq

/-- Ordered set of component options (Nunjucks object literal equivalent). -/
structure Params where
  entries : Array (String × Value) := #[]
deriving Inhabited, Repr

namespace Params

def empty : Params := {}

def keys (p : Params) : Array String :=
  p.entries.map (·.1)

def len (p : Params) : Nat :=
  p.entries.size

def isEmpty (p : Params) : Bool :=
  p.entries.isEmpty

def has (p : Params) (key : String) : Bool :=
  p.entries.any (·.1 == key)

def get (p : Params) (key : String) : Value :=
  match p.entries.find? (·.1 == key) with
  | some (_, v) => v
  | none => .undef

/-- Store a value, appending the key the first time it is seen so insertion order is kept. -/
def set (p : Params) (key : String) (value : Value) : Params :=
  match p.entries.findIdx? (·.1 == key) with
  | some i => { entries := p.entries.set! i (key, value) }
  | none => { entries := p.entries.push (key, value) }

def items (p : Params) : Array (String × Value) :=
  p.entries

def toValue (p : Params) : Value :=
  .obj p.entries

/-- Build Params from key/value pairs. -/
def ofPairs (pairs : Array (String × Value)) : Params :=
  pairs.foldl (fun p (k, v) => p.set k v) empty

end Params

/-- Convenience alias matching Python `new_params`. -/
def newParams (pairs : Array (String × Value)) : Params :=
  Params.ofPairs pairs

def Value.asParams : Value → Params
  | .obj entries => { entries }
  | _ => Params.empty

def Value.isUndef : Value → Bool
  | .undef => true
  | _ => false

def Value.isSafe : Value → Bool
  | .safe _ => true
  | _ => false

def Value.isNumber : Value → Bool
  | .number _ => true
  | _ => false

def Value.isBool : Value → Bool
  | .bool _ => true
  | _ => false

def Value.isParams : Value → Bool
  | .obj _ => true
  | _ => false

/-- Safe HTML constructor. -/
def safe (s : String) : Value :=
  .safe s

/-- Number constructor preserving spelling. -/
def number (spelling : String) : Value :=
  .number spelling

/-- String option value. -/
def vStr (s : String) : Value :=
  .str s

/-- Bool option value. -/
def vBool (b : Bool) : Value :=
  .bool b

/-- Object option value. -/
def vObj (p : Params) : Value :=
  p.toValue

private def isWs (c : Char) : Bool :=
  c == ' ' || c == '\t' || c == '\r' || c == '\n'

private def isDigit (c : Char) : Bool :=
  '0' ≤ c && c ≤ '9'

private def hexVal (c : Char) : Option Nat :=
  if isDigit c then some (c.toNat - '0'.toNat)
  else if 'a' ≤ c && c ≤ 'f' then some (10 + c.toNat - 'a'.toNat)
  else if 'A' ≤ c && c ≤ 'F' then some (10 + c.toNat - 'A'.toNat)
  else none

/-- Token-based JSON decoder preserving key order and number spelling. -/
structure JsonParser where
  text : String
  idx : String.Pos.Raw := 0

namespace JsonParser

def atEnd (p : JsonParser) : Bool :=
  p.idx == p.text.rawEndPos

def peek? (p : JsonParser) : Option Char :=
  String.Pos.Raw.get? p.text p.idx

def bump (p : JsonParser) : JsonParser × Option Char :=
  match String.Pos.Raw.get? p.text p.idx with
  | none => (p, none)
  | some c => ({ p with idx := String.Pos.Raw.next p.text p.idx }, some c)

def skipWs (p : JsonParser) : JsonParser :=
  Id.run do
    let mut cur := p
    while true do
      match cur.peek? with
      | some c =>
        if isWs c then
          cur := { cur with idx := String.Pos.Raw.next cur.text cur.idx }
        else
          break
      | none => break
    return cur

def startsWith (p : JsonParser) (lit : String) : Bool :=
  Id.run do
    let mut cur := p
    for c in lit.toList do
      match cur.bump with
      | (next, some c') =>
        if c' != c then return false
        cur := next
      | (_, none) => return false
    return true

def consumeLiteral (p : JsonParser) (lit : String) : Except String JsonParser :=
  if p.startsWith lit then
    Except.ok <| Id.run do
      let mut cur := p
      for _ in lit.toList do
        cur := (cur.bump).1
      return cur
  else
    Except.error s!"invalid literal at {p.idx}"

partial def parseStringBody (cur : JsonParser) (out : String) :
    Except String (String × JsonParser) := do
  match cur.peek? with
  | none => throw "unterminated string"
  | some '"' =>
    return (out, (cur.bump).1)
  | some '\\' =>
    let afterSlash := (cur.bump).1
    match afterSlash.bump with
    | (next, some '"') => parseStringBody next (out.push '"')
    | (next, some '\\') => parseStringBody next (out.push '\\')
    | (next, some '/') => parseStringBody next (out.push '/')
    | (next, some 'b') => parseStringBody next (out.push '\u0008')
    | (next, some 'f') => parseStringBody next (out.push '\u000c')
    | (next, some 'n') => parseStringBody next (out.push '\n')
    | (next, some 'r') => parseStringBody next (out.push '\r')
    | (next, some 't') => parseStringBody next (out.push '\t')
    | (next, some 'u') =>
      let mut hexPos := next
      let mut code : Nat := 0
      for _ in [:4] do
        match hexPos.bump with
        | (n2, some c) =>
          match hexVal c with
          | some n =>
            code := code * 16 + n
            hexPos := n2
          | none => throw "bad unicode escape"
        | (_, none) => throw "bad unicode escape"
      parseStringBody hexPos (out.push (Char.ofNat code))
    | _ => throw "bad escape"
  | some c =>
    parseStringBody (cur.bump).1 (out.push c)

partial def parseString (p : JsonParser) : Except String (String × JsonParser) := do
  match p.bump with
  | (p, some '"') => parseStringBody p ""
  | _ => throw "expected string"

partial def parseNumber (p : JsonParser) : Except String (String × JsonParser) := do
  let start := p.idx
  let mut cur := p
  if cur.peek? == some '-' then
    cur := (cur.bump).1
  match cur.peek? with
  | some '0' =>
    cur := (cur.bump).1
  | some c =>
    if '1' ≤ c && c ≤ '9' then
      while match cur.peek? with | some d => isDigit d | none => false do
        cur := (cur.bump).1
    else
      throw s!"invalid number at {start}"
  | none => throw s!"invalid number at {start}"
  if cur.peek? == some '.' then
    cur := (cur.bump).1
    match cur.peek? with
    | some c =>
      if !(isDigit c) then throw s!"invalid number at {start}"
    | none => throw s!"invalid number at {start}"
    while match cur.peek? with | some d => isDigit d | none => false do
      cur := (cur.bump).1
  match cur.peek? with
  | some 'e' | some 'E' =>
    cur := (cur.bump).1
    match cur.peek? with
    | some '+' | some '-' =>
      cur := (cur.bump).1
    | _ => pure ()
    match cur.peek? with
    | some c =>
      if !(isDigit c) then throw s!"invalid number at {start}"
    | none => throw s!"invalid number at {start}"
    while match cur.peek? with | some d => isDigit d | none => false do
      cur := (cur.bump).1
  | _ => pure ()
  let spelling := String.Pos.Raw.extract cur.text start cur.idx
  return (spelling, cur)

mutual
  partial def parseValue (p : JsonParser) : Except String (Value × JsonParser) := do
    let p := p.skipWs
    match p.peek? with
    | some '{' => parseObject p
    | some '[' => parseArray p
    | some '"' =>
      let (s, p) ← parseString p
      return (.str s, p)
    | some 't' =>
      let p ← consumeLiteral p "true"
      return (.bool true, p)
    | some 'f' =>
      let p ← consumeLiteral p "false"
      return (.bool false, p)
    | some 'n' =>
      let p ← consumeLiteral p "null"
      return (.null, p)
    | some '-' =>
      let (n, p) ← parseNumber p
      return (.number n, p)
    | some c =>
      if isDigit c then
        let (n, p) ← parseNumber p
        return (.number n, p)
      else
        throw s!"unexpected character {c}"
    | none => throw "Expecting value"

  partial def parseObjectEntries (cur : JsonParser) (params : Params) :
      Except String (Value × JsonParser) := do
    let cur := cur.skipWs
    let (key, afterKey) ← parseString cur
    let cur := afterKey.skipWs
    let cur ← match cur.bump with
      | (afterColon, some ':') => pure afterColon
      | _ => throw "Expecting ':'"
    let (value, afterValue) ← parseValue cur
    let params := params.set key value
    let cur := afterValue.skipWs
    match cur.bump with
    | (after, some '}') => return (params.toValue, after)
    | (after, some ',') => parseObjectEntries after params
    | _ => throw "Expecting ',' or '}'"

  partial def parseObject (p0 : JsonParser) : Except String (Value × JsonParser) := do
    let cur := (p0.bump).1 |>.skipWs -- consume '{'
    if cur.peek? == some '}' then
      return (Params.empty.toValue, (cur.bump).1)
    else
      parseObjectEntries cur Params.empty

  partial def parseArrayItems (cur : JsonParser) (items : Array Value) :
      Except String (Value × JsonParser) := do
    let (value, afterValue) ← parseValue cur
    let items := items.push value
    let cur := afterValue.skipWs
    match cur.bump with
    | (after, some ']') => return (.arr items, after)
    | (after, some ',') => parseArrayItems after items
    | _ => throw "Expecting ',' or ']'"

  partial def parseArray (p0 : JsonParser) : Except String (Value × JsonParser) := do
    let cur := (p0.bump).1 |>.skipWs -- consume '['
    if cur.peek? == some ']' then
      return (.arr #[], (cur.bump).1)
    else
      parseArrayItems cur #[]
end

end JsonParser

/-- Decode a JSON value, preserving object key order and number spelling. -/
def parseJsonValue (data : String) : Except String Value := do
  let p : JsonParser := { text := data }
  let (value, p) ← JsonParser.parseValue p
  let p := p.skipWs
  if !p.atEnd then
    throw "unexpected data after JSON value"
  return value

/-- Decode JSON text into Params / list / str / bool / Number / null. -/
def parseJson (data : String) : Except String Value :=
  parseJsonValue data

/-- Convert a Params recursively (identity). Kept for API symmetry with Python. -/
def paramsFromMapping (data : Params) : Params :=
  data
