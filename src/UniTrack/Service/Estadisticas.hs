module UniTrack.Service.Estadisticas
  ( generarEstadisticas
  , calcularTopReprobadas
  , calcularPromedioPorArea
  ) where

import Data.List (sort, sortBy)
import qualified Data.List.NonEmpty as NE
import Data.Ord (Down(..), comparing)
import UniTrack.Config.ReglasAcademicas (redondearCalificacion)
import UniTrack.Data.PlanEstudios (buscarPorMateria)
import UniTrack.Domain.Types
import UniTrack.Service.Evaluacion

-- | Genera el reporte estadistico completo a partir de una lista de registros
generarEstadisticas :: [RegistroKardex] -> EstadisticasSemestre
generarEstadisticas [] =
  EstadisticasSemestre
    { totalRegistros       = 0
    , totalEstudiantes     = 0
    , indiceAprobacion     = 0.0
    , promedioGeneral      = 0.0
    , alumnosExcelencia    = 0
    , alumnosEnRiesgo      = 0
    , alumnosBajaEspecial  = 0
    , topMateriasDificiles = []
    , promedioPorArea      = []
    }
generarEstadisticas regs =
  let resumenes   = evaluarTodosEstudiantes regs
      totReg      = length regs
      totAprob    = contarAprobadas regs
      indAprob    = redondearCalificacion ((fromIntegral totAprob / fromIntegral totReg) * 100.0)
      promGen     = redondearCalificacion (sum (map promedioPonderado resumenes) / fromIntegral (length resumenes))
      cantExcel   = length (filter (\r -> estatus r == Excelencia) resumenes)
      cantRiesgo  = length (filtrarEnRiesgo resumenes)
      cantBaja    = length (filtrarBajaEspecial resumenes)
  in EstadisticasSemestre
       { totalRegistros       = totReg
       , totalEstudiantes     = length resumenes
       , indiceAprobacion     = indAprob
       , promedioGeneral      = promGen
       , alumnosExcelencia    = cantExcel
       , alumnosEnRiesgo      = cantRiesgo
       , alumnosBajaEspecial  = cantBaja
       , topMateriasDificiles = take 5 (calcularTopReprobadas regs)
       , promedioPorArea      = calcularPromedioPorArea regs
       }

-- | Agrupa y ordena de mayor a menor las materias con mas incidencias de reprobacion
calcularTopReprobadas :: [RegistroKardex] -> [(Materia, Int)]
calcularTopReprobadas regs =
  let reprobadas = map cursada (filter (not . estaAprobada) regs)
      agrupadas  = map (\g -> (NE.head g, NE.length g)) (NE.group (sort reprobadas))
  in sortBy (comparing (Down . snd)) agrupadas

-- | Calcula el promedio de calificaciones obtenido en cada area de conocimiento
calcularPromedioPorArea :: [RegistroKardex] -> [(AreaConocimiento, Double)]
calcularPromedioPorArea regs =
  let areas =
        [ CienciasBasicas
        , AreaIngenieriaSoftware
        , InfraestructuraRedes
        , GestionInvestigacion
        , SistemasInteligentes
        ]
  in [ (ar, promedioArea ar) | ar <- areas ]
  where
    perteneceArea ar r =
      case buscarPorMateria (cursada r) of
        Just det -> area det == ar
        Nothing  -> False
    promedioArea ar =
      let filtrados = filter (perteneceArea ar) regs
      in if null filtrados
           then 0.0
           else redondearCalificacion (sum (map calificacion filtrados) / fromIntegral (length filtrados))