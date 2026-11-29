module Main (main) where

import System.IO (hSetEncoding, stdout, stdin, utf8)
import UniTrack.UI.CLI (iniciarCLI)

main :: IO ()
main = do
  hSetEncoding stdout utf8
  hSetEncoding stdin utf8
  iniciarCLI