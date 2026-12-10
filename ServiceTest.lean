/-
  Minimal lake test driver: exact validation messages from the journey.
-/

import GovukExample.Service

open GovukExample.Service

def expect (label : String) (got want : String) : IO Unit := do
  if got != want then
    throw <| IO.userError s!"{label}: want {repr want}, got {repr got}"

def main : IO Unit := do
  match (validateLicenceLength "").toList with
  | [e] => expect "licence" e.text "Select how long you need the licence for"
  | _ => throw <| IO.userError "licence: expected one error"
  match (validateName "").toList with
  | [e] => expect "name" e.text "Enter your full name"
  | _ => throw <| IO.userError "name: expected one error"
  match (validateCountry "").toList with
  | [e] => expect "country" e.text "Select where you will fish"
  | _ => throw <| IO.userError "country: expected one error"
  match (validateEmail "not-an-email").toList with
  | [e] =>
    expect "email" e.text "Enter an email address in the correct format, like name@example.com"
  | _ => throw <| IO.userError "email: expected one error"
  match (validateCookieChoice "").toList with
  | [e] => expect "cookie" e.text "Select yes if you want to accept analytics cookies"
  | _ => throw <| IO.userError "cookie: expected one error"
  IO.println "service validation messages ok"
