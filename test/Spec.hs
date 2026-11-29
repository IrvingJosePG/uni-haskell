module Main (main) where

import Data.List (nub)
import Data.Maybe (isJust, isNothing)
import TestFramework
import UniTrack.Data.KardexEstudiantes
import UniTrack.Data.PlanEstudios
import UniTrack.Domain.Types
import UniTrack.Service.Estadisticas
import UniTrack.Service.Evaluacion

main :: IO ()
main = runSuites
  [ suiteCatalogo
  , suiteHistorial
  , suiteBusquedas
  , suitePromedios
  , suiteEstatusFrontera
  , suiteFiltradoRiesgo
  , suiteEstadisticas
  , suiteConsistencia
  ]

suiteCatalogo :: TestSuite
suiteCatalogo = TestSuite "1. Integridad del Plan de Estudios (46 materias)"
  [ TestCase "El catalogo contiene exactamente 46 asignaturas oficiales" $
      assertEqual "Cantidad materias" 46 (length catalogoMaterias)
  , TestCase "Todos los constructores de Materia estan cubiertos" $
      assertEqual "Constructores" [minBound .. maxBound :: Materia] (map materia catalogoMaterias)
  , TestCase "Las claves oficiales son unicas" $
      assertEqual "Claves unicas" 46 (length (nub (map clave catalogoMaterias)))
  , TestCase "Todos los creditos son estrictamente positivos" $
      assertBool "Creditos > 0" (all (\d -> creditos d > 0) catalogoMaterias)
  ]

suiteHistorial :: TestSuite
suiteHistorial = TestSuite "2. Integridad del Historial Academico (180 estudiantes)"
  [ TestCase "Existen exactamente 180 estudiantes unicos registrados" $
      assertEqual "Total alumnos" 180 (length (matriculasRegistradas historialKardex))
  , TestCase "Todas las calificaciones estan en rango [0, 100]" $
      assertBool "Rango calificaciones" (all (\r -> calificacion r >= 0 && calificacion r <= 100) historialKardex)
  , TestCase "Alumno cohorte 21 (21161011) tiene las 46 materias hasta 8vo semestre" $
      assertEqual "Materias 8vo" 46 (length (buscarRegistrosPorMatricula "21161011" historialKardex))
  , TestCase "Alumno cohorte 23 (23161073) tiene las 38 materias hasta 6to semestre" $
      assertEqual "Materias 6to" 38 (length (buscarRegistrosPorMatricula "23161073" historialKardex))
  , TestCase "Alumno cohorte 25 (25161180) tiene las 12 materias hasta 2do semestre" $
      assertEqual "Materias 2do" 12 (length (buscarRegistrosPorMatricula "25161180" historialKardex))
  ]

suiteBusquedas :: TestSuite
suiteBusquedas = TestSuite "3. Busqueda Segura de Materias y Creditos (Maybe)"
  [ TestCase "Busqueda por clave oficial en minusculas" $
      assertBool "scc-1019 existe" (isJust (buscarPorClave "scc-1019"))
  , TestCase "Busqueda flexible por indice 1" $
      assertEqual "Indice 1" (Just CalculoDiferencial) (fmap materia (buscarMateriaFlexible "1"))
  , TestCase "Busqueda flexible por nombre sin acentos" $
      assertEqual "Calculo integral" (Just CalculoIntegral) (fmap materia (buscarMateriaFlexible "calculo integral"))
  , TestCase "Busqueda de clave inexistente devuelve Nothing" $
      assertBool "Clave falsa" (isNothing (buscarPorClave "XXX-9999"))
  ]

suitePromedios :: TestSuite
suitePromedios = TestSuite "4. Calculo de Creditos y Promedio Ponderado"
  [ TestCase "Lista vacia devuelve 0.0 sin error de division por cero" $
      assertEqual "Promedio vacio" 0.0 (calcularPromedioPonderado [])
  , TestCase "Promedio ponderado de Sofia (23161001) es 95.28" $
      assertApproxEqual "Promedio Sofia" 0.01 95.28
        (calcularPromedioPonderado (buscarRegistrosPorMatricula "23161001" historialKardex))
  , TestCase "Promedio ponderado solo considera materias aprobadas (>= 70)" $
      let regs = [ RegistroKardex 1 "99160001" "Test" CalculoDiferencial      100.0 Ordinario
                 , RegistroKardex 2 "99160001" "Test" FundamentosProgramacion  50.0 Ordinario
                 ]
      in assertEqual "Ignora reprobada" 100.0 (calcularPromedioPonderado regs)
  , TestCase "Creditos acumulados ignoran materias con 69.5" $
      assertEqual "Creditos Fernanda" 23
        (sumarCreditosAprobados (buscarRegistrosPorMatricula "23161007" historialKardex))
  ]

suiteEstatusFrontera :: TestSuite
suiteEstatusFrontera = TestSuite "5. Clasificacion de Estatus y Casos Frontera"
  [ TestCase "Frontera Excelencia exacta: promedio 90.00 cerrado y >= 20 creditos" $
      assertEqual "Estatus Mariana" Excelencia
        (determinarEstatus (buscarRegistrosPorMatricula "23161005" historialKardex))
  , TestCase "Promedio >= 90 pero con materia en Repeticion resulta Regular (no Excelencia)" $
      assertEqual "Estatus Andres" Regular
        (determinarEstatus (buscarRegistrosPorMatricula "23161006" historialKardex))
  , TestCase "Frontera aprobacion: 70.0 aprueba y 69.5 reprueba -> Irregular" $
      assertEqual "Estatus Fernanda" Irregular
        (determinarEstatus (buscarRegistrosPorMatricula "23161007" historialKardex))
  , TestCase "Limite permitido: 2 reprobadas en Ordinario -> Irregular" $
      assertEqual "Estatus Ricardo" Irregular
        (determinarEstatus (buscarRegistrosPorMatricula "23161010" historialKardex))
  , TestCase "3 reprobadas en Ordinario detona RiesgoEspecial" $
      assertEqual "Estatus Jorge" RiesgoEspecial
        (determinarEstatus (buscarRegistrosPorMatricula "23161008" historialKardex))
  , TestCase "1 reprobada en Repeticion detona RiesgoEspecial" $
      assertEqual "Estatus Diego" RiesgoEspecial
        (determinarEstatus (buscarRegistrosPorMatricula "23161004" historialKardex))
  ]

suiteFiltradoRiesgo :: TestSuite
suiteFiltradoRiesgo = TestSuite "6. Filtrado de Alumnos en Riesgo Academico"
  [ TestCase "Todos los filtrados tienen estatus Irregular o RiesgoEspecial" $
      let riesgos = filtrarEnRiesgo (evaluarTodosEstudiantes historialKardex)
      in assertBool "Solo riesgo" (all (\r -> estatus r == Irregular || estatus r == RiesgoEspecial) riesgos)
  ]

suiteEstadisticas :: TestSuite
suiteEstadisticas = TestSuite "7. Estadisticas Globales y Rankings"
  [ TestCase "Historial vacio devuelve estadisticas en cero" $
      assertEqual "Estadisticas vacias" 0 (totalRegistros (generarEstadisticas []))
  , TestCase "Total de estudiantes en estadisticas es 180" $
      assertEqual "Total 180" 180 (totalEstudiantes (generarEstadisticas historialKardex))
  , TestCase "Top materias dificiles devuelve exactamente 5 elementos" $
      assertEqual "Top 5" 5 (length (topMateriasDificiles (generarEstadisticas historialKardex)))
  ]

suiteConsistencia :: TestSuite
suiteConsistencia = TestSuite "8. Consistencia General del Sistema"
  [ TestCase "Aprobadas + Reprobadas igual al total de registros" $
      let aprob = contarAprobadas historialKardex
          repro = contarReprobadas historialKardex
      in assertEqual "Suma registros" (length historialKardex) (aprob + repro)
  , TestCase "Se calculan promedios para las 5 areas de conocimiento" $
      assertEqual "Cantidad areas" 5 (length (promedioPorArea (generarEstadisticas historialKardex)))
  ]