module UniTrack.Service.Evaluacion
  ( obtenerCreditosMateria
  , estaAprobada
  , contarAprobadas
  , contarReprobadas
  , sumarCreditosAprobados
  , calcularPromedioPonderado
  , determinarEstatus
  , evaluarEstudiante
  , evaluarTodosEstudiantes
  , filtrarEnRiesgo
  , tieneMateriaEnEspecial
  , filtrarEnEspecial
  , tieneEspecialReprobada
  , perteneceAlInstituto
  , filtrarActivos
  , filtrarBajaEspecial
  ) where

import UniTrack.Config.ReglasAcademicas
import UniTrack.Data.KardexEstudiantes (buscarRegistrosPorMatricula, matriculasRegistradas)
import UniTrack.Data.PlanEstudios (buscarPorMateria)
import UniTrack.Domain.Types

-- | Consulta segura de creditos de una materia utilizando Maybe
obtenerCreditosMateria :: Materia -> Maybe Int
obtenerCreditosMateria mat = fmap creditos (buscarPorMateria mat)

-- | Obtiene los creditos de una materia con valor por defecto 0 si no existe
creditosSeguro :: Materia -> Int
creditosSeguro mat = maybe 0 id (obtenerCreditosMateria mat)

-- | Predicado puro que determina si un registro alcanzo la calificacion minima
estaAprobada :: RegistroKardex -> Bool
estaAprobada reg = calificacion reg >= calificacionMinimaAprobatoria

-- | Cuenta recursivamente cuantas materias aprobadas tiene una lista de registros
contarAprobadas :: [RegistroKardex] -> Int
contarAprobadas [] = 0
contarAprobadas (r:rs)
  | estaAprobada r = 1 + contarAprobadas rs
  | otherwise      = contarAprobadas rs

-- | Cuenta recursivamente cuantas materias reprobadas tiene una lista de registros
contarReprobadas :: [RegistroKardex] -> Int
contarReprobadas [] = 0
contarReprobadas (r:rs)
  | not (estaAprobada r) = 1 + contarReprobadas rs
  | otherwise            = contarReprobadas rs

-- | Suma recursivamente los creditos obtenidos unicamente en materias aprobadas
sumarCreditosAprobados :: [RegistroKardex] -> Int
sumarCreditosAprobados [] = 0
sumarCreditosAprobados (r:rs)
  | estaAprobada r = creditosSeguro (cursada r) + sumarCreditosAprobados rs
  | otherwise      = sumarCreditosAprobados rs

-- | Calcula el promedio ponderado por creditos de las materias aprobadas
calcularPromedioPonderado :: [RegistroKardex] -> Double
calcularPromedioPonderado [] = 0.0
calcularPromedioPonderado regs =
  let aprobadas     = filter estaAprobada regs
      puntosTotales = sum [calificacion r * fromIntegral (creditosSeguro (cursada r)) | r <- aprobadas]
      totalCreditos = fromIntegral (sumarCreditosAprobados aprobadas)
  in if totalCreditos == 0
       then 0.0
       else redondearCalificacion (puntosTotales / totalCreditos)

-- | Dictamina el estatus academico mediante guardas evaluadas de forma descendente
determinarEstatus :: [RegistroKardex] -> EstatusAcademico
determinarEstatus regs
  | reproboEspecial                                      = BajaEspecial
  | tieneEspecial || reprobadas > maxReprobadasIrregular = RiesgoEspecial
  | reprobadas > 0                                       = Irregular
  | promedio >= promedioMinimoExcelencia
      && todoEnOrdinario
      && credAprobados >= creditosMinimosExcelencia      = Excelencia
  | otherwise                                            = Regular
  where
    reprobadas      = contarReprobadas regs
    promedio        = calcularPromedioPonderado regs
    credAprobados   = sumarCreditosAprobados regs
    todoEnOrdinario = all (\r -> oportunidad r == Ordinario) regs
    reproboEspecial = tieneEspecialReprobada regs
    tieneEspecial   = any (\r -> oportunidad r == Especial
                              || (oportunidad r == Repeticion && not (estaAprobada r))) regs

-- | Construye el resumen academico consolidado de un estudiante a partir de sus registros
evaluarEstudiante :: [RegistroKardex] -> Maybe ResumenAlumno
evaluarEstudiante [] = Nothing
evaluarEstudiante regs@(primero:_) =
  Just ResumenAlumno
    { resMatricula       = matricula primero
    , resNombre          = nombreAlumno primero
    , materiasCursadas   = length regs
    , materiasAprobadas  = contarAprobadas regs
    , materiasReprobadas = contarReprobadas regs
    , creditosAcumulados = sumarCreditosAprobados regs
    , promedioPonderado  = calcularPromedioPonderado regs
    , estatus            = determinarEstatus regs
    }

-- | Evalua a todos los estudiantes unicos presentes en un historial
evaluarTodosEstudiantes :: [RegistroKardex] -> [ResumenAlumno]
evaluarTodosEstudiantes regs =
  [ resumen
  | mat <- matriculasRegistradas regs
  , Just resumen <- [evaluarEstudiante (buscarRegistrosPorMatricula mat regs)]
  ]

-- | Filtra estudiantes en situacion Irregular o RiesgoEspecial que requieren tutoria
filtrarEnRiesgo :: [ResumenAlumno] -> [ResumenAlumno]
filtrarEnRiesgo = filter (\r -> estatus r == RiesgoEspecial || estatus r == Irregular)

-- | Indica si un historial individual incluye al menos una materia en oportunidad Especial
tieneMateriaEnEspecial :: [RegistroKardex] -> Bool
tieneMateriaEnEspecial = any (\r -> oportunidad r == Especial)

-- | Filtra estudiantes que registran al menos una asignatura en oportunidad Especial
filtrarEnEspecial :: [RegistroKardex] -> [ResumenAlumno]
filtrarEnEspecial regs =
  [ resumen
  | mat <- matriculasRegistradas regs
  , let regsAlumno = buscarRegistrosPorMatricula mat regs
  , tieneMateriaEnEspecial regsAlumno
  , Just resumen <- [evaluarEstudiante regsAlumno]
  ]

-- | Indica si un historial individual tiene al menos una materia reprobada en Especial
tieneEspecialReprobada :: [RegistroKardex] -> Bool
tieneEspecialReprobada = any (\r -> oportunidad r == Especial && not (estaAprobada r))

-- | Indica si el estudiante continua perteneciendo al instituto (no causo baja definitiva)
perteneceAlInstituto :: ResumenAlumno -> Bool
perteneceAlInstituto r = estatus r /= BajaEspecial

-- | Filtra unicamente a los estudiantes activos que pertenecen al instituto
filtrarActivos :: [ResumenAlumno] -> [ResumenAlumno]
filtrarActivos = filter perteneceAlInstituto

-- | Filtra estudiantes dados de baja definitiva por reprobar una asignatura en Especial
filtrarBajaEspecial :: [ResumenAlumno] -> [ResumenAlumno]
filtrarBajaEspecial = filter (\r -> estatus r == BajaEspecial)