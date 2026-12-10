/-
  In-memory session store, session cookie names and the confirmation reference.
-/

import GovukExample.Service
import Std.Data.HashMap
import Std.Internal.UV.System

namespace GovukExample.Session

open GovukExample.Service
open Std.Internal.UV
open Std

def cookieName : String := "rod_session"
def hostCookieName : String := "__Host-session"
def maxAge : Nat := 4 * 60 * 60
def choiceAccept : String := "accept"
def choiceReject : String := "reject"

structure FlashErrors where
  path : String
  items : Array FieldError
deriving Repr, Inhabited

structure FlashNotice where
  path : String
  text : String
deriving Repr, Inhabited

structure Session where
  id : String
  csrf : String
  application : Application
  cookieChoice : String := ""
  cookieBanner : String := ""
  errors : Option FlashErrors := none
  notice : Option FlashNotice := none
deriving Repr, Inhabited

structure StoreState where
  sessions : HashMap String Session := {}
  expires : HashMap String Nat := {}
  maxAge : Nat := maxAge
deriving Inhabited

private def hexChar (n : Nat) : Char :=
  let hex := #['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f']
  hex[n % 16]!

private def bytesToHex (bytes : ByteArray) : String := Id.run do
  let mut chars : List Char := []
  for b in bytes do
    chars := hexChar (b.toNat % 16) :: hexChar (b.toNat >>> 4) :: chars
  return String.ofList chars.reverse

/-- Cryptographically secure random hex string of `nBytes` bytes (2n hex chars). -/
def randomHex (nBytes : UInt64) : IO String := do
  let promise ← System.random nBytes
  let result ← IO.wait promise.result!
  match result with
  | .ok bytes => return bytesToHex bytes
  | .error e => throw e

def newSession : IO Session := do
  let id ← randomHex 16
  let csrf ← randomHex 16
  return {
    id
    csrf
    application := newApplication
  }

def nowEpoch : IO Nat := do
  let ms ← IO.monoMsNow
  return ms / 1000

structure Store where
  state : IO.Ref StoreState

def Store.create : IO Store := do
  let state ← IO.mkRef ({ } : StoreState)
  return { state }

private def forget (st : StoreState) (sid : String) : StoreState :=
  { st with sessions := st.sessions.erase sid, expires := st.expires.erase sid }

private def sweep (st : StoreState) (now : Nat) : StoreState := Id.run do
  let mut out := st
  for entry in st.expires.toList do
    let sid := entry.1
    let exp := entry.2
    if exp ≤ now then
      out := forget out sid
  return out

def Store.save (self : Store) (session : Session) : IO Unit := do
  let now ← nowEpoch
  self.state.modify fun st =>
    let st := sweep st now
    {
      st with
      sessions := st.sessions.insert session.id session
      expires := st.expires.insert session.id (now + st.maxAge)
    }

def Store.createSession (self : Store) : IO Session := do
  let session ← newSession
  self.save session
  return session

private def idOk (sid : String) : Bool :=
  sid.length == 32 && sid.all fun c =>
    ('0' ≤ c && c ≤ '9') || ('a' ≤ c && c ≤ 'f')

def Store.get (self : Store) (id? : Option String) : IO (Option Session) := do
  match id? with
  | none => return none
  | some sid =>
    if !idOk sid then return none
    let now ← nowEpoch
    self.state.modifyGet fun st =>
      let st := sweep st now
      match st.expires[sid]? with
      | none => (none, st)
      | some exp =>
        if exp ≤ now then
          (none, forget st sid)
        else
          (st.sessions[sid]?, st)

/-- "FR" plus eight digits derived from the session id. -/
def referenceFor (sessionId : String) : String :=
  let pref := sessionId.take 8 |>.copy
  let value :=
    if pref.all fun c =>
        ('0' ≤ c && c ≤ '9') || ('a' ≤ c && c ≤ 'f') || ('A' ≤ c && c ≤ 'F')
    then
      match ("0x" ++ pref).toNat? with
      | some n => n
      | none => 0
    else 0
  let digits := toString value
  let padded :=
    if digits.length ≥ 8 then digits.takeEnd 8 |>.copy
    else String.ofList (List.replicate (8 - digits.length) '0') ++ digits
  "FR" ++ (padded.takeEnd 8 |>.copy)

end GovukExample.Session
