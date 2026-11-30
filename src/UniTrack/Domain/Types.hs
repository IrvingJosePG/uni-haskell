module UniTrack.Domain.Types
  ( Materia(..)
  , AreaConocimiento(..)
  , Oportunidad(..)
  , EstatusAcademico(..)
  , DetalleMateria(..)
  , RegistroKardex(..)
  , ResumenAlumno(..)
  , EstadisticasSemestre(..)
  ) where

-- | Catalogo completo de 41 asignaturas de la reticula ISIC-2010-224 (TecNM)
data Materia
  = CalculoDiferencial
  | CalculoIntegral
  | AlgebraLineal
  | CalculoVectorial
  | EcuacionesDiferenciales
  | FundamentosInvestigacion
  | TallerEtica
  | DesarrolloSustentable
  | TallerInvestigacionI
  | TallerInvestigacionII
  | AdministracionBaseDatos
  | AdministracionRedes
  | ContabilidadFinanciera
  | EstructuraDatos
  | FundamentosBaseDatos
  | FundamentosTelecomunicaciones
  | MatematicasDiscretas
  | ProbabilidadEstadistica
  | ProgramacionWeb
  | Quimica
  | SistemasOperativosI
  | FundamentosProgramacion
  | ProgramacionOrientadaObjetos
  | ArquitecturaComputadoras
  | ConmutacionEnrutamientoRedes
  | CulturaEmpresarial
  | FisicaGeneral
  | FundamentosIngenieriaSoftware
  | GestionProyectosSoftware
  | Graficacion
  | IngenieriaSoftware
  | InteligenciaArtificial
  | InvestigacionOperaciones
  | LenguajesInterfaz
  | LenguajesAutomatasI
  | LenguajesAutomatasII
  | MetodosNumericos
  | PrincipiosElectricos
  | ProgramacionLogicaFuncional
  | RedesComputadoras
  | Simulacion
  | SistemasProgramables
  | TallerAdministracion
  | TallerBaseDatos
  | TallerSistemasOperativos
  | TopicosAvanzadosProgramacion
  deriving (Show, Eq, Ord, Enum, Bounded)

-- | Areas de especialidad del plan de estudios
data AreaConocimiento
  = CienciasBasicas
  | AreaIngenieriaSoftware
  | InfraestructuraRedes
  | GestionInvestigacion
  | SistemasInteligentes
  deriving (Show, Eq, Ord)

-- | Tipo de oportunidad en la que se curso la asignatura
data Oportunidad
  = Ordinario
  | Repeticion
  | Especial
  deriving (Show, Eq, Ord)

-- | Dictamen academico derivado del historial del estudiante
data EstatusAcademico
  = Excelencia
  | Regular
  | Irregular
  | RiesgoEspecial
  | BajaEspecial
  deriving (Show, Eq, Ord)

-- | Informacion completa de una asignatura dentro del plan de estudios
data DetalleMateria = DetalleMateria
  { materia       :: Materia
  , clave         :: String
  , nombreOficial :: String
  , area          :: AreaConocimiento
  , creditos      :: Int
  , semestre      :: Int
  } deriving (Show, Eq)

-- | Registro individual de una materia cursada por un estudiante
data RegistroKardex = RegistroKardex
  { idRegistro   :: Int
  , matricula    :: String
  , nombreAlumno :: String
  , cursada      :: Materia
  , calificacion :: Double
  , oportunidad  :: Oportunidad
  } deriving (Show, Eq)

-- | Resultado consolidado de evaluar el kardex de un estudiante
data ResumenAlumno = ResumenAlumno
  { resMatricula         :: String
  , resNombre            :: String
  , materiasCursadas     :: Int
  , materiasAprobadas    :: Int
  , materiasReprobadas   :: Int
  , creditosAcumulados   :: Int
  , promedioPonderado    :: Double
  , estatus              :: EstatusAcademico
  } deriving (Show, Eq)

-- | Indicadores estadisticos globales del semestre
data EstadisticasSemestre = EstadisticasSemestre
  { totalRegistros       :: Int
  , totalEstudiantes     :: Int
  , indiceAprobacion     :: Double
  , promedioGeneral      :: Double
  , alumnosExcelencia    :: Int
  , alumnosEnRiesgo      :: Int
  , alumnosBajaEspecial  :: Int
  , topMateriasDificiles :: [(Materia, Int)]
  , promedioPorArea      :: [(AreaConocimiento, Double)]
  } deriving (Show, Eq)