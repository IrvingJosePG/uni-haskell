module TestFramework
  ( TestCase(..)
  , TestSuite(..)
  , assertBool
  , assertEqual
  , assertApproxEqual
  , runSuites
  ) where

import System.Exit (exitFailure, exitSuccess)

data TestCase = TestCase
  { caseName   :: String
  , caseResult :: Either String ()
  }

data TestSuite = TestSuite
  { suiteName  :: String
  , suiteCases :: [TestCase]
  }

assertBool :: String -> Bool -> Either String ()
assertBool _ True    = Right ()
assertBool msg False = Left msg

assertEqual :: (Eq a, Show a) => String -> a -> a -> Either String ()
assertEqual label esperado actual
  | esperado == actual = Right ()
  | otherwise          = Left (label ++ " -> Esperado: " ++ show esperado ++ ", Obtenido: " ++ show actual)

assertApproxEqual :: String -> Double -> Double -> Double -> Either String ()
assertApproxEqual label tolerancia esperado actual
  | abs (esperado - actual) <= tolerancia = Right ()
  | otherwise = Left (label ++ " -> Esperado: " ++ show esperado ++ " (+/- " ++ show tolerancia ++ "), Obtenido: " ++ show actual)

runSuite :: TestSuite -> IO (Int, Int)
runSuite suite = do
  putStrLn $ "\n[SUITE] " ++ suiteName suite
  resultados <- mapM evaluarCaso (suiteCases suite)
  let aprobadas = length (filter id resultados)
      fallidas  = length (filter not resultados)
  putStrLn $ "  -> " ++ show aprobadas ++ " aprobadas, " ++ show fallidas ++ " fallidas."
  return (aprobadas, fallidas)
  where
    evaluarCaso tc =
      case caseResult tc of
        Right () -> do
          putStrLn $ "  [PASS] " ++ caseName tc
          return True
        Left err -> do
          putStrLn $ "  [FAIL] " ++ caseName tc ++ " (" ++ err ++ ")"
          return False

runSuites :: [TestSuite] -> IO ()
runSuites suites = do
  putStrLn "===================================================="
  putStrLn "   EJECUCION DE SUITE DE PRUEBAS UNITRACK"
  putStrLn "===================================================="
  conteos <- mapM runSuite suites
  let totalPass = sum (map fst conteos)
      totalFail = sum (map snd conteos)
  putStrLn "\n===================================================="
  putStrLn $ "RESUMEN FINAL: " ++ show totalPass ++ " aprobadas, " ++ show totalFail ++ " fallidas."
  putStrLn "===================================================="
  if totalFail == 0 then exitSuccess else exitFailure