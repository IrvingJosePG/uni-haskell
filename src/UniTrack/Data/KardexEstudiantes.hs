module UniTrack.Data.KardexEstudiantes
  ( historialKardex
  , buscarRegistrosPorMatricula
  , matriculasRegistradas
  ) where

import Data.List (nub)
import Text.Printf (printf)
import UniTrack.Data.PlanEstudios (catalogoMaterias)
import UniTrack.Domain.Types

-- | Historial completo: 10 casos frontera explicitos + 170 estudiantes generados por cohorte (180 alumnos)
historialKardex :: [RegistroKardex]
historialKardex =
  let base = casosFrontera
      generados = generarCohorteEstudiantes (length base + 1)
  in base ++ generados

-- | 10 estudiantes de control con casos frontera exactos para auditoria y pruebas unitarias
casosFrontera :: [RegistroKardex]
casosFrontera =
  -- Alumno 1: 23161001 - Excelencia (Promedio >= 90, 0 reprobadas, todo Ordinario, >= 20 creditos)
  [ RegistroKardex 1  "23161001" "Sofia Mendoza Ruiz"       CalculoDiferencial            95.0 Ordinario
  , RegistroKardex 2  "23161001" "Sofia Mendoza Ruiz"       FundamentosProgramacion       98.0 Ordinario
  , RegistroKardex 3  "23161001" "Sofia Mendoza Ruiz"       MatematicasDiscretas          92.0 Ordinario
  , RegistroKardex 4  "23161001" "Sofia Mendoza Ruiz"       EstructuraDatos               96.0 Ordinario
  , RegistroKardex 5  "23161001" "Sofia Mendoza Ruiz"       FundamentosBaseDatos          94.0 Ordinario
  , RegistroKardex 6  "23161001" "Sofia Mendoza Ruiz"       ProgramacionLogicaFuncional   97.0 Ordinario

  -- Alumno 2: 23161002 - Regular (Todas aprobadas >= 70, promedio < 90)
  , RegistroKardex 7  "23161002" "Carlos Ramirez Lopez"     CalculoDiferencial            78.0 Ordinario
  , RegistroKardex 8  "23161002" "Carlos Ramirez Lopez"     FundamentosProgramacion       85.0 Ordinario
  , RegistroKardex 9  "23161002" "Carlos Ramirez Lopez"     CalculoIntegral               74.0 Ordinario
  , RegistroKardex 10 "23161002" "Carlos Ramirez Lopez"     ProgramacionOrientadaObjetos  82.0 Ordinario
  , RegistroKardex 11 "23161002" "Carlos Ramirez Lopez"     AlgebraLineal                 80.0 Ordinario
  , RegistroKardex 12 "23161002" "Carlos Ramirez Lopez"     SistemasOperativosI           88.0 Ordinario

  -- Alumno 3: 23161003 - Irregular (1 materia reprobada en Ordinario)
  , RegistroKardex 13 "23161003" "Valeria Ortiz Gomez"      CalculoDiferencial            84.0 Ordinario
  , RegistroKardex 14 "23161003" "Valeria Ortiz Gomez"      FundamentosProgramacion       90.0 Ordinario
  , RegistroKardex 15 "23161003" "Valeria Ortiz Gomez"      CalculoIntegral               65.0 Ordinario
  , RegistroKardex 16 "23161003" "Valeria Ortiz Gomez"      EstructuraDatos               81.0 Ordinario
  , RegistroKardex 17 "23161003" "Valeria Ortiz Gomez"      TallerEtica                   92.0 Ordinario
  , RegistroKardex 18 "23161003" "Valeria Ortiz Gomez"      ProbabilidadEstadistica       76.0 Ordinario

  -- Alumno 4: 23161004 - RiesgoEspecial (Reprobada en Repeticion -> se va a Especial)
  , RegistroKardex 19 "23161004" "Diego Herrera Castaneda"  CalculoDiferencial            72.0 Ordinario
  , RegistroKardex 20 "23161004" "Diego Herrera Castaneda"  CalculoIntegral               60.0 Repeticion
  , RegistroKardex 21 "23161004" "Diego Herrera Castaneda"  AlgebraLineal                 68.0 Ordinario
  , RegistroKardex 22 "23161004" "Diego Herrera Castaneda"  FundamentosProgramacion       75.0 Ordinario
  , RegistroKardex 23 "23161004" "Diego Herrera Castaneda"  Quimica                       71.0 Ordinario
  , RegistroKardex 24 "23161004" "Diego Herrera Castaneda"  FisicaGeneral                 64.0 Ordinario

  -- Alumno 5: 23161005 - Frontera Excelencia Exacta (Promedio 90.00 cerrado, >= 20 creditos)
  , RegistroKardex 25 "23161005" "Mariana Silva Torres"     CalculoDiferencial            90.0 Ordinario
  , RegistroKardex 26 "23161005" "Mariana Silva Torres"     FundamentosProgramacion       90.0 Ordinario
  , RegistroKardex 27 "23161005" "Mariana Silva Torres"     AlgebraLineal                 90.0 Ordinario
  , RegistroKardex 28 "23161005" "Mariana Silva Torres"     EstructuraDatos               90.0 Ordinario
  , RegistroKardex 29 "23161005" "Mariana Silva Torres"     TallerAdministracion          90.0 Ordinario
  , RegistroKardex 30 "23161005" "Mariana Silva Torres"     CulturaEmpresarial            90.0 Ordinario

  -- Alumno 6: 23161006 - Regular por tener Repeticion aprobada (Promedio >= 90 pero no todo Ordinario)
  , RegistroKardex 31 "23161006" "Andres Morales Vega"      CalculoDiferencial            95.0 Repeticion
  , RegistroKardex 32 "23161006" "Andres Morales Vega"      FundamentosProgramacion       94.0 Ordinario
  , RegistroKardex 33 "23161006" "Andres Morales Vega"      EstructuraDatos               96.0 Ordinario
  , RegistroKardex 34 "23161006" "Andres Morales Vega"      TopicosAvanzadosProgramacion  92.0 Ordinario
  , RegistroKardex 35 "23161006" "Andres Morales Vega"      FundamentosBaseDatos          93.0 Ordinario
  , RegistroKardex 36 "23161006" "Andres Morales Vega"      ProgramacionLogicaFuncional   95.0 Ordinario

  -- Alumno 7: 23161007 - Frontera Aprobacion (Calificacion exacta 70.0 y 69.5)
  , RegistroKardex 37 "23161007" "Fernanda Cruz Jimenez"    CalculoDiferencial            70.0 Ordinario
  , RegistroKardex 38 "23161007" "Fernanda Cruz Jimenez"    CalculoIntegral               69.5 Ordinario
  , RegistroKardex 39 "23161007" "Fernanda Cruz Jimenez"    FundamentosProgramacion       80.0 Ordinario
  , RegistroKardex 40 "23161007" "Fernanda Cruz Jimenez"    ProgramacionOrientadaObjetos  77.0 Ordinario
  , RegistroKardex 41 "23161007" "Fernanda Cruz Jimenez"    TallerEtica                   85.0 Ordinario
  , RegistroKardex 42 "23161007" "Fernanda Cruz Jimenez"    ContabilidadFinanciera        79.0 Ordinario

  -- Alumno 8: 23161008 - RiesgoEspecial (3 materias reprobadas en Ordinario)
  , RegistroKardex 43 "23161008" "Jorge Luis Navarro"       CalculoDiferencial            58.0 Ordinario
  , RegistroKardex 44 "23161008" "Jorge Luis Navarro"       MatematicasDiscretas          62.0 Ordinario
  , RegistroKardex 45 "23161008" "Jorge Luis Navarro"       FundamentosProgramacion       55.0 Ordinario
  , RegistroKardex 46 "23161008" "Jorge Luis Navarro"       TallerEtica                   78.0 Ordinario
  , RegistroKardex 47 "23161008" "Jorge Luis Navarro"       FundamentosInvestigacion      81.0 Ordinario
  , RegistroKardex 48 "23161008" "Jorge Luis Navarro"       Quimica                       73.0 Ordinario

  -- Alumno 9: 23161009 - Excelencia (Semestres avanzados)
  , RegistroKardex 49 "23161009" "Paola Aguilar Sanchez"    EcuacionesDiferenciales       93.0 Ordinario
  , RegistroKardex 50 "23161009" "Paola Aguilar Sanchez"    MetodosNumericos              91.0 Ordinario
  , RegistroKardex 51 "23161009" "Paola Aguilar Sanchez"    TopicosAvanzadosProgramacion  96.0 Ordinario
  , RegistroKardex 52 "23161009" "Paola Aguilar Sanchez"    Simulacion                    94.0 Ordinario
  , RegistroKardex 53 "23161009" "Paola Aguilar Sanchez"    PrincipiosElectricos          92.0 Ordinario
  , RegistroKardex 54 "23161009" "Paola Aguilar Sanchez"    ProgramacionLogicaFuncional   98.0 Ordinario

  -- Alumno 10: 23161010 - Irregular (2 materias reprobadas, justo en el limite permitido)
  , RegistroKardex 55 "23161010" "Ricardo Soto Paredes"     CalculoVectorial              66.0 Ordinario
  , RegistroKardex 56 "23161010" "Ricardo Soto Paredes"     InvestigacionOperaciones      68.0 Ordinario
  , RegistroKardex 57 "23161010" "Ricardo Soto Paredes"     SistemasOperativosI           84.0 Ordinario
  , RegistroKardex 58 "23161010" "Ricardo Soto Paredes"     EstructuraDatos               87.0 Ordinario
  , RegistroKardex 59 "23161010" "Ricardo Soto Paredes"     FundamentosBaseDatos          89.0 Ordinario
  , RegistroKardex 60 "23161010" "Ricardo Soto Paredes"     Simulacion                    82.0 Ordinario
  ]

-- | Genera 170 estudiantes adicionales (consecutivos 1011 a 1180) de cohortes 21 a 25
-- asignando exactamente las materias acumuladas hasta su semestre correspondiente.
generarCohorteEstudiantes :: Int -> [RegistroKardex]
generarCohorteEstudiantes idInicial =
  let indices = [11 .. 180]
      bloques = map crearRegistrosAlumno indices
  in zipWith (\idReg r -> r { idRegistro = idReg }) [idInicial ..] (concat bloques)

crearRegistrosAlumno :: Int -> [RegistroKardex]
crearRegistrosAlumno idx =
  let (anioPrefijo, semMax) = cohortePorIndice idx
      matStr    = printf "%02d16%04d" anioPrefijo (1000 + idx)
      nomStr    = generarNombre idx
      materias  = filter (\d -> semestre d <= semMax) catalogoMaterias
  in zipWith (construirRegistro idx matStr nomStr) [1 ..] materias

-- | Asigna cohorte de ingreso (21 a 25) y semestre cursado segun el indice del alumno
cohortePorIndice :: Int -> (Int, Int)
cohortePorIndice idx =
  case idx `mod` 5 of
    1 -> (21, 8) -- Ingreso 2021 -> 8vo semestre (46 materias)
    2 -> (22, 7) -- Ingreso 2022 -> 7mo semestre (45 materias)
    3 -> (23, 6) -- Ingreso 2023 -> 6to semestre (38 materias)
    4 -> (24, 4) -- Ingreso 2024 -> 4to semestre (24 materias)
    _ -> (25, 2) -- Ingreso 2025 -> 2do semestre (12 materias)

-- | Construye una calificacion y oportunidad determinista y realista por alumno y materia
construirRegistro :: Int -> String -> String -> Int -> DetalleMateria -> RegistroKardex
construirRegistro idx matStr nomStr numMat det =
  let perfil = idx `mod` 7
      hash   = (idx * 17 + numMat * 31) `mod` 100
      (cal, op) = case perfil of
        0 -> -- Perfil Excelencia (90 a 99)
             (fromIntegral (90 + (hash `mod` 10)), Ordinario)
        1 -> -- Perfil Regular alto (80 a 94)
             (fromIntegral (80 + (hash `mod` 15)), Ordinario)
        2 -> -- Perfil Regular medio (72 a 86)
             (fromIntegral (72 + (hash `mod` 15)), Ordinario)
        3 -> -- Perfil Irregular (1 reprobada en la materia 2)
             if numMat == 2
               then (62.0, Ordinario)
               else (fromIntegral (75 + (hash `mod` 18)), Ordinario)
        4 -> -- Perfil Irregular con repeticion aprobada
             if numMat == 3
               then (84.0, Repeticion)
               else if numMat == 5
                 then (65.0, Ordinario)
                 else (fromIntegral (74 + (hash `mod` 16)), Ordinario)
        5 -> -- Perfil RiesgoEspecial (reprobada en Repeticion en materia 1)
             if numMat == 1
               then (58.0, Repeticion)
               else (fromIntegral (70 + (hash `mod` 18)), Ordinario)
        _ -> -- Perfil RiesgoEspecial (3 reprobadas en Ordinario: materias 1, 3 y 4)
             if numMat `elem` [1, 3, 4]
               then (fromIntegral (55 + (hash `mod` 12)), Ordinario)
               else (fromIntegral (73 + (hash `mod` 15)), Ordinario)
  in RegistroKardex 0 matStr nomStr (materia det) cal op

-- | Combinador determinista de nombres y apellidos para generar 180 identidades unicas
generarNombre :: Int -> String
generarNombre idx =
  let nombres =
        [ "Alejandro", "Beatriz", "Cesar", "Daniela", "Eduardo", "Fatima"
        , "Gabriel", "Helena", "Irving", "Jimena", "Kevin", "Laura"
        , "Mauricio", "Natalia", "Oscar", "Patricia", "Quintin", "Rebeca"
        , "Santiago", "Teresa", "Ulises", "Veronica", "Ximena", "Yair"
        ]
      apellidos1 =
        [ "Garcia", "Hernandez", "Martinez", "Lopez", "Gonzalez", "Perez"
        , "Rodriguez", "Sanchez", "Ramirez", "Cruz", "Flores", "Gomez"
        , "Morales", "Vazquez", "Reyes", "Jimenez", "Torres", "Diaz"
        ]
      apellidos2 =
        [ "Ruiz", "Mendoza", "Aguilar", "Ortiz", "Castillo", "Moreno"
        , "Romero", "Alvarez", "Chavez", "Ramos", "Herrera", "Medina"
        , "Vargas", "Castro", "Mendez", "Guzman", "Salazar", "Rojas"
        ]
      n  = nombres    !! (idx `mod` length nombres)
      a1 = apellidos1 !! ((idx * 3) `mod` length apellidos1)
      a2 = apellidos2 !! ((idx * 7) `mod` length apellidos2)
  in n ++ " " ++ a1 ++ " " ++ a2

-- | Filtra todos los registros academicos asociados a una matricula
buscarRegistrosPorMatricula :: String -> [RegistroKardex] -> [RegistroKardex]
buscarRegistrosPorMatricula mat = filter (\r -> matricula r == mat)

-- | Obtiene la lista unica de matriculas presentes en un historial
matriculasRegistradas :: [RegistroKardex] -> [String]
matriculasRegistradas = nub . map matricula