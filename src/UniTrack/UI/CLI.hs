module UniTrack.UI.CLI
  ( iniciarCLI
  ) where

import Data.List (isPrefixOf)
import System.IO (hFlush, stdout)
import Text.Read (readMaybe)
import UniTrack.Data.KardexEstudiantes
import UniTrack.Data.PlanEstudios
import UniTrack.Domain.Types
import UniTrack.Service.Estadisticas
import UniTrack.Service.Evaluacion
import UniTrack.UI.Formatter

iniciarCLI :: IO ()
iniciarCLI = bucleMenu

bucleMenu :: IO ()
bucleMenu = do
  putStrLn ""
  putStrLn lineaSeparadora
  putStrLn "          UNITRACK - SISTEMA DE GESTION ACADEMICA Y KARDEX"
  putStrLn lineaSeparadora
  putStrLn "  1. Ver Plan de Estudios (46 asignaturas oficiales TecNM)"
  putStrLn "  2. Ver resumen general de estudiantes (180 alumnos)"
  putStrLn "  3. Buscar asignatura y creditos (buscarMateriaFlexible)"
  putStrLn "  4. Consultar Kardex y promedio ponderado de un alumno"
  putStrLn "  5. Filtrar alumnos en riesgo academico (filtrarEnRiesgo)"
  putStrLn "  6. Ver reporte completo de estadisticas del semestre"
  putStrLn "  0. Salir"
  putStrLn lineaSeparadora
  putStr "Seleccione una opcion (0-6): "
  hFlush stdout
  opcion <- getLine
  case opcion of
    "1" -> putStrLn (formatearCatalogo catalogoMaterias) >> bucleMenu
    "2" -> opcionResumenEstudiantes >> bucleMenu
    "3" -> opcionBuscarMateria >> bucleMenu
    "4" -> opcionConsultarKardex >> bucleMenu
    "5" -> opcionRiesgoAcademico >> bucleMenu
    "6" -> putStrLn (formatearEstadisticas (generarEstadisticas historialKardex)) >> bucleMenu
    "0" -> putStrLn "Saliendo de UniTrack. Hasta luego."
    _   -> putStrLn "Opcion no valida. Intente nuevamente." >> bucleMenu

opcionResumenEstudiantes :: IO ()
opcionResumenEstudiantes = do
  let todos = evaluarTodosEstudiantes historialKardex
  putStrLn "\n  MODO DE VISUALIZACION (180 ESTUDIANTES):"
  putStrLn "  1. Ver lista completa (180 estudiantes)"
  putStrLn "  2. Ver paginado (25 estudiantes por pagina)"
  putStrLn "  3. Filtrar por año de ingreso (2021, 2022, 2023, 2024 o 2025)"
  putStr "  Elija modo (1-3): "
  hFlush stdout
  modo <- getLine
  case modo of
    "1" -> putStrLn (formatearResumenesAlumnos "RESUMEN GENERAL DE ESTUDIANTES" todos)
    "2" -> navegarPaginas 1 25 todos
    "3" -> do
      putStr "  Ingrese año de ingreso (ej. 2023 o 23): "
      hFlush stdout
      entradaAnio <- getLine
      let prefijo = case entradaAnio of
                      ('2':'0':resto) -> resto
                      otro            -> otro
          anioCompleto = if length prefijo == 2 then "20" ++ prefijo else entradaAnio
          filtrados = filter (\r -> prefijo `isPrefixOf` resMatricula r) todos
      if null filtrados
        then putStrLn "  No se encontraron estudiantes para el año de ingreso indicado."
        else putStrLn (formatearResumenesAlumnos ("ESTUDIANTES INGRESO " ++ anioCompleto) filtrados)
    _   -> putStrLn "  Modo no valido. Regresando al menu principal."

navegarPaginas :: Int -> Int -> [ResumenAlumno] -> IO ()
navegarPaginas pag tam lista = do
  let totalPags = (length lista + tam - 1) `div` tam
      inicio    = (pag - 1) * tam
      sublista  = take tam (drop inicio lista)
      titulo    = "ESTUDIANTES - PAGINA " ++ show pag ++ " DE " ++ show totalPags
  putStrLn (formatearResumenesAlumnos titulo sublista)
  putStr $ "  Pagina (1-" ++ show totalPags ++ ", o Enter para volver): "
  hFlush stdout
  inp <- getLine
  case readMaybe inp :: Maybe Int of
    Just p | p >= 1 && p <= totalPags -> navegarPaginas p tam lista
    _ -> return ()

opcionBuscarMateria :: IO ()
opcionBuscarMateria = do
  putStr "Ingrese numero (1-46), clave (ej. SCC-1019) o nombre de materia: "
  hFlush stdout
  entrada <- getLine
  case buscarMateriaFlexible entrada of
    Just det -> putStrLn (formatearDetalleMateria det)
    Nothing  -> putStrLn "No se encontro ninguna asignatura con ese criterio."

opcionConsultarKardex :: IO ()
opcionConsultarKardex = do
  putStrLn "Ejemplos de matricula: 23161001..23161010, 21161011 (8vo sem), 23161073 (6to sem), 25161180 (2do sem)"
  putStr "Ingrese la matricula del estudiante: "
  hFlush stdout
  mat <- getLine
  let regs = buscarRegistrosPorMatricula mat historialKardex
  case evaluarEstudiante regs of
    Just res -> putStrLn (formatearKardexAlumno res regs)
    Nothing  -> putStrLn "No existen registros para la matricula ingresada."

opcionRiesgoAcademico :: IO ()
opcionRiesgoAcademico = do
  let enRiesgo = filtrarEnRiesgo (evaluarTodosEstudiantes historialKardex)
  putStrLn "\n  1. Ver todos los alumnos en Irregular / RiesgoEspecial"
  putStrLn "  2. Ver unicamente dictamen RiesgoEspecial (requieren atencion inmediata)"
  putStr "  Elija filtro (1-2): "
  hFlush stdout
  op <- getLine
  case op of
    "2" -> putStrLn (formatearResumenesAlumnos "ALUMNOS EN DICTAMEN RIESGO ESPECIAL" (filter (\r -> estatus r == RiesgoEspecial) enRiesgo))
    _   -> putStrLn (formatearResumenesAlumnos "ALUMNOS EN SITUACION IRREGULAR O RIESGO ESPECIAL" enRiesgo)