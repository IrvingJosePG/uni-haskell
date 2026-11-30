module UniTrack.UI.Formatter
  ( lineaSeparadora
  , formatearCatalogo
  , formatearDetalleMateria
  , formatearKardexAlumno
  , formatearResumenesAlumnos
  , formatearAlumnosEnEspecial
  , formatearBajasPorEspecial
  , formatearEstadisticas
  ) where

import Text.Printf (printf)
import UniTrack.Config.ReglasAcademicas (calificacionMinimaAprobatoria)
import UniTrack.Data.KardexEstudiantes (buscarRegistrosPorMatricula)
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

claveYNombreMateria :: Materia -> (String, String)
claveYNombreMateria mat =
  case buscarPorMateria mat of
    Just d  -> (clave d, nombreOficial d)
    Nothing -> ("---", show mat)

etiquetaEstado :: Double -> String
etiquetaEstado cal =
  if cal >= calificacionMinimaAprobatoria then "APROBADA" else "REPROBADA"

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
    , "  Dictamen Academico  : " ++ dictamenStr
    , lineaSeparadora
    ]
  where
    dictamenStr = case estatus res of
                    BajaEspecial -> "BajaEspecial (Ya no pertenece al instituto)"
                    otro         -> show otro
    filaRegistro r =
      let (clv, nom) = claveYNombreMateria (cursada r)
          estadoStr  = etiquetaEstado (calificacion r)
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

-- | Helper compartido para tablas de alumnos con asignaturas en Especial
formatearTablaEspecial
  :: String
  -> (RegistroKardex -> Bool)
  -> String
  -> ((ResumenAlumno, RegistroKardex) -> String)
  -> (Int -> [(ResumenAlumno, RegistroKardex)] -> String)
  -> [ResumenAlumno]
  -> [RegistroKardex]
  -> String
formatearTablaEspecial titulo predicadoReg colFinal etiquetaFinal pie resumenes regs =
  unlines $
    [ lineaSeparadora
    , "   " ++ titulo ++ " (" ++ show (length resumenes) ++ " alumnos)"
    , lineaSeparadora
    , padRight 10 "Matricula" ++ padRight 26 "Estudiante" ++ padRight 10 "Clave" ++ padRight 28 "Asignatura" ++ padRight 7 "Calif." ++ colFinal
    , lineaSimple
    ] ++ map fila registros ++
    [ lineaSimple
    , pie (length resumenes) registros
    , lineaSeparadora
    ]
  where
    registros =
      [ (res, r)
      | res <- resumenes
      , r <- buscarRegistrosPorMatricula (resMatricula res) regs
      , predicadoReg r
      ]
    fila par@(res, r) =
      let (clv, nom) = claveYNombreMateria (cursada r)
      in padRight 10 (resMatricula res)
         ++ padRight 26 (take 25 (resNombre res))
         ++ padRight 10 clv
         ++ padRight 28 (take 27 nom)
         ++ padRight 7 (printf "%.1f" (calificacion r))
         ++ etiquetaFinal par

-- | Formatea los estudiantes y sus asignaturas cursadas en oportunidad Especial
formatearAlumnosEnEspecial :: [ResumenAlumno] -> [RegistroKardex] -> String
formatearAlumnosEnEspecial =
  formatearTablaEspecial
    "ALUMNOS CON MATERIAS EN OPORTUNIDAD ESPECIAL"
    (\r -> oportunidad r == Especial)
    "Resultado"
    (\(_, r) -> etiquetaEstado (calificacion r))
    (\cantAlumnos registros ->
      let totalEsp = length registros
          aprobEsp = length (filter (\(_, r) -> calificacion r >= calificacionMinimaAprobatoria) registros)
          reproEsp = totalEsp - aprobEsp
      in printf "  Total alumnos en Especial: %d | Materias en Especial: %d (Aprobadas: %d, Reprobadas: %d)"
           cantAlumnos totalEsp aprobEsp reproEsp)

-- | Formatea estudiantes dados de baja definitiva por reprobar una materia en Especial
formatearBajasPorEspecial :: [ResumenAlumno] -> [RegistroKardex] -> String
formatearBajasPorEspecial =
  formatearTablaEspecial
    "ESTUDIANTES DE BAJA POR ESPECIAL (YA NO PERTENECEN AL INSTITUTO)"
    (\r -> oportunidad r == Especial && calificacion r < calificacionMinimaAprobatoria)
    "Dictamen"
    (\(res, _) -> show (estatus res))
    (\cantAlumnos registros ->
      printf "  Total bajas definitivas por Especial: %d | Materias reprobadas en Especial: %d"
        cantAlumnos (length registros))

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
    , printf "  Alumnos en Baja por Especial : %d" (alumnosBajaEspecial est)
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