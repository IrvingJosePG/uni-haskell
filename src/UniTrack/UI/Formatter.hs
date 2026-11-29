module UniTrack.UI.Formatter
  ( lineaSeparadora
  , formatearCatalogo
  , formatearDetalleMateria
  , formatearKardexAlumno
  , formatearResumenesAlumnos
  , formatearEstadisticas
  ) where

import Text.Printf (printf)
import UniTrack.Data.PlanEstudios (buscarPorMateria)
import UniTrack.Domain.Types

lineaSeparadora :: String
lineaSeparadora = replicate 94 '='

lineaSimple :: String
lineaSimple = replicate 94 '-'

padRight :: Int -> String -> String
padRight n s
  | length s >= n = take n s
  | otherwise     = s ++ replicate (n - length s) ' '

padLeft :: Int -> String -> String
padLeft n s
  | length s >= n = take n s
  | otherwise     = replicate (n - length s) ' ' ++ s

formatearCatalogo :: [DetalleMateria] -> String
formatearCatalogo materias =
  unlines $
    [ lineaSeparadora
    , "   PLAN DE ESTUDIOS - INGENIERIA EN SISTEMAS COMPUTACIONALES (" ++ show (length materias) ++ " MATERIAS)"
    , lineaSeparadora
    , padRight 5 "#" ++ padRight 12 "Clave" ++ padRight 55 "Asignatura" ++ padRight 12 "Creditos" ++ "Semestre"
    , lineaSimple
    ] ++ zipWith fila [1 :: Int ..] materias ++ [lineaSeparadora]
  where
    fila idx d =
      padRight 5 (show idx)
      ++ padRight 12 (clave d)
      ++ padRight 55 (nombreOficial d)
      ++ padRight 12 (show (creditos d))
      ++ show (semestre d)

formatearDetalleMateria :: DetalleMateria -> String
formatearDetalleMateria d =
  unlines
    [ lineaSimple
    , "  Clave      : " ++ clave d
    , "  Asignatura : " ++ nombreOficial d ++ " (" ++ show (materia d) ++ ")"
    , "  Area       : " ++ show (area d)
    , "  Creditos   : " ++ show (creditos d) ++ " | Semestre: " ++ show (semestre d)
    , lineaSimple
    ]

formatearKardexAlumno :: ResumenAlumno -> [RegistroKardex] -> String
formatearKardexAlumno res regs =
  unlines $
    [ lineaSeparadora
    , "   KARDEX ACADEMICO: " ++ resNombre res ++ " (" ++ resMatricula res ++ ")"
    , lineaSeparadora
    , padRight 12 "Clave" ++ padRight 48 "Asignatura" ++ padRight 14 "Oportunidad" ++ padRight 10 "Promedio" ++ "Estado"
    , lineaSimple
    ] ++ map filaRegistro regs ++
    [ lineaSimple
    , printf "  Materias Cursadas: %d | Aprobadas: %d | Reprobadas: %d"
        (materiasCursadas res) (materiasAprobadas res) (materiasReprobadas res)
    , printf "  Creditos Acumulados : %d" (creditosAcumulados res)
    , printf "  Promedio Ponderado  : %.2f" (promedioPonderado res)
    , "  Dictamen Academico  : " ++ show (estatus res)
    , lineaSeparadora
    ]
  where
    filaRegistro r =
      let (clv, nom) = case buscarPorMateria (cursada r) of
                         Just d  -> (clave d, nombreOficial d)
                         Nothing -> ("---", show (cursada r))
          estadoStr  = if calificacion r >= 70.0 then "APROBADA" else "REPROBADA"
      in padRight 12 clv
         ++ padRight 48 nom
         ++ padRight 14 (show (oportunidad r))
         ++ padRight 10 (printf "%.1f" (calificacion r))
         ++ estadoStr

formatearResumenesAlumnos :: String -> [ResumenAlumno] -> String
formatearResumenesAlumnos titulo resumenes =
  unlines $
    [ lineaSeparadora
    , "   " ++ titulo ++ " (" ++ show (length resumenes) ++ " registros)"
    , lineaSeparadora
    , padRight 12 "Matricula" ++ padRight 30 "Estudiante" ++ padRight 12 "Aprobadas" ++ padRight 13 "Reprobadas" ++ padRight 11 "Promedio" ++ "Estatus"
    , lineaSimple
    ] ++ map filaResumen resumenes ++ [lineaSeparadora]
  where
    filaResumen r =
      padRight 12 (resMatricula r)
      ++ padRight 30 (resNombre r)
      ++ padRight 12 (show (materiasAprobadas r))
      ++ padRight 13 (show (materiasReprobadas r))
      ++ padRight 11 (printf "%.2f" (promedioPonderado r))
      ++ show (estatus r)

formatearEstadisticas :: EstadisticasSemestre -> String
formatearEstadisticas est =
  unlines $
    [ lineaSeparadora
    , "   REPORTE ESTADISTICO DEL SEMESTRE - UNITRACK"
    , lineaSeparadora
    , printf "  Total de registros evaluados : %d" (totalRegistros est)
    , printf "  Total de estudiantes         : %d" (totalEstudiantes est)
    , printf "  Indice global de aprobacion  : %.2f%%" (indiceAprobacion est)
    , printf "  Promedio general ponderado   : %.2f" (promedioGeneral est)
    , printf "  Alumnos en Excelencia        : %d" (alumnosExcelencia est)
    , printf "  Alumnos en Riesgo / Irregular: %d" (alumnosEnRiesgo est)
    , lineaSimple
    , "  TOP 5 MATERIAS CON MAYOR INDICE DE REPROBACION:"
    ] ++ map filaTop (topMateriasDificiles est) ++
    [ lineaSimple
    , "  PROMEDIO POR AREA DE CONOCIMIENTO:"
    ] ++ map filaArea (promedioPorArea est) ++ [lineaSeparadora]
  where
    filaTop (mat, cant) =
      "   - " ++ padRight 36 (show mat) ++ "Reprobados: " ++ padLeft 3 (show cant)
    filaArea (ar, prom) =
      "   - " ++ padRight 36 (show ar) ++ printf "Promedio: %.2f" prom