import Std.Http

open Std Async Http Server

structure H where
instance : Handler H where
  onRequest _ _ := do
    Response.ok |>.text "hello\n"

def main : IO Unit := do
  let stdout ← IO.getStdout
  stdout.putStrLn "starting hello server on 127.0.0.1:3031"
  stdout.flush
  let addr : Net.SocketAddress := .v4 ⟨.ofParts 127 0 0 1, 3031⟩
  Async.block do
    let server ← Server.serve addr (H.mk)
    (← IO.getStdout).putStrLn "listening"
    (← IO.getStdout).flush
    server.waitShutdown
