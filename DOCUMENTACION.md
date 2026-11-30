# Documentación Técnica del Sistema **UniTrack**

**UniTrack** es una aplicación de consola desarrollada en **Haskell** (`Haskell2010`, GHC 9.10.3) bajo el patrón arquitectónico **Functional Core / Imperative Shell**. Modela la administración del plan de estudios oficial, el seguimiento de historial académico (Kardex), el cálculo de promedios ponderados por créditos SATCA, la detección de riesgo académico y bajas definitivas, y la generación de estadísticas semestrales para la carrera de **Ingeniería en Sistemas Computacionales (retícula ISIC-2010-224)** del Tecnológico Nacional de México (TecNM).

---

## 1. Propósito del Sistema y Reglas de Negocio

### 1.1 Propósito y alcance funcional

El sistema resuelve la evaluación determinista y transparente de trayectorias escolares a partir de dos fuentes de verdad inmutables en memoria: el catálogo oficial de **46 asignaturas** (`catalogoMaterias`) y el historial académico de **200 estudiantes** con **6,325 registros** (`historialKardex`). Sus objetivos principales son:

1. **Consultar la retícula académica** con clave oficial TecNM, nombre, área de conocimiento, créditos SATCA y semestre sugerido.
2. **Evaluar individualmente el Kardex estudiantil**, calculando materias cursadas, aprobadas, reprobadas, créditos acumulados, promedio ponderado por créditos y dictamen académico.
3. **Diferenciar estudiantes activos (`190`) de bajas definitivas (`10`)**, integrando tanto vistas operativas para alumnos inscritos como el padrón histórico completo (`200`).
4. **Detectar oportunamente estudiantes en situación vulnerable** (`Irregular`, `RiesgoEspecial`, cursando en `Especial`) y auditar las bajas definitivas por reprobar examen/curso especial (`BajaEspecial`).
5. **Generar reportes estadísticos globales** con índice de aprobación, promedio general, distribución por dictamen, Top 5 de asignaturas con mayor reprobación y promedio por área de conocimiento.

### 1.2 Parámetros y reglas académicas

Las reglas de evaluación se concentran en `src/UniTrack/Config/ReglasAcademicas.hs` y se aplican mediante guardas en `determinarEstatus` (`src/UniTrack/Service/Evaluacion.hs`):

| Parámetro / Regla | Valor / Criterio | Módulo |
| :--- | :--- | :--- |
| Calificación mínima aprobatoria | `70.0` (escala `0.0` a `100.0`) | `ReglasAcademicas.hs` |
| Promedio mínimo para `Excelencia` | `90.0` (redondeado a 2 decimales) | `ReglasAcademicas.hs` |
| Créditos mínimos aprobados para `Excelencia` | `20` créditos SATCA | `ReglasAcademicas.hs` |
| Límite de materias reprobadas en `Irregular` | `2` asignaturas | `ReglasAcademicas.hs` |
| Ponderación del promedio | Solo asignaturas aprobadas (`>= 70.0`), ponderadas por créditos | `Evaluacion.hs` |

**Jerarquía de dictamen académico (`determinarEstatus`, evaluada de mayor a menor severidad):**

1. **`BajaEspecial` (Baja definitiva — ya no pertenece al instituto):** el estudiante tiene al menos 1 asignatura con `oportunidad == Especial` y calificación `< 70.0`.
2. **`RiesgoEspecial`:** el estudiante continúa activo, pero tiene al menos 1 asignatura en `Especial` (aprobada), o bien tiene al menos 1 asignatura en `Repeticion` reprobada (`< 70.0`), o acumula más de `2` materias reprobadas.
3. **`Irregular`:** tiene `1` o `2` materias reprobadas (sin detonar ninguna condición de `RiesgoEspecial` ni `BajaEspecial`).
4. **`Excelencia`:** `0` reprobadas, promedio ponderado `>= 90.0`, todas las asignaturas cursadas en `Ordinario` y `>= 20` créditos aprobados.
5. **`Regular`:** cualquier estudiante activo con `0` reprobadas que no cumple todos los criterios de `Excelencia` (por ejemplo, promedio `< 90.0`, menos de `20` créditos o haber cursado y aprobado una materia en `Repeticion`).

### 1.3 Arquitectura del proyecto

El núcleo funcional puro carece de efectos secundarios (`IO`) y está separado de la capa de consola:

| Capa | Módulo / Archivo | Responsabilidad |
| :--- | :--- | :--- |
| **Entrada** | `app/Main.hs` | Configura codificación UTF-8 en `stdin`/`stdout` e inicia la CLI. |
| **Fachada** | `src/UniTrack.hs` | Re-exporta los módulos de dominio, configuración, datos, servicios y UI. |
| **Dominio** | `src/UniTrack/Domain/Types.hs` | Tipos algebraicos (ADT) y registros inmutables del dominio escolar. |
| **Configuración** | `src/UniTrack/Config/ReglasAcademicas.hs` | Umbrales numéricos y función de redondeo a 2 decimales. |
| **Datos Puros** | `src/UniTrack/Data/PlanEstudios.hs` | Catálogo de 46 asignaturas oficiales ISIC-2010-224 y búsquedas seguras (`Maybe`). |
| **Datos Puros** | `src/UniTrack/Data/KardexEstudiantes.hs` | 200 estudiantes (10 casos frontera base + 170 cohorte + 2 casos frontera `Especial` + 18 cohorte `Especial`). |
| **Servicios Puros** | `src/UniTrack/Service/Evaluacion.hs` | Promedio ponderado, créditos, dictamen, filtros de activos, riesgo, `Especial` y `BajaEspecial`. |
| **Servicios Puros** | `src/UniTrack/Service/Estadisticas.hs` | Estadísticas globales, Top 5 materias con más reprobaciones y promedio por área. |
| **Presentación** | `src/UniTrack/UI/Formatter.hs` | Formateo tabular ASCII (ancho máximo 94 caracteres), boletas Kardex y reportes. |
| **Interacción (`IO`)** | `src/UniTrack/UI/CLI.hs` | Menú interactivo de consola (`0`–`6`) y submenús de navegación/filtrado. |
| **Pruebas** | `test/TestFramework.hs`, `test/Spec.hs` | Motor de aserciones y 8 suites con 39 casos de prueba unitarios. |

---

## 2. Entidades, Modelos de Datos y Diagrama Relacional

### 2.1 Análisis de los modelos en Haskell (`UniTrack.Domain.Types`)

El dominio Haskell distingue tres categorías de tipos:

1. **Tipos enumerados / catálogos (ADT):**
   - `Materia`: enumeración acotada (`Enum`, `Bounded`) de **46 constructores** (desde `CalculoDiferencial` hasta `TopicosAvanzadosProgramacion`).
   - `AreaConocimiento`: **5 áreas** (`CienciasBasicas`, `AreaIngenieriaSoftware`, `InfraestructuraRedes`, `GestionInvestigacion`, `SistemasInteligentes`).
   - `Oportunidad`: **3 modalidades** de cursado (`Ordinario`, `Repeticion`, `Especial`).
   - `EstatusAcademico`: **5 dictámenes** (`Excelencia`, `Regular`, `Irregular`, `RiesgoEspecial`, `BajaEspecial`).
2. **Entidades base (registros persistentes):**
   - `DetalleMateria`: describe cada asignatura (`materia`, `clave`, `nombreOficial`, `area`, `creditos`, `semestre`).
   - `RegistroKardex`: representa cada asignatura cursada por un alumno (`idRegistro`, `matricula`, `nombreAlumno`, `cursada`, `calificacion`, `oportunidad`).
3. **Proyecciones / estructuras calculadas en tiempo de ejecución:**
   - `ResumenAlumno`: consolida el expediente de un estudiante (`resMatricula`, `resNombre`, `materiasCursadas`, `materiasAprobadas`, `materiasReprobadas`, `creditosAcumulados`, `promedioPonderado`, `estatus`).
   - `EstadisticasSemestre`: agrega los indicadores globales (`totalRegistros`, `totalEstudiantes`, `indiceAprobacion`, `promedioGeneral`, `alumnosExcelencia`, `alumnosEnRiesgo`, `alumnosBajaEspecial`, `topMateriasDificiles`, `promedioPorArea`).

**Consideración para el paso a Modelo Relacional (Normalización a 3FN):**

En `UniTrack.Domain.Types`, `RegistroKardex` mantiene `matricula` y `nombreAlumno` juntos en cada fila para simplificar las listas planas en Haskell. En una base de datos relacional, esto introduciría redundancia y anomalías de actualización (dependencia parcial/transitiva de `nombreAlumno` respecto a `matricula`). Por ello, en el modelo relacional normalizado en **Tercera Forma Normal (3FN)**:

- Se extrae la entidad independiente **`ESTUDIANTE`** (con `matricula` como clave primaria y atributos propios como `nombre_completo`, `anio_ingreso`, `activo` y `id_estatus_actual`).
- **`REGISTRO_KARDEX`** se convierte en la entidad asociativa/transaccional entre `ESTUDIANTE`, `ASIGNATURA` y `OPORTUNIDAD`, conservando únicamente `id_registro`, las claves foráneas y `calificacion`.
- **`ResumenAlumno`** y **`EstadisticasSemestre`** no son tablas físicas sino **vistas lógicas (`VW_RESUMEN_ALUMNO`, `VW_ESTADISTICAS_SEMESTRE`)** calculadas a partir de `ESTUDIANTE`, `REGISTRO_KARDEX` y `ASIGNATURA`.

---

### 2.2 Diagrama Entidad-Relación (Modelo Relacional 3FN)

```mermaid
erDiagram
    AREA_CONOCIMIENTO {
        int id_area PK
        varchar codigo_area UK
        varchar nombre_area
    }

    ASIGNATURA {
        int id_materia PK
        varchar clave UK
        varchar codigo_constructor UK
        varchar nombre_oficial
        int id_area FK
        smallint creditos
        smallint semestre
    }

    ESTATUS_ACADEMICO {
        int id_estatus PK
        varchar codigo_estatus UK
        varchar descripcion
        boolean es_baja_definitiva
    }

    ESTUDIANTE {
        char matricula PK
        varchar nombre_completo
        smallint anio_ingreso
        int id_estatus_actual FK
        boolean pertenece_instituto
    }

    OPORTUNIDAD {
        int id_oportunidad PK
        varchar codigo_oportunidad UK
        smallint orden_oportunidad
    }

    REGISTRO_KARDEX {
        int id_registro PK
        char matricula FK
        int id_materia FK
        int id_oportunidad FK
        decimal calificacion
    }

    AREA_CONOCIMIENTO ||--o{ ASIGNATURA : "agrupa"
    ASIGNATURA ||--o{ REGISTRO_KARDEX : "se_cursa_en"
    ESTUDIANTE ||--o{ REGISTRO_KARDEX : "registra"
    OPORTUNIDAD ||--o{ REGISTRO_KARDEX : "clasifica"
    ESTATUS_ACADEMICO ||--o{ ESTUDIANTE : "dictamina"
```

---

### 2.3 Diccionario de Entidades (Tablas y Mapeo a Haskell)

#### 1. `AREA_CONOCIMIENTO` (Catálogo de áreas de especialidad)
*Mapeo Haskell:* `AreaConocimiento` en `Types.hs` (5 valores).

| Columna | Tipo SQL sugerido | Llave / Restricción | Descripción y mapeo |
| :--- | :--- | :--- | :--- |
| `id_area` | `INT` | `PK` | Identificador único del área (`1..5`). |
| `codigo_area` | `VARCHAR(30)` | `UK`, `NOT NULL` | Constructor Haskell (`CienciasBasicas`, `AreaIngenieriaSoftware`, `InfraestructuraRedes`, `GestionInvestigacion`, `SistemasInteligentes`). |
| `nombre_area` | `VARCHAR(80)` | `NOT NULL` | Nombre legible del área de conocimiento. |

#### 2. `ASIGNATURA` (Catálogo oficial de materias ISIC-2010-224)
*Mapeo Haskell:* `DetalleMateria` + `Materia` en `Types.hs` y `catalogoMaterias` en `PlanEstudios.hs` (46 registros).

| Columna | Tipo SQL sugerido | Llave / Restricción | Descripción y mapeo |
| :--- | :--- | :--- | :--- |
| `id_materia` | `INT` | `PK` | Índice posicional (`1..46`) correspondiente al orden en `catalogoMaterias`. |
| `clave` | `VARCHAR(12)` | `UK`, `NOT NULL` | Clave oficial TecNM (ej. `ACF-0901`, `SCC-1019`) -> campo `clave`. |
| `codigo_constructor` | `VARCHAR(45)` | `UK`, `NOT NULL` | Nombre del constructor `Materia` (ej. `CalculoDiferencial`) -> campo `materia`. |
| `nombre_oficial` | `VARCHAR(80)` | `NOT NULL` | Nombre oficial de la asignatura -> campo `nombreOficial`. |
| `id_area` | `INT` | `FK -> AREA_CONOCIMIENTO(id_area)`, `NOT NULL` | Área de conocimiento -> campo `area`. |
| `creditos` | `SMALLINT` | `NOT NULL`, `CHECK (creditos > 0)` | Créditos SATCA (`4` a `6` en el catálogo actual) -> campo `creditos`. |
| `semestre` | `SMALLINT` | `NOT NULL`, `CHECK (semestre BETWEEN 1 AND 9)` | Semestre sugerido en retícula (`1..8` en el catálogo actual) -> campo `semestre`. |

#### 3. `OPORTUNIDAD` (Catálogo de oportunidades de evaluación)
*Mapeo Haskell:* `Oportunidad` en `Types.hs` (3 valores).

| Columna | Tipo SQL sugerido | Llave / Restricción | Descripción y mapeo |
| :--- | :--- | :--- | :--- |
| `id_oportunidad` | `INT` | `PK` | Identificador (`1`: `Ordinario`, `2`: `Repeticion`, `3`: `Especial`). |
| `codigo_oportunidad` | `VARCHAR(20)` | `UK`, `NOT NULL` | Constructor Haskell (`Ordinario`, `Repeticion`, `Especial`). |
| `orden_oportunidad` | `SMALLINT` | `NOT NULL`, `CHECK (orden_oportunidad BETWEEN 1 AND 3)` | Orden académico de intento de la asignatura. |

#### 4. `ESTATUS_ACADEMICO` (Catálogo de dictámenes escolares)
*Mapeo Haskell:* `EstatusAcademico` en `Types.hs` (5 valores).

| Columna | Tipo SQL sugerido | Llave / Restricción | Descripción y mapeo |
| :--- | :--- | :--- | :--- |
| `id_estatus` | `INT` | `PK` | Identificador del dictamen (`1..5`). |
| `codigo_estatus` | `VARCHAR(20)` | `UK`, `NOT NULL` | Constructor (`Excelencia`, `Regular`, `Irregular`, `RiesgoEspecial`, `BajaEspecial`). |
| `descripcion` | `VARCHAR(100)` | `NOT NULL` | Descripción normativa del estado académico. |
| `es_baja_definitiva` | `BOOLEAN` | `NOT NULL` | `TRUE` únicamente para `BajaEspecial`; `FALSE` para los 4 estatus activos. |

#### 5. `ESTUDIANTE` (Entidad extraída de `RegistroKardex` para normalización 3FN)
*Mapeo Haskell:* `matricula` + `nombreAlumno` de `RegistroKardex` y estado derivado `evaluarEstudiante` / `perteneceAlInstituto` (200 registros: 190 activos y 10 bajas).

| Columna | Tipo SQL sugerido | Llave / Restricción | Descripción y mapeo |
| :--- | :--- | :--- | :--- |
| `matricula` | `CHAR(8)` | `PK` | Matrícula única institucional (ej. `23161001`, `22161182`). Los dos primeros dígitos representan la cohorte de ingreso (`21..25`). |
| `nombre_completo` | `VARCHAR(80)` | `NOT NULL` | Nombre completo del estudiante (`nombreAlumno`). |
| `anio_ingreso` | `SMALLINT` | `NOT NULL` | Año de ingreso (`2021..2025`), usado en el filtro de la opción 2.3. |
| `id_estatus_actual` | `INT` | `FK -> ESTATUS_ACADEMICO(id_estatus)`, `NOT NULL` | Dictamen vigente calculado según `determinarEstatus` (actualizable por trigger o consulta). |
| `pertenece_instituto` | `BOOLEAN` | `NOT NULL` | Derivado de `estatus /= BajaEspecial` (`perteneceAlInstituto`). |

#### 6. `REGISTRO_KARDEX` (Tabla transaccional de historial académico)
*Mapeo Haskell:* `RegistroKardex` en `Types.hs` y `historialKardex` en `KardexEstudiantes.hs` (6,325 registros).

| Columna | Tipo SQL sugerido | Llave / Restricción | Descripción y mapeo |
| :--- | :--- | :--- | :--- |
| `id_registro` | `INT` | `PK` | Identificador consecutivo (`1..6325`) -> campo `idRegistro`. |
| `matricula` | `CHAR(8)` | `FK -> ESTUDIANTE(matricula)`, `NOT NULL` | Estudiante que cursó la materia -> campo `matricula`. |
| `id_materia` | `INT` | `FK -> ASIGNATURA(id_materia)`, `NOT NULL` | Asignatura cursada -> campo `cursada`. |
| `id_oportunidad` | `INT` | `FK -> OPORTUNIDAD(id_oportunidad)`, `NOT NULL` | Modalidad en que se cursó (`Ordinario`, `Repeticion`, `Especial`) -> campo `oportunidad`. |
| `calificacion` | `DECIMAL(5,2)` | `NOT NULL`, `CHECK (calificacion BETWEEN 0.00 AND 100.00)` | Calificación obtenida (`>= 70.0` aprueba) -> campo `calificacion`. |

*Restricción única recomendada:* `UNIQUE (matricula, id_materia, id_oportunidad)` para evitar duplicar un mismo intento de asignatura para el mismo estudiante.

#### 7. Vistas / Proyecciones derivadas (no son tablas base)

- **`VW_RESUMEN_ALUMNO` (`ResumenAlumno`):** agrupa `REGISTRO_KARDEX` por `matricula`, uniéndose con `ESTUDIANTE` y `ASIGNATURA` para calcular `materiasCursadas` (`COUNT(*)`), `materiasAprobadas`, `materiasReprobadas`, `creditosAcumulados` (`SUM(creditos)` donde `calificacion >= 70.0`), `promedioPonderado` y `estatus` (`determinarEstatus`).
- **`VW_ESTADISTICAS_SEMESTRE` (`EstadisticasSemestre`):** agrega sobre `REGISTRO_KARDEX` y `VW_RESUMEN_ALUMNO` el total de registros (`6,325`), total de estudiantes (`200`), índice global de aprobación (`97.38%`), promedio general ponderado (`82.94`), conteo de `Excelencia` (`27`), conteo en riesgo activo (`113`), conteo de `BajaEspecial` (`10`), ranking Top 5 materias con mayor reprobación y promedio por área.

---

### 2.4 Matriz de Relaciones e Integridad Referencial

| Entidad Padre (1) | Entidad Hija (N) | Cardinalidad | Clave Foránea (FK) | Política Sugerida |
| :--- | :--- | :--- | :--- | :--- |
| `AREA_CONOCIMIENTO` | `ASIGNATURA` | `1 : N` | `ASIGNATURA.id_area` | `ON UPDATE CASCADE / ON DELETE RESTRICT` |
| `ASIGNATURA` | `REGISTRO_KARDEX` | `1 : N` | `REGISTRO_KARDEX.id_materia` | `ON UPDATE CASCADE / ON DELETE RESTRICT` |
| `ESTUDIANTE` | `REGISTRO_KARDEX` | `1 : N` | `REGISTRO_KARDEX.matricula` | `ON UPDATE CASCADE / ON DELETE RESTRICT` |
| `OPORTUNIDAD` | `REGISTRO_KARDEX` | `1 : N` | `REGISTRO_KARDEX.id_oportunidad` | `ON UPDATE CASCADE / ON DELETE RESTRICT` |
| `ESTATUS_ACADEMICO` | `ESTUDIANTE` | `1 : N` | `ESTUDIANTE.id_estatus_actual` | `ON UPDATE CASCADE / ON DELETE RESTRICT` |

---

## 3. Pruebas Documentadas de la CLI (`src/UniTrack/UI/CLI.hs`)

Todas las opciones y sub-opciones del menú interactivo se ejecutaron contra la aplicación real mediante `runghc -isrc -iapp app/Main.hs` el **29/11/2026**, verificando tanto flujos válidos como manejo de entradas inválidas o inexistentes.

### 3.1 Matriz de cobertura de pruebas en consola

| Opción / Flujo | Sub-opción / Entrada probada | Función en `CLI.hs` | Resultado observado |
| :--- | :--- | :--- | :--- |
| **Menú principal** | Inicio del sistema | `bucleMenu` | Muestra 46 materias, `190 activos, 10 bajas` |
| **Opción 1** | `1` | `formatearCatalogo` | Lista las 46 asignaturas oficiales ISIC-2010-224 |
| **Opción 2.1** | `2` -> `1` | `opcionResumenEstudiantes` | Muestra lista completa de activos (`190 registros`) |
| **Opción 2.2** | `2` -> `2` -> `2` -> `Enter` | `navegarPaginas` | Página 1 de 8 (25 reg.), navega a página 2 de 8, retorna |
| **Opción 2.3 (válido)** | `2` -> `3` -> `2025` | `opcionResumenEstudiantes` | Filtra activos ingreso 2025 (`34 registros`) |
| **Opción 2.3 (vacío)** | `2` -> `3` -> `2019` | `opcionResumenEstudiantes` | Informa que no existen estudiantes activos para ese año |
| **Opción 2.4** | `2` -> `4` | `opcionResumenEstudiantes` | Muestra padrón histórico completo (`200 registros`) |
| **Opción 2 (inválido)** | `2` -> `9` | `opcionResumenEstudiantes` | Muestra `Modo no valido` y regresa al menú |
| **Opción 3 (índice)** | `3` -> `1` | `opcionBuscarMateria` | Encuentra `ACF-0901` (`Calculo Diferencial`) |
| **Opción 3 (clave minús.)** | `3` -> `scc-1019` | `opcionBuscarMateria` | Encuentra `SCC-1019` (`Programacion Logica y Funcional`) |
| **Opción 3 (nombre)** | `3` -> `calculo integral` | `opcionBuscarMateria` | Encuentra `ACF-0902` (`Calculo Integral`) |
| **Opción 3 (inexistente)** | `3` -> `XXX-9999` | `opcionBuscarMateria` | Muestra `No se encontro ninguna asignatura con ese criterio.` |
| **Opción 4 (`Excelencia`)** | `4` -> `23161001` | `opcionConsultarKardex` | Sofia Mendoza Ruiz, promedio `95.28`, `Excelencia` |
| **Opción 4 (`RiesgoEspecial`)** | `4` -> `23161181` | `opcionConsultarKardex` | Elena Vargas Montoya, `Especial` aprobado `74.0`, `RiesgoEspecial` |
| **Opción 4 (`BajaEspecial`)** | `4` -> `22161182` | `opcionConsultarKardex` | Mateo Delgado Rios, `Especial` reprobado `62.0`, `BajaEspecial (Ya no pertenece al instituto)` |
| **Opción 4 (inexistente)** | `4` -> `99999999` | `opcionConsultarKardex` | Muestra `No existen registros para la matricula ingresada.` |
| **Opción 5.1** | `5` -> `1` | `opcionRiesgoAcademico` | Lista estudiantes en `Irregular` / `RiesgoEspecial` (`113 registros`) |
| **Opción 5.2** | `5` -> `2` | `opcionRiesgoAcademico` | Lista únicamente dictamen `RiesgoEspecial` (`61 registros`) |
| **Opción 5.3** | `5` -> `3` | `opcionRiesgoAcademico` | Lista `20 alumnos` en `Especial` (`10 Aprobadas, 10 Reprobadas`) |
| **Opción 5.4** | `5` -> `4` | `opcionRiesgoAcademico` | Lista `10 alumnos` en `BajaEspecial` (baja definitiva) |
| **Opción 5 (inválido)** | `5` -> `9` | `opcionRiesgoAcademico` | Muestra `Filtro no valido` y regresa al menú |
| **Opción 6** | `6` | `generarEstadisticas` | Imprime reporte con `6325` registros, `200` alumnos, Top 5 y 5 áreas |
| **Opción inválida menú** | `9` | `bucleMenu` | Muestra `Opcion no valida. Intente nuevamente.` |
| **Opción 0** | `0` | `bucleMenu` | Muestra `Saliendo de UniTrack. Hasta luego.` y termina con código `0` |

---

### 3.2 Evidencia detallada por opción

#### Menú principal (`bucleMenu`)

```text
==============================================================================================
          UNITRACK - SISTEMA DE GESTION ACADEMICA Y KARDEX
==============================================================================================
  1. Ver Plan de Estudios (46 asignaturas oficiales TecNM)
  2. Ver resumen general de estudiantes (190 activos, 10 bajas)
  3. Buscar asignatura y creditos (buscarMateriaFlexible)
  4. Consultar Kardex y promedio ponderado de un alumno
  5. Filtrar estudiantes en riesgo academico, Especial y bajas (filtrarEnRiesgo)
  6. Ver reporte completo de estadisticas del semestre
  0. Salir
==============================================================================================
Seleccione una opcion (0-6):
```

---

#### Opción 1 — Ver Plan de Estudios (`formatearCatalogo catalogoMaterias`)

- **Entrada:** `1`
- **Salida real capturada** *(resumen de las 46 asignaturas mostrando inicio y final)*:

```text
==============================================================================================
   PLAN DE ESTUDIOS - INGENIERIA EN SISTEMAS COMPUTACIONALES (46 MATERIAS)
==============================================================================================
#    Clave       Asignatura                                             Creditos    Semestre
----------------------------------------------------------------------------------------------
1    ACF-0901    Calculo Diferencial                                    5           1
2    ACF-0902    Calculo Integral                                       5           2
3    ACF-0903    Algebra Lineal                                         5           2
...
44   SCA-1025    Taller de Base de Datos                                4           5
45   SCA-1026    Taller de Sistemas Operativos                          4           5
46   SCD-1027    Topicos Avanzados de Programacion                      5           4
==============================================================================================
```

---

#### Opción 2 — Ver resumen general de estudiantes (`opcionResumenEstudiantes`)

Submenú presentado:

```text
  MODO DE VISUALIZACION (190 ACTIVOS | 200 HISTORICOS):
  1. Ver lista completa de activos (190 estudiantes)
  2. Ver paginado de activos (25 estudiantes por pagina)
  3. Filtrar activos por año de ingreso (2021, 2022, 2023, 2024 o 2025)
  4. Ver padron historico completo incluyendo bajas (200 estudiantes)
  Elija modo (1-4):
```

- **Sub-opción 2.1 (`2` -> `1` — Lista completa de activos):** utiliza `filtrarActivos` excluyendo los 10 estudiantes `BajaEspecial`. *(Extracto fiel de 190 registros)*:

```text
==============================================================================================
   RESUMEN GENERAL DE ESTUDIANTES ACTIVOS (190 registros)
==============================================================================================
Matricula   Estudiante                    Aprobadas   Reprobadas   Promedio   Estatus
----------------------------------------------------------------------------------------------
23161001    Sofia Mendoza Ruiz            6           0            95.28      Excelencia
23161002    Carlos Ramirez Lopez          6           0            80.93      Regular
23161003    Valeria Ortiz Gomez           5           1            84.29      Irregular
23161004    Diego Herrera Castaneda       3           3            72.79      RiesgoEspecial
...
23161181    Elena Vargas Montoya          6           0            83.07      RiesgoEspecial
24161183    Patricia Cruz Ortiz           23          0            81.26      RiesgoEspecial
...
21161200    Irving Rodriguez Mendez       46          0            79.58      RiesgoEspecial
==============================================================================================
```

- **Sub-opción 2.2 (`2` -> `2` -> `2` -> `Enter` — Navegación paginada de activos):** muestra 25 estudiantes por página (8 páginas en total para 190 activos). *(Extracto fiel)*:

```text
==============================================================================================
   ESTUDIANTES - PAGINA 1 DE 8 (25 registros)
==============================================================================================
Matricula   Estudiante                    Aprobadas   Reprobadas   Promedio   Estatus
----------------------------------------------------------------------------------------------
23161001    Sofia Mendoza Ruiz            6           0            95.28      Excelencia
...
25161025    Beatriz Lopez Castro          11          1            80.14      Irregular
==============================================================================================

  Pagina (1-8, o Enter para volver): ==============================================================================================
   ESTUDIANTES - PAGINA 2 DE 8 (25 registros)
==============================================================================================
Matricula   Estudiante                    Aprobadas   Reprobadas   Promedio   Estatus
----------------------------------------------------------------------------------------------
21161026    Cesar Rodriguez Aguilar       45          1            78.20      RiesgoEspecial
...
25161050    Cesar Rodriguez Chavez        12          0            87.62      Regular
==============================================================================================

  Pagina (1-8, o Enter para volver):
```

- **Sub-opción 2.3 (`2` -> `3` — Filtro por año de ingreso):**
  - Entrada `2025` *(extracto de 34 registros)*:

```text
  Ingrese año de ingreso (ej. 2023 o 23): ==============================================================================================
   ESTUDIANTES ACTIVOS INGRESO 2025 (34 registros)
==============================================================================================
Matricula   Estudiante                    Aprobadas   Reprobadas   Promedio   Estatus
----------------------------------------------------------------------------------------------
25161015    Patricia Cruz Guzman          12          0            86.80      Regular
25161020    Ulises Rodriguez Mendez       9           3            80.76      RiesgoEspecial
...
25161175    Helena Lopez Mendoza          12          0            94.89      Excelencia
25161180    Mauricio Garcia Ruiz          11          1            79.42      RiesgoEspecial
==============================================================================================
```

  - Entrada `2019` (sin coincidencias):

```text
  Ingrese año de ingreso (ej. 2023 o 23):   No se encontraron estudiantes activos para el año de ingreso indicado.
```

- **Sub-opción 2.4 (`2` -> `4` — Padrón histórico completo incluyendo bajas):** muestra los `200 registros` completos, incluyendo las 10 bajas `BajaEspecial`. *(Extracto fiel)*:

```text
==============================================================================================
   PADRON HISTORICO COMPLETO DE ESTUDIANTES (INCLUYE BAJAS) (200 registros)
==============================================================================================
Matricula   Estudiante                    Aprobadas   Reprobadas   Promedio   Estatus
----------------------------------------------------------------------------------------------
23161001    Sofia Mendoza Ruiz            6           0            95.28      Excelencia
...
23161181    Elena Vargas Montoya          6           0            83.07      RiesgoEspecial
22161182    Mateo Delgado Rios            5           1            74.60      BajaEspecial
...
24161199    Helena Lopez Alvarez          22          1            78.99      BajaEspecial
21161200    Irving Rodriguez Mendez       46          0            79.58      RiesgoEspecial
==============================================================================================
```

- **Sub-opción inválida (`2` -> `9`):**

```text
  Elija modo (1-4):   Modo no valido. Regresando al menu principal.
```

---

#### Opción 3 — Buscar asignatura y créditos (`opcionBuscarMateria` / `buscarMateriaFlexible`)

- **Prueba A — Por índice (`1`):**

```text
Ingrese numero (1-46), clave (ej. SCC-1019) o nombre de materia: ----------------------------------------------------------------------------------------------
  Clave      : ACF-0901
  Asignatura : Calculo Diferencial (CalculoDiferencial)
  Area       : CienciasBasicas
  Creditos   : 5 | Semestre: 1
----------------------------------------------------------------------------------------------
```

- **Prueba B — Por clave en minúsculas (`scc-1019`):**

```text
Ingrese numero (1-46), clave (ej. SCC-1019) o nombre de materia: ----------------------------------------------------------------------------------------------
  Clave      : SCC-1019
  Asignatura : Programacion Logica y Funcional (ProgramacionLogicaFuncional)
  Area       : SistemasInteligentes
  Creditos   : 4 | Semestre: 7
----------------------------------------------------------------------------------------------
```

- **Prueba C — Por nombre normalizado sin acentos (`calculo integral`):**

```text
Ingrese numero (1-46), clave (ej. SCC-1019) o nombre de materia: ----------------------------------------------------------------------------------------------
  Clave      : ACF-0902
  Asignatura : Calculo Integral (CalculoIntegral)
  Area       : CienciasBasicas
  Creditos   : 5 | Semestre: 2
----------------------------------------------------------------------------------------------
```

- **Prueba D — Criterio inexistente (`XXX-9999`):**

```text
Ingrese numero (1-46), clave (ej. SCC-1019) o nombre de materia: No se encontro ninguna asignatura con ese criterio.
```

---

#### Opción 4 — Consultar Kardex y promedio ponderado (`opcionConsultarKardex`)

- **Prueba A — Alumno `Excelencia` (`23161001`):**

```text
Ejemplos de matricula: 23161001..23161010, 21161011 (8vo sem), 23161073 (6to sem), 25161180 (2do sem), 23161181 (Especial aprobado), 22161182 (BajaEspecial)
Ingrese la matricula del estudiante: ==============================================================================================
   KARDEX ACADEMICO: Sofia Mendoza Ruiz (23161001)
==============================================================================================
Clave       Asignatura                                      Oportunidad   Promedio  Estado
----------------------------------------------------------------------------------------------
ACF-0901    Calculo Diferencial                             Ordinario     95.0      APROBADA
AED-1285    Fundamentos de Programacion                     Ordinario     98.0      APROBADA
AEF-1041    Matematicas Discretas                           Ordinario     92.0      APROBADA
AED-1026    Estructura de Datos                             Ordinario     96.0      APROBADA
AEF-1031    Fundamentos de Base de Datos                    Ordinario     94.0      APROBADA
SCC-1019    Programacion Logica y Funcional                 Ordinario     97.0      APROBADA
----------------------------------------------------------------------------------------------
  Materias Cursadas: 6 | Aprobadas: 6 | Reprobadas: 0
  Creditos Acumulados : 29
  Promedio Ponderado  : 95.28
  Dictamen Academico  : Excelencia
==============================================================================================
```

- **Prueba B — Alumno con `Especial` aprobado y 0 reprobadas (`23161181` -> `RiesgoEspecial`):**

```text
==============================================================================================
   KARDEX ACADEMICO: Elena Vargas Montoya (23161181)
==============================================================================================
Clave       Asignatura                                      Oportunidad   Promedio  Estado
----------------------------------------------------------------------------------------------
ACF-0901    Calculo Diferencial                             Ordinario     82.0      APROBADA
ACF-0902    Calculo Integral                                Especial      74.0      APROBADA
AED-1285    Fundamentos de Programacion                     Ordinario     88.0      APROBADA
AED-1286    Programacion Orientada a Objetos                Ordinario     85.0      APROBADA
AED-1026    Estructura de Datos                             Ordinario     80.0      APROBADA
ACA-0907    Taller de Etica                                 Ordinario     91.0      APROBADA
----------------------------------------------------------------------------------------------
  Materias Cursadas: 6 | Aprobadas: 6 | Reprobadas: 0
  Creditos Acumulados : 29
  Promedio Ponderado  : 83.07
  Dictamen Academico  : RiesgoEspecial
==============================================================================================
```

- **Prueba C — Alumno con `Especial` reprobado (`22161182` -> `BajaEspecial`):**

```text
==============================================================================================
   KARDEX ACADEMICO: Mateo Delgado Rios (22161182)
==============================================================================================
Clave       Asignatura                                      Oportunidad   Promedio  Estado
----------------------------------------------------------------------------------------------
ACF-0901    Calculo Diferencial                             Repeticion    71.0      APROBADA
AED-1285    Fundamentos de Programacion                     Ordinario     76.0      APROBADA
AED-1286    Programacion Orientada a Objetos                Ordinario     73.0      APROBADA
AEF-1041    Matematicas Discretas                           Ordinario     75.0      APROBADA
AED-1026    Estructura de Datos                             Especial      62.0      REPROBADA
AEF-1031    Fundamentos de Base de Datos                    Ordinario     78.0      APROBADA
----------------------------------------------------------------------------------------------
  Materias Cursadas: 6 | Aprobadas: 5 | Reprobadas: 1
  Creditos Acumulados : 25
  Promedio Ponderado  : 74.60
  Dictamen Academico  : BajaEspecial (Ya no pertenece al instituto)
==============================================================================================
```

- **Prueba D — Matrícula inexistente (`99999999`):**

```text
Ingrese la matricula del estudiante: No existen registros para la matricula ingresada.
```

---

#### Opción 5 — Riesgo académico, Especial y bajas (`opcionRiesgoAcademico`)

Submenú presentado:

```text
  1. Ver todos los estudiantes en Irregular / RiesgoEspecial
  2. Ver unicamente dictamen RiesgoEspecial (requieren atencion inmediata)
  3. Ver unicamente estudiantes que cursaron un Especial
  4. Ver estudiantes de baja por reprobar Especial (ya no pertenecen al instituto)
  Elija filtro (1-4):
```

- **Sub-opción 5.1 (`5` -> `1` — `Irregular` o `RiesgoEspecial`):** lista los 113 alumnos activos en riesgo (`52 Irregular + 61 RiesgoEspecial`). *(Extracto fiel)*:

```text
==============================================================================================
   ESTUDIANTES EN SITUACION IRREGULAR O RIESGO ESPECIAL (113 registros)
==============================================================================================
Matricula   Estudiante                    Aprobadas   Reprobadas   Promedio   Estatus
----------------------------------------------------------------------------------------------
23161003    Valeria Ortiz Gomez           5           1            84.29      Irregular
23161004    Diego Herrera Castaneda       3           3            72.79      RiesgoEspecial
23161007    Fernanda Cruz Jimenez         5           1            77.87      Irregular
23161008    Jorge Luis Navarro            3           3            77.33      RiesgoEspecial
...
23161198    Gabriel Garcia Ruiz           38          0            81.43      RiesgoEspecial
21161200    Irving Rodriguez Mendez       46          0            79.58      RiesgoEspecial
==============================================================================================
```

- **Sub-opción 5.2 (`5` -> `2` — Únicamente `RiesgoEspecial`):** lista los 61 alumnos activos con dictamen `RiesgoEspecial`. *(Extracto fiel)*:

```text
==============================================================================================
   ESTUDIANTES EN DICTAMEN RIESGO ESPECIAL (61 registros)
==============================================================================================
Matricula   Estudiante                    Aprobadas   Reprobadas   Promedio   Estatus
----------------------------------------------------------------------------------------------
23161004    Diego Herrera Castaneda       3           3            72.79      RiesgoEspecial
23161008    Jorge Luis Navarro            3           3            77.33      RiesgoEspecial
...
23161198    Gabriel Garcia Ruiz           38          0            81.43      RiesgoEspecial
21161200    Irving Rodriguez Mendez       46          0            79.58      RiesgoEspecial
==============================================================================================
```

- **Sub-opción 5.3 (`5` -> `3` — Estudiantes con asignaturas en oportunidad `Especial`):** salida completa (`20 alumnos`, `10 Aprobadas` y `10 Reprobadas`):

```text
==============================================================================================
   ALUMNOS CON MATERIAS EN OPORTUNIDAD ESPECIAL (20 alumnos)
==============================================================================================
Matricula Estudiante                Clave     Asignatura                  Calif. Resultado
----------------------------------------------------------------------------------------------
23161181  Elena Vargas Montoya      ACF-0902  Calculo Integral            74.0   APROBADA
22161182  Mateo Delgado Rios        AED-1026  Estructura de Datos         62.0   REPROBADA
24161183  Patricia Cruz Ortiz       ACF-0902  Calculo Integral            73.0   APROBADA
21161184  Quintin Morales Herrera   ACF-0903  Algebra Lineal              63.0   REPROBADA
22161185  Rebeca Jimenez Rojas      AED-1285  Fundamentos de Programacion 63.0   REPROBADA
23161186  Santiago Garcia Romero    ACF-0901  Calculo Diferencial         73.0   APROBADA
24161187  Teresa Lopez Castro       AEF-1041  Matematicas Discretas       62.0   REPROBADA
21161188  Ulises Rodriguez Aguilar  AED-1026  Estructura de Datos         77.0   APROBADA
22161189  Veronica Cruz Ramos       ACF-0902  Calculo Integral            75.0   APROBADA
23161190  Ximena Morales Salazar    ACF-0903  Algebra Lineal              65.0   REPROBADA
24161191  Yair Jimenez Moreno       AED-1285  Fundamentos de Programacion 58.0   REPROBADA
21161192  Alejandro Garcia Vargas   ACF-0901  Calculo Diferencial         75.0   APROBADA
22161193  Beatriz Lopez Mendoza     AEF-1041  Matematicas Discretas       62.0   REPROBADA
23161194  Cesar Rodriguez Chavez    AED-1026  Estructura de Datos         77.0   APROBADA
24161195  Daniela Cruz Guzman       ACF-0902  Calculo Integral            77.0   APROBADA
21161196  Eduardo Morales Castillo  ACF-0903  Algebra Lineal              55.0   REPROBADA
22161197  Fatima Jimenez Medina     AED-1285  Fundamentos de Programacion 57.0   REPROBADA
23161198  Gabriel Garcia Ruiz       ACF-0901  Calculo Diferencial         77.0   APROBADA
24161199  Helena Lopez Alvarez      AEF-1041  Matematicas Discretas       54.0   REPROBADA
21161200  Irving Rodriguez Mendez   AED-1026  Estructura de Datos         73.0   APROBADA
----------------------------------------------------------------------------------------------
  Total alumnos en Especial: 20 | Materias en Especial: 20 (Aprobadas: 10, Reprobadas: 10)
==============================================================================================
```

- **Sub-opción 5.4 (`5` -> `4` — Estudiantes de baja definitiva por reprobar `Especial`):** salida completa (`10 alumnos`):

```text
==============================================================================================
   ESTUDIANTES DE BAJA POR ESPECIAL (YA NO PERTENECEN AL INSTITUTO) (10 alumnos)
==============================================================================================
Matricula Estudiante                Clave     Asignatura                  Calif. Dictamen
----------------------------------------------------------------------------------------------
22161182  Mateo Delgado Rios        AED-1026  Estructura de Datos         62.0   BajaEspecial
21161184  Quintin Morales Herrera   ACF-0903  Algebra Lineal              63.0   BajaEspecial
22161185  Rebeca Jimenez Rojas      AED-1285  Fundamentos de Programacion 63.0   BajaEspecial
24161187  Teresa Lopez Castro       AEF-1041  Matematicas Discretas       62.0   BajaEspecial
23161190  Ximena Morales Salazar    ACF-0903  Algebra Lineal              65.0   BajaEspecial
24161191  Yair Jimenez Moreno       AED-1285  Fundamentos de Programacion 58.0   BajaEspecial
22161193  Beatriz Lopez Mendoza     AEF-1041  Matematicas Discretas       62.0   BajaEspecial
21161196  Eduardo Morales Castillo  ACF-0903  Algebra Lineal              55.0   BajaEspecial
22161197  Fatima Jimenez Medina     AED-1285  Fundamentos de Programacion 57.0   BajaEspecial
24161199  Helena Lopez Alvarez      AEF-1041  Matematicas Discretas       54.0   BajaEspecial
----------------------------------------------------------------------------------------------
  Total bajas definitivas por Especial: 10 | Materias reprobadas en Especial: 10
==============================================================================================
```

- **Sub-opción inválida (`5` -> `9`):**

```text
  Elija filtro (1-4):   Filtro no valido. Regresando al menu principal.
```

---

#### Opción 6 — Reporte estadístico del semestre (`generarEstadisticas historialKardex`)

- **Entrada:** `6`
- **Salida real capturada:**

```text
==============================================================================================
   REPORTE ESTADISTICO DEL SEMESTRE - UNITRACK
==============================================================================================
  Total de registros evaluados : 6325
  Total de estudiantes         : 200
  Indice global de aprobacion  : 97.38%
  Promedio general ponderado   : 82.94
  Alumnos en Excelencia        : 27
  Alumnos en Riesgo / Irregular: 113
  Alumnos en Baja por Especial : 10
----------------------------------------------------------------------------------------------
  TOP 5 MATERIAS CON MAYOR INDICE DE REPROBACION:
   - CalculoDiferencial                  Reprobados:  50
   - AlgebraLineal                       Reprobados:  28
   - CalculoIntegral                     Reprobados:  27
   - CalculoVectorial                    Reprobados:  20
   - EcuacionesDiferenciales             Reprobados:  20
----------------------------------------------------------------------------------------------
  PROMEDIO POR AREA DE CONOCIMIENTO:
   - CienciasBasicas                     Promedio: 81.25
   - AreaIngenieriaSoftware              Promedio: 82.87
   - InfraestructuraRedes                Promedio: 82.80
   - GestionInvestigacion                Promedio: 82.51
   - SistemasInteligentes                Promedio: 83.02
==============================================================================================
```

---

#### Manejo de error en menú principal y Opción 0 — Salir

- **Entrada inválida en menú (`9`) y salida (`0`):**

```text
Seleccione una opcion (0-6): Opcion no valida. Intente nuevamente.
...
Seleccione una opcion (0-6): Saliendo de UniTrack. Hasta luego.
```

---

## 4. Resumen de Pruebas Unitarias (`test/Spec.hs`)

Ejecución mediante `runghc -isrc -itest test/Spec.hs`: **39 aprobadas, 0 fallidas**.

| Suite | Descripción | Casos aprobados |
| :--- | :--- | :---: |
| `1` | Integridad del Plan de Estudios (46 materias, constructores, claves únicas, créditos > 0) | `4` |
| `2` | Integridad del Historial Académico (200 estudiantes, rango `[0,100]`, cohortes, 20 en `Especial`, IDs `1..N`) | `7` |
| `3` | Búsqueda Segura de Materias y Créditos (`Maybe`, clave, índice, nombre sin acentos, inexistente) | `4` |
| `4` | Cálculo de Créditos y Promedio Ponderado (lista vacía, Sofía `95.28`, omisión de reprobadas / `69.5`) | `4` |
| `5` | Clasificación de Estatus y Casos Frontera (`Excelencia`, `Regular`, `Irregular`, `RiesgoEspecial`, `BajaEspecial`) | `8` |
| `6` | Filtrado de Alumnos en Riesgo Académico, `Especial`, `BajaEspecial` y `filtrarActivos` (`190 + 10 = 200`) | `6` |
| `7` | Estadísticas Globales y Rankings (historial vacío, 200 estudiantes, 10 `BajaEspecial`, Top 5) | `4` |
| `8` | Consistencia General del Sistema (`aprobadas + reprobadas = total`, 5 áreas calculadas) | `2` |
| **Total** | **8 suites completas** | **`39 aprobadas / 0 fallidas`** |
