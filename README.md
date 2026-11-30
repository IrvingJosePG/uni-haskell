# UniTrack - Sistema de Gestión Académica y Kardex Estudiantil

Sistema de consola desarrollado en **Haskell** bajo la arquitectura **Functional Core / Imperative Shell** para la administración del plan de estudios, evaluación de historial académico (Kardex), cálculo de promedios ponderados y generación de estadísticas semestrales de Ingeniería en Sistemas Computacionales (retícula **ISIC-2010-224** del TecNM).

## Arquitectura del Proyecto

El proyecto está modularizado separando el dominio, las reglas de negocio y los datos puros de la capa de presentación y pruebas:

```text
unitrack/
├── app/
│   └── Main.hs                        # Punto de entrada (UTF-8 e inicio de CLI)
├── src/
│   ├── UniTrack.hs                    # Módulo fachada
│   └── UniTrack/
│       ├── Domain/Types.hs            # Tipos algebraicos (ADT) y registros
│       ├── Config/ReglasAcademicas.hs # Parámetros y umbrales académicos
│       ├── Data/
│       │   ├── PlanEstudios.hs        # Catálogo de 46 asignaturas oficiales TecNM
│       │   └── KardexEstudiantes.hs   # Historial de 200 estudiantes por cohorte
│       ├── Service/
│       │   ├── Evaluacion.hs          # Promedios ponderados, créditos y estatus
│       │   └── Estadisticas.hs        # Índices de aprobación y rankings por área
│       └── UI/
│           ├── Formatter.hs           # Tablas ASCII, boletas y reportes
│           └── CLI.hs                 # Menú interactivo de consola
└── test/
    ├── TestFramework.hs               # Motor de aserciones unitarias
    └── Spec.hs                        # 8 suites de pruebas y casos frontera
```

## Funcionalidades Principales

- **Plan de Estudios (46 asignaturas):** consulta tabular con clave oficial TecNM, nombre, créditos SATCA y semestre.
- **Resumen General de Estudiantes (200 alumnos):** visualización de alumnos activos (190) o padrón histórico completo (200), paginada o filtrada por año de ingreso (2021 a 2025).
- **Búsqueda Flexible de Asignaturas:** localización segura mediante `Maybe` por índice, clave oficial, constructor o nombre.
- **Consulta de Kardex Individual:** desglose de materias cursadas, oportunidad (*Ordinario*, *Repetición*, *Especial*), créditos acumulados, promedio ponderado y dictamen académico (*Excelencia*, *Regular*, *Irregular*, *RiesgoEspecial*, *BajaEspecial*).
- **Detección de Riesgo Académico y Bajas:** filtrado de estudiantes en situación *Irregular*, *RiesgoEspecial*, con asignaturas en oportunidad *Especial* y bajas definitivas por reprobar *Especial* (estudiantes que ya no pertenecen al instituto).
- **Reporte Estadístico del Semestre:** índice global de aprobación, promedio general, Top 5 de materias con mayor reprobación y promedio por área de conocimiento.

# Compilación, Pruebas y Ejecución
Asegúrate de tener instalados GHC y Cabal (mediante GHCup) y ejecuta desde la raíz del proyecto:

```bash
# Compilar la biblioteca, el ejecutable y las pruebas
cabal build

# Ejecutar la suite completa de pruebas unitarias
cabal test

# Iniciar la aplicación interactiva en consola
cabal run unitrack

---

### 2. Verificar `.gitignore`

Asegúrate de que tu archivo `.gitignore` en la raíz de `unitrack/` ignore los archivos compilados pesados de Cabal:

```text
dist-newstyle/
*.o
*.hi
.ghc.environment.*