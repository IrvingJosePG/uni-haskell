module UniTrack.Data.PlanEstudios
  ( catalogoMaterias
  , buscarPorMateria
  , buscarPorClave
  , buscarMateriaFlexible
  ) where

import Data.Char (toLower, isSpace)
import Data.List (find)
import Text.Read (readMaybe)
import UniTrack.Domain.Types

-- | Catalogo oficial de 46 asignaturas de Ingenieria en Sistemas Computacionales (ISIC-2010-224)
catalogoMaterias :: [DetalleMateria]
catalogoMaterias =
  [ DetalleMateria CalculoDiferencial            "ACF-0901" "Calculo Diferencial"                          CienciasBasicas      5 1
  , DetalleMateria CalculoIntegral               "ACF-0902" "Calculo Integral"                             CienciasBasicas      5 2
  , DetalleMateria AlgebraLineal                 "ACF-0903" "Algebra Lineal"                               CienciasBasicas      5 2
  , DetalleMateria CalculoVectorial              "ACF-0904" "Calculo Vectorial"                            CienciasBasicas      5 3
  , DetalleMateria EcuacionesDiferenciales       "ACF-0905" "Ecuaciones Diferenciales"                     CienciasBasicas      5 4
  , DetalleMateria FundamentosInvestigacion      "ACC-0906" "Fundamentos de Investigacion"                 GestionInvestigacion 4 1
  , DetalleMateria TallerEtica                   "ACA-0907" "Taller de Etica"                              GestionInvestigacion 4 1
  , DetalleMateria DesarrolloSustentable         "ACD-0908" "Desarrollo Sustentable"                       GestionInvestigacion 5 5
  , DetalleMateria TallerInvestigacionI          "ACA-0909" "Taller de Investigacion I"                    GestionInvestigacion 4 6
  , DetalleMateria TallerInvestigacionII         "ACA-0910" "Taller de Investigacion II"                   GestionInvestigacion 4 7
  , DetalleMateria AdministracionBaseDatos       "SCB-1001" "Administracion de Base de Datos"              AreaIngenieriaSoftware   5 6
  , DetalleMateria AdministracionRedes           "SCA-1002" "Administracion de Redes"                      InfraestructuraRedes 4 7
  , DetalleMateria ContabilidadFinanciera        "AEC-1008" "Contabilidad Financiera"                      GestionInvestigacion 4 2
  , DetalleMateria EstructuraDatos               "AED-1026" "Estructura de Datos"                          AreaIngenieriaSoftware   5 3
  , DetalleMateria FundamentosBaseDatos          "AEF-1031" "Fundamentos de Base de Datos"                 AreaIngenieriaSoftware   5 4
  , DetalleMateria FundamentosTelecomunicaciones "AEC-1034" "Fundamentos de Telecomunicaciones"            InfraestructuraRedes 4 5
  , DetalleMateria MatematicasDiscretas          "AEF-1041" "Matematicas Discretas"                        CienciasBasicas      5 1
  , DetalleMateria ProbabilidadEstadistica       "AEF-1052" "Probabilidad y Estadistica"                   CienciasBasicas      5 2
  , DetalleMateria ProgramacionWeb               "AEB-1055" "Programacion Web"                             AreaIngenieriaSoftware   5 7
  , DetalleMateria Quimica                       "AEC-1058" "Quimica"                                      CienciasBasicas      4 2
  , DetalleMateria SistemasOperativosI           "AEC-1061" "Sistemas Operativos I"                        InfraestructuraRedes 4 4
  , DetalleMateria FundamentosProgramacion       "AED-1285" "Fundamentos de Programacion"                  AreaIngenieriaSoftware   5 1
  , DetalleMateria ProgramacionOrientadaObjetos  "AED-1286" "Programacion Orientada a Objetos"             AreaIngenieriaSoftware   5 2
  , DetalleMateria ArquitecturaComputadoras      "SCD-1003" "Arquitectura de Computadoras"                 InfraestructuraRedes 5 5
  , DetalleMateria ConmutacionEnrutamientoRedes  "SCD-1004" "Conmutacion y Enrutamiento en Redes de Datos" InfraestructuraRedes 5 6
  , DetalleMateria CulturaEmpresarial            "SCC-1005" "Cultura Empresarial"                          GestionInvestigacion 4 3
  , DetalleMateria FisicaGeneral                 "SCF-1006" "Fisica General"                               CienciasBasicas      5 3
  , DetalleMateria FundamentosIngenieriaSoftware "SCC-1007" "Fundamentos de Ingenieria de Software"        AreaIngenieriaSoftware   4 5
  , DetalleMateria GestionProyectosSoftware      "SCG-1009" "Gestion de Proyectos de Software"             GestionInvestigacion 6 7
  , DetalleMateria Graficacion                   "SCC-1010" "Graficacion"                                  SistemasInteligentes 4 5
  , DetalleMateria IngenieriaSoftware            "SCD-1011" "Ingenieria de Software"                       AreaIngenieriaSoftware   5 6
  , DetalleMateria InteligenciaArtificial        "SCC-1012" "Inteligencia Artificial"                      SistemasInteligentes 4 8
  , DetalleMateria InvestigacionOperaciones      "SCC-1013" "Investigacion de Operaciones"                 CienciasBasicas      4 3
  , DetalleMateria LenguajesInterfaz             "SCC-1014" "Lenguajes de Interfaz"                        InfraestructuraRedes 4 6
  , DetalleMateria LenguajesAutomatasI           "SCD-1015" "Lenguajes y Automatas I"                      SistemasInteligentes 5 6
  , DetalleMateria LenguajesAutomatasII          "SCD-1016" "Lenguajes y Automatas II"                     SistemasInteligentes 5 7
  , DetalleMateria MetodosNumericos              "SCC-1017" "Metodos Numericos"                            CienciasBasicas      4 4
  , DetalleMateria PrincipiosElectricos          "SCD-1018" "Principios Electricos y Aplicaciones Digitales" InfraestructuraRedes 5 4
  , DetalleMateria ProgramacionLogicaFuncional   "SCC-1019" "Programacion Logica y Funcional"              SistemasInteligentes 4 7
  , DetalleMateria RedesComputadoras             "SCD-1021" "Redes de Computadoras"                        InfraestructuraRedes 5 5
  , DetalleMateria Simulacion                    "SCD-1022" "Simulacion"                                   SistemasInteligentes 5 5
  , DetalleMateria SistemasProgramables          "SCC-1023" "Sistemas Programables"                        InfraestructuraRedes 4 7
  , DetalleMateria TallerAdministracion          "SCH-1024" "Taller de Administración"                     GestionInvestigacion 4 1
  , DetalleMateria TallerBaseDatos               "SCA-1025" "Taller de Base de Datos"                      AreaIngenieriaSoftware   4 5
  , DetalleMateria TallerSistemasOperativos      "SCA-1026" "Taller de Sistemas Operativos"                InfraestructuraRedes 4 5
  , DetalleMateria TopicosAvanzadosProgramacion  "SCD-1027" "Topicos Avanzados de Programacion"            AreaIngenieriaSoftware   5 4
  ]

buscarPorMateria :: Materia -> Maybe DetalleMateria
buscarPorMateria mat = find (\d -> materia d == mat) catalogoMaterias

buscarPorClave :: String -> Maybe DetalleMateria
buscarPorClave c =
  let claveNorm = normalizar c
  in find (\d -> normalizar (clave d) == claveNorm) catalogoMaterias

buscarMateriaFlexible :: String -> Maybe DetalleMateria
buscarMateriaFlexible entrada =
  case readMaybe entrada :: Maybe Int of
    Just idx | idx >= 1 && idx <= length catalogoMaterias ->
      Just (catalogoMaterias !! (idx - 1))
    _ ->
      let q = normalizar entrada
      in find (\d -> normalizar (clave d) == q
                  || normalizar (show (materia d)) == q
                  || normalizar (nombreOficial d) == q) catalogoMaterias

normalizar :: String -> String
normalizar = map (quitarAcento . toLower) . filter (not . isSpace)
  where
    quitarAcento 'á' = 'a'
    quitarAcento 'é' = 'e'
    quitarAcento 'í' = 'i'
    quitarAcento 'ó' = 'o'
    quitarAcento 'ú' = 'u'
    quitarAcento ch  = ch