module UniTrack.Config.ReglasAcademicas
  ( calificacionMinimaAprobatoria
  , promedioMinimoExcelencia
  , creditosMinimosExcelencia
  , maxReprobadasIrregular
  , redondearCalificacion
  ) where

-- | Calificacion minima para acreditar una asignatura (escala 0-100)
calificacionMinimaAprobatoria :: Double
calificacionMinimaAprobatoria = 70.0

-- | Promedio ponderado minimo para dictaminar estatus de Excelencia
promedioMinimoExcelencia :: Double
promedioMinimoExcelencia = 90.0

-- | Creditos aprobados minimos requeridos para aspirar a Excelencia
creditosMinimosExcelencia :: Int
creditosMinimosExcelencia = 20

-- | Limite de materias reprobadas antes de pasar a Riesgo Especial
maxReprobadasIrregular :: Int
maxReprobadasIrregular = 2

-- | Redondea valores numericos a dos posiciones decimales
redondearCalificacion :: Double -> Double
redondearCalificacion x = fromIntegral (round (x * 100) :: Int) / 100.0