# Review Técnico — healthcare360

**Fecha:** junio 2026  
**Audiencia:** equipo JR / JR avanzado  
**Contexto:** proyecto en etapa de formación, a tiempo de cambiar decisiones técnicas  
**Modelo de negocio:** SaaS B2B para clínicas y grupos empresarios de clínicas

---

## Contexto de negocio — por qué esto cambia todo

Antes de entrar al stack técnico, hay que tener claro el modelo. El proyecto no es solo un portfolio: es un producto que se va a vender.

**Modelo de pricing inicial estimado:**
- 1 clínica: USD 200/mes
- Pack 3 clínicas: USD 500/mes

**Implicancias directas:**

Con 1 cliente (1 clínica a USD 200/mes), los costos de infraestructura no pueden superar los USD 40–60/mes para tener un margen mínimo viable. Con 3 clientes el techo sube, pero sigue siendo ajustado hasta alcanzar escala.

Esto descarta servicios como MWAA (~$300–400/mes) o Redshift Serverless (mínimo facturable continuo) en las primeras etapas del producto. No porque sean malas tecnologías, sino porque destruyen el margen hasta tener volumen.

**El punto de inflexión:** con 5–8 clientes activas, la infraestructura empieza a amortizarse y se puede escalar. Hasta ahí, cada servicio que se agregue tiene que justificarse contra el margen.

---

## Requisito operativo crítico: actualización cada 5 minutos

La documentación actual plantea pipelines por lotes (batch). Pero el requisito de negocio cambia eso: **el sistema debe reflejar el estado del paciente cada 5 minutos**, que es el tiempo que puede tardar en moverse entre pisos o entre consultorios dentro de una clínica.

Esto tiene consecuencias arquitecturales concretas:

| Componente | Batch (diseño actual) | Near real-time (requerido) |
|---|---|---|
| Extracción | DAG diario o por hora | DAG o trigger cada 5 min |
| Latencia de datos | Horas | < 5 minutos |
| Orquestación | Airflow con schedule largo | Airflow con schedule corto o Sensor |
| Procesamiento | Transformaciones pesadas aceptables | Transformaciones livianas obligatorias |
| Costo por ejecución | Bajo (pocas ejecuciones) | Más alto (288 ejecuciones/día por pipeline) |

**Estrategia recomendada para el MVP:**

El MVP puede funcionar con un DAG de Airflow con `schedule_interval="*/5 * * * *"` (cada 5 minutos) que:
1. Extrae solo los registros modificados desde la última ejecución (extracción incremental con `updated_at` o `event_date`).
2. Escribe en S3 / PostgreSQL local.
3. Dispara los modelos dbt incrementales.
4. Actualiza `gold_patient_timeline` y `gold_patient_summary`.

Esto es alcanzable localmente con Docker + Airflow + dbt incremental. **No requiere streaming ni Kafka.** El volumen clínico no lo justifica y el costo sería desproporcionado.

La clave técnica es que los modelos dbt se definan como `materialized='incremental'` desde el inicio, no como `table`. Ese cambio de configuración es lo que hace posible el ciclo de 5 minutos sin recalcular todo el historial en cada ejecución.

---

## Lo que está bien — no cambiar

El **dominio del problema** está correctamente definido. La entidad central (paciente), el modelo de eventos en `gold_patient_timeline`, las capas Raw/Bronze/Silver/Gold, los contratos de datos en YAML, la separación de ambientes, y el enfoque de privacidad desde el día 0 son decisiones correctas.

El **MVP** está bien acotado: 100 pacientes, una sola fuente (PostgreSQL), primera versión del timeline. Eso es lo correcto.

El modelo de datos **gold_patient_summary** con columnas como `high_frequency_patient_flag`, `recent_hospitalization_flag` y `data_quality_flags` está bien pensado para el caso de uso clínico.

---

## Problemas reales — justificados uno por uno

### 🔴 Problema 1: Stack demasiado pesado para un equipo JR

El diseño actual incluye simultáneamente: Airflow local + MWAA, Glue Jobs + PySpark, Athena, Redshift Serverless, QuickSight, Terraform, Docker, dbt, GitHub Actions, KMS, Lake Formation, Secrets Manager, CloudTrail, ECR/ECS/Lambda opcional, Bedrock.

Son 20+ servicios y tecnologías para un equipo JR/JR-avanzado. El riesgo concreto es **parálisis por configuración**: el equipo pasa semanas conectando piezas sin producir ningún modelo de datos útil.

**Recomendación:** separar en fases duras. Fase 1 termina con datos en gold y el pipeline funcionando cada 5 minutos. Fase 2 mete AWS real. Fase 3 mete warehouse y BI. La arquitectura final puede ser exactamente la misma, pero el camino tiene que ser incremental.

---

### 🔴 Problema 2: MWAA destruye el margen en etapa temprana

MWAA cuesta mínimo **~$300–400/mes** solo por existir, sin ejecutar un DAG.

Con el modelo de negocio de USD 200/mes por clínica, MWAA en solitario consume el 100% del ingreso del primer cliente. Eso es inviable.

**Recomendación concreta:** Airflow local con Docker para desarrollo y para la primera versión del producto. MWAA se agrega cuando se tengan al menos 5–8 clientes activas y el ingreso mensual lo justifique (~$1.000–1.600/mes). El código de los DAGs es idéntico entre ambos entornos.

---

### 🔴 Problema 3: Glue Jobs + PySpark es overkill para el volumen clínico y para el margen

Los datos de un hospital o clínica mediana son decenas de miles a algunos millones de filas. PySpark tiene sentido a partir de cientos de millones. Glue Jobs tienen overhead de arranque de 2–5 minutos por ejecución y cobran por hora de DPU.

Con un pipeline cada 5 minutos (288 ejecuciones/día), usar Glue Jobs dispara los costos de forma no lineal.

**Recomendación concreta:** dbt + Athena para las transformaciones. dbt corre SQL sobre Athena directamente, sin servidor, sin costo de cómputo fijo (se paga solo por los datos escaneados en cada query). El resultado en S3/Parquet es idéntico al de un Glue Job. Si el volumen crece, Glue se agrega sin cambiar el modelo de datos.

---

### 🟡 Problema 4: Redshift Serverless en el roadmap está demasiado pronto

Redshift Serverless tiene un mínimo facturable de 8 RPU (~$0.45/hora cuando está activo). No es gratuito y no es necesario si Athena ya cubre las queries analíticas.

**Recomendación:** Athena como query engine hasta que el caso de uso exija latencia sub-segundo o concurrencia alta con múltiples clínicas simultáneas. Redshift queda como módulo avanzado para cuando haya 10+ clínicas activas.

---

### 🟡 Problema 5: La capa Bronze necesita definirse como lógica o física, no dejarlo ambiguo

Con dbt + Athena, Bronze puede ser una capa lógica (vistas o tablas materializadas en Athena) sobre los archivos raw. No es necesario generar archivos Parquet separados para Bronze. Si se usan Glue Jobs, Bronze sí es una zona física en S3.

Dejar esto ambiguo hace que el equipo duplique trabajo sin saberlo.

**Recomendación:** definir desde el inicio que Bronze es una capa **lógica dbt** (modelos `view` o `table`) sobre los datos raw. Solo Silver y Gold generan Parquet en S3 como artefactos físicos.

---

### 🟡 Problema 6: Los modelos dbt deben ser incrementales desde el día 1

Si los modelos se definen como `materialized='table'`, cada ejecución recalcula todo el historial. Con un ciclo de 5 minutos eso es costoso e ineficiente.

**Recomendación concreta:** definir `gold_patient_timeline` y `gold_patient_summary` como `materialized='incremental'` con `unique_key='event_id'` desde el primer modelo. El patrón incremental de dbt es exactamente lo que resuelve el caso de uso de 5 minutos.

```sql
-- Ejemplo en dbt
{{ config(
    materialized='incremental',
    unique_key='event_id'
) }}

select ...
from {{ ref('silver_medical_encounters') }}

{% if is_incremental() %}
  where event_date >= (select max(event_date) from {{ this }})
{% endif %}
```

---

### 🟢 Sugerencia: Metabase como BI local para el MVP

QuickSight requiere cuenta AWS y tiene costo por usuario o por SPICE. Para la demo del MVP y para las primeras clínicas, **Metabase** corre en Docker, se conecta a PostgreSQL o Athena, y produce dashboards comparables en calidad visual. Se puede reemplazar por QuickSight o Grafana cuando la escala lo justifique, sin tocar los modelos gold.

---

## Análisis de relación costo/inversión/ganancia por fase

### Fase 1 — MVP local (sin AWS real)

| Ítem | Costo mensual |
|---|---|
| Docker local (dev) | $0 |
| MinIO local (simula S3) | $0 |
| Airflow local | $0 |
| dbt + DuckDB o PostgreSQL local | $0 |
| Metabase local | $0 |
| **Total infraestructura** | **$0** |

Inversión: tiempo del equipo. Sin costo de nube.  
Resultado: pipeline funcional cada 5 minutos, `gold_patient_timeline` operativo, dashboard demo.

---

### Fase 2 — AWS real (1–3 clínicas)

| Ítem | Costo mensual estimado |
|---|---|
| S3 (almacenamiento + requests) | ~$5–15 |
| Athena (queries por datos escaneados) | ~$5–20 |
| Glue Data Catalog | ~$1–5 |
| IAM, KMS, Secrets Manager | ~$5–10 |
| EC2 t3.small para Airflow (o Fargate) | ~$15–30 |
| **Total estimado** | **~$30–80/mes** |

Con 1 cliente a USD 200/mes: margen bruto de infraestructura ~60–85%.  
Con 3 clientes a USD 500/mes: margen bruto ~84–94%.

---

### Fase 3 — Escala (5+ clínicas)

| Ítem | Costo mensual estimado |
|---|---|
| Infraestructura Fase 2 | ~$80 |
| MWAA (orquestación managed) | ~$300–400 |
| Redshift Serverless (si Athena no alcanza) | ~$100–200 |
| QuickSight (por usuario) | ~$50–100 |
| **Total estimado** | **~$530–780/mes** |

Con 5 clientes (USD 200/mes c/u = USD 1.000/mes): margen ~22–47%.  
Con 10 clientes: margen ~$1.220–1.470/mes (~61–73%).

**Conclusión:** MWAA y Redshift solo son sostenibles a partir de ~5 clientes. Introducirlos antes destruye el margen.

---

## Arquitectura corregida por fases

```
FASE 1 — MVP local
──────────────────
Docker:
  postgres-source + sqlserver-source (datos demo anonimizados)
  Airflow (DAG cada 5 min, extracción incremental)
  dbt incremental → modelos bronze (lógico) / silver / gold
  MinIO (simula S3)
  Metabase (dashboards sobre gold)

Sin costo de AWS real.

FASE 2 — AWS real, 1–3 clínicas
─────────────────────────────────
S3 + Glue Catalog + Athena
dbt conectado a Athena (adapter dbt-athena)
Airflow en EC2 t3.small o Fargate (contenedor único)
IAM + KMS + Secrets Manager + CloudWatch
Terraform para provisionar todo
GitHub Actions para CI/CD

Costo: ~$30–80/mes. Margen viable desde el primer cliente.

FASE 3 — Escala, 5+ clínicas
──────────────────────────────
MWAA (reemplaza Airflow self-managed)
Redshift Serverless (si Athena ya no alcanza en latencia)
QuickSight (dashboards managed para clientes)
Amazon Bedrock (resumen v2 asistido por IA)
Multi-tenant: separación por clínica en S3 (prefijo por tenant)

Costo: ~$530–780/mes. Sostenible con 5+ clientes.
```

---

## Tabla de decisiones corregida

| Decisión | Original | Recomendado MVP | Recomendado Fase 3 |
|---|---|---|---|
| Orquestación local | Airflow local | ✅ mantener | ✅ mantener |
| Orquestación cloud | MWAA desde temprano | Diferir | MWAA cuando haya 5+ clientes |
| Ciclo de actualización | No especificado | **Cada 5 min (incremental)** | Cada 5 min (incremental) |
| Transformaciones | Glue Jobs + PySpark | **dbt incremental + Athena** | dbt + Athena (Glue si escala) |
| Bronze | Zona física siempre | **Capa lógica dbt** | Definir por volumen |
| Warehouse | Redshift Serverless pronto | Diferir | Redshift cuando Athena no alcance |
| BI | QuickSight | **Metabase local** | QuickSight |
| Materialización dbt | No definida | **incremental desde día 1** | incremental |
| Multi-tenancy | No mencionado | Prefijo S3 por clínica | Lake Formation por tenant |

---

## Lo que sí hay que mantener exactamente como está

- Estructura de carpetas del repositorio: bien pensada.
- Modelo `gold_patient_timeline` con `event_type` como discriminador.
- `gold_patient_summary` con columnas de flags clínicos.
- Contratos de datos en YAML por fuente.
- Anonimización/seudonimización desde el día 0 (no negociable en salud).
- pre-commit + GitHub Actions para validación de código.
- Separación de fuentes por schema en S3 (`source=postgres`, `source=sqlserver`).
- Estrategia de `patientid` como clave maestra con fallback a documento/afiliado.
- MVP acotado a 100 pacientes y fuente PostgreSQL.

---

## Consideración de seguridad adicional para modo SaaS

En el modelo de negocio B2B, cada clínica es un tenant. Desde el inicio hay que tener una estrategia de aislamiento de datos.

**Mínimo viable para MVP:**
- Prefijo S3 por clínica: `s3://healthcare360/clinic_id=001/raw/...`
- Variable de entorno `CLINIC_ID` en cada ejecución de Airflow.
- Columna `clinic_id` en todos los modelos silver y gold.

**En escala:**
- Lake Formation con permisos por base de datos en Glue Catalog.
- Un Athena Workgroup por clínica.
- Roles IAM distintos por cliente.

Agregar `clinic_id` en el modelo desde el día 1 evita una migración dolorosa cuando llegue el segundo cliente.

---

## Decisión de diseño: ¿quién consume Silver y quién consume Gold?

Esta es una decisión que no estaba en el diseño original y que vale la pena definir explícitamente, porque afecta tanto el modelado de datos como el control de acceso y el costo operativo.

**La respuesta corta: la capa de consumo la define el perfil del usuario, no una regla fija.**

### La lógica detrás de la distinción

Silver contiene datos limpios organizados por dominio clínico, sin integración entre fuentes. Gold contiene datos integrados, pre-agregados y listos para análisis cruzado.

Un médico en consulta no necesita que los datos estén integrados con internaciones y laboratorios de otras fuentes para ver la evolución que acaba de escribir. Necesita el dato fresco de un dominio específico. Gold agrega latencia de integración innecesaria para ese caso.

Un gerente que quiere ver pacientes hiperfrecuentadores por unidad y especialidad no puede armarlo sobre Silver porque los datos viven en tablas separadas. Necesita que Gold ya lo tenga calculado.

### Tabla de consumo por perfil

| Consumidor | Capa recomendada | Razón |
|---|---|---|
| Médico en consulta (dato operativo) | Silver | Dato fresco, dominio específico, sin overhead de integración |
| Médico viendo historial completo | Gold (`patient_timeline`) | Eventos de múltiples fuentes en una sola vista ordenada |
| Gerente / dirección | Gold (`dashboard_*`) | Métricas y agregaciones cross-dominio |
| Sistema de alertas clínicas | Silver | Reacciona a eventos individuales, no a resúmenes |
| Motor de resumen médico | Gold (`patient_summary`) | Necesita el consolidado pre-calculado |
| Data quality / auditoría | Silver + Gold | Compara lo que entró vs lo que salió |

### Implicancias técnicas

**Costo en Athena:** una query médica sobre Silver escanea una tabla de un dominio. La misma query sobre Gold escanea `patient_timeline` completa con datos integrados de todas las fuentes. Con 288 ejecuciones diarias del pipeline y consultas frecuentes desde la interfaz clínica, esa diferencia importa en la factura.

**Control de acceso:** Silver puede contener columnas técnicas o campos que no pasaron por el proceso de anonimización completo de Gold. No se debe exponer Silver directamente a usuarios finales. La solución correcta es crear **vistas SQL sobre Silver** que expongan solo las columnas necesarias para cada perfil, y documentarlas como contratos de acceso.

**Latencia:** Gold depende de que el pipeline de integración haya corrido. Para el ciclo de 5 minutos, Gold siempre va a tener hasta 5 minutos de lag. Silver, si se conecta directamente a la fuente o se actualiza con el mismo DAG de extracción, puede tener menos lag aún.

### Decisión concreta para el proyecto

Definir desde el inicio dos categorías de acceso:

**Acceso clínico operativo → vistas sobre Silver**
```
silver_medical_encounters_view   → médicos, enfermería
silver_laboratory_results_view   → médicos, laboratorio
silver_study_reports_view        → médicos, diagnóstico por imágenes
```

**Acceso analítico y gerencial → modelos Gold**
```
gold_patient_timeline            → historia clínica integrada
gold_patient_summary             → resumen por paciente
gold_dashboard_activity          → gerencia, administración
gold_high_frequency_patients     → gestión sanitaria
gold_dashboard_data_quality      → equipo de datos, auditoría
```

Agregar esta distinción a los contratos de datos en YAML y documentarla en `docs/data_model.md` desde el módulo 3, antes de construir los primeros modelos.

---

## Resumen ejecutivo

El proyecto tiene una base conceptual muy sólida. El problema no es lo que dice, sino el orden de introducción de tecnologías y la desconexión entre el modelo de negocio (SaaS con margen ajustado al inicio) y el stack elegido (servicios AWS de costo fijo alto).

Los cuatro cambios de mayor impacto son:

1. **Modelos dbt incrementales desde el inicio** → resuelve el ciclo de 5 minutos sin costo desproporcionado.
2. **Diferir MWAA y Redshift** → hace viable el margen con los primeros 1–3 clientes.
3. **Agregar `clinic_id` desde el modelo** → habilita el modo multi-tenant sin refactoring.
4. **Definir quién consume Silver y quién consume Gold** → reduce costo en Athena, mejora latencia clínica y establece el modelo de control de acceso desde el día 1.

Con estos ajustes, el equipo puede tener un MVP funcionando, con datos reales, pipeline cada 5 minutos y un dashboard demo en semanas, no meses, y con una infraestructura que no destruye el margen antes de tener clientes.
