# healthcare360 — Documento unificado

## 1. Resumen ejecutivo

**healthcare360** es una plataforma de ingeniería de datos en salud para construir una vista 360 del paciente. Integra datos clínicos y administrativos provenientes de múltiples sistemas, como consultas médicas, laboratorios, informes de estudios, internaciones y padrones.

El proyecto tiene dos objetivos simultáneos:

1. Servir como proyecto integrador de aprendizaje avanzado en ingeniería de datos, AWS, Docker, Airflow, Terraform, GitHub Actions y modelado analítico.
2. Diseñarse con criterio de producto vendible para organizaciones de salud argentinas.

El ajuste principal respecto de la arquitectura inicial es ordenar la incorporación de tecnologías por fases para controlar costos. El ajuste principal respecto del modelo comercial es no cobrar solamente “por clínica”, sino por una combinación de cápita, volumen, sistemas integrados, módulos, frecuencia de actualización y soporte.

---

## 2. Problema que resuelve

En muchas organizaciones de salud, la información del paciente está distribuida en distintos sistemas:

- consultas médicas;
- evoluciones clínicas;
- diagnósticos;
- laboratorios;
- informes de estudios;
- internaciones;
- prescripciones;
- padrones;
- afiliaciones;
- datos demográficos;
- cobertura;
- unidades, delegaciones, profesionales y especialidades.

Esto obliga a médicos, administrativos, auditores y gerentes a consultar múltiples pantallas o bases para entender la situación del paciente.

**healthcare360** busca consolidar esos datos en una línea de tiempo clínica y en modelos analíticos que permitan:

- ver el historial relevante del paciente;
- detectar pacientes hiperfrecuentadores;
- mejorar la gestión sanitaria;
- controlar calidad de datos;
- generar resúmenes médicos;
- construir tableros operativos y gerenciales.

---

## 3. Alcance del MVP

El MVP debe ser acotado y demostrable.

### Incluye

- muestra inicial de 100 pacientes con mayor cantidad de consultas;
- extracción desde PostgreSQL;
- query raw de consultas médicas;
- query raw demográfica de esos mismos pacientes;
- estructura del repositorio;
- documentación del proyecto;
- datos reales guardados fuera del repositorio;
- primeras validaciones de calidad;
- primer diseño de `gold_patient_timeline`;
- primer diseño de `gold_patient_summary`.

### No incluye en la primera etapa

- MWAA;
- Redshift Serverless;
- Glue Jobs intensivos;
- QuickSight;
- Bedrock;
- IA generativa con datos reales;
- subida de datasets reales a GitHub.

---

## 4. Fuentes de datos previstas

### 4.1 Consultas médicas

Motor: PostgreSQL.

Tablas iniciales:

- `hdata.healthevents`
- `medicalencounters.medicalencounters`
- `hdata.patients`
- `hdata.healthservices`
- `bdata.units`
- `hdata.attentionplacedetails`
- `hdata.attentionplaces`
- `hdata.departmentspecializations`
- `hdata.specializations`
- `bdata.people`
- `core.users`

Campos relevantes:

- `patientid`
- `personid`
- `healtheventid`
- `eventdate`
- `healthserviceid`
- `unitid`
- `diagnosis`
- `evolution`
- `healtheventdetail`
- `isvoid`
- profesional
- usuario de carga
- especialidad
- unidad
- servicio

### 4.2 Datos demográficos y padrón

Campos recomendados:

- `patientid`
- `personid`
- identificador del paciente
- sexo
- fecha de nacimiento
- edad
- rango etario
- localidad
- provincia
- delegación
- tipo de afiliado id
- tipo de afiliado texto
- estado de afiliación id
- estado de afiliación texto
- fecha de alta
- fecha de baja
- cobertura / plan
- organización / financiador

`personid` es útil para cruzar con padrones, pero debe tratarse como dato sensible.

### 4.3 Laboratorio

Motor: SQL Server.

Campos a relevar:

- clave de paciente;
- clave de persona o afiliado;
- fecha del estudio;
- identificador del estudio;
- código de práctica;
- nombre de determinación;
- valor;
- unidad;
- rango de referencia;
- indicador de resultado anormal;
- estado o anulación;
- servicio solicitante.

### 4.4 Informes de estudios

Motor: SQL Server.

Campos a relevar:

- clave de paciente;
- fecha del estudio;
- tipo de estudio;
- texto del informe;
- profesional informante;
- servicio;
- estado del informe;
- identificador del informe.

### 4.5 Internaciones

Motor: a relevar.

Campos a relevar:

- clave de paciente;
- fecha de ingreso;
- fecha de egreso;
- servicio;
- diagnóstico de ingreso;
- diagnóstico de egreso;
- epicrisis o resumen;
- días de estadía;
- estado;
- identificador de episodio.

---

## 5. Entidad central y claves

La entidad central es el paciente.

Clave principal esperada:

```text
patientid
```

Claves auxiliares:

- `personid`;
- documento;
- CUIL/CUIT;
- número de afiliado;
- identificador interno de paciente;
- clave de padrón.

Para procesamiento interno se puede usar `personid`. Para demos, muestras públicas o repositorios, debe usarse un hash o identificador seudonimizado.

---

## 6. Sobre `identifier_hash`

`identifier_hash` es una versión enmascarada de un identificador real.

Ejemplo:

```text
identifier real: 20123456789
identifier_hash: 4f9a1c...
```

Sirve para reconocer que una persona es la misma entre datasets sin exponer el identificador original.

Recomendación:

- raw interno: puede contener claves reales si está en entorno seguro;
- datos para GitHub o demo: no deben contener DNI, CUIL, nombre, domicilio, teléfono, email ni `personid` real;
- datasets públicos: usar `patient_hash`, `person_hash` o `identifier_hash`.

---

## 7. Modelo principal: línea de tiempo clínica

La tabla central será:

```text
gold_patient_timeline
```

Cada fila representará un evento clínico, sin importar la fuente.

Ejemplo conceptual:

| patientid | event_date | event_type | source_system | title | clinical_text |
|---|---|---|---|---|---|
| 123 | 2026-01-10 | medical_encounter | postgresql | Consulta cardiología | Evolución clínica |
| 123 | 2026-01-15 | lab_result | sqlserver | Hemograma | Resultado de laboratorio |
| 123 | 2026-01-20 | study_report | sqlserver | Ecografía abdominal | Informe del estudio |
| 123 | 2026-02-03 | hospitalization | internaciones | Internación clínica | Epicrisis |

Tipos de evento:

```text
medical_encounter
lab_result
study_report
hospitalization
prescription
administrative_event
coverage_event
```

---

## 8. Capas de datos

### Raw

Copia casi directa de las fuentes.

Objetivo:

- preservar datos originales;
- auditar extracciones;
- evitar transformaciones destructivas.

Ejemplos locales:

```text
G:/Mariana/DESalud/healthcare360_data/raw/postgres/consultas/
G:/Mariana/DESalud/healthcare360_data/raw/postgres/pacientes/
G:/Mariana/DESalud/healthcare360_data/raw/sqlserver/laboratorio/
G:/Mariana/DESalud/healthcare360_data/raw/sqlserver/informes/
```

### Bronze

Normalización técnica.

En el MVP conviene que Bronze sea una capa lógica de dbt sobre raw, no necesariamente una zona física duplicada.

Objetivo:

- normalizar nombres de columnas;
- corregir tipos de datos;
- parsear fechas;
- agregar columnas técnicas;
- tratar duplicados técnicos.

### Silver

Datos limpios por dominio clínico:

```text
silver_medical_encounters
silver_laboratory_results
silver_study_reports
silver_hospitalizations
silver_patients
silver_affiliations
silver_providers
silver_units
silver_specializations
```

### Gold

Datos listos para consumo:

```text
gold_patient_timeline
gold_patient_summary
gold_dashboard_activity
gold_dashboard_data_quality
gold_high_frequency_patients
```

---

## 9. Silver vs Gold: quién consume qué

| Consumidor | Capa recomendada | Motivo |
|---|---|---|
| Médico en consulta, dato operativo | vistas controladas sobre Silver | dato fresco y específico |
| Médico viendo historial completo | Gold `patient_timeline` | vista integrada |
| Gerencia / dirección | Gold | métricas integradas |
| Sistema de alertas | Silver | eventos individuales |
| Motor de resumen médico | Gold `patient_summary` | consolidado pre-calculado |
| Auditoría / calidad | Silver + Gold | compara entrada y salida |

No se recomienda exponer Silver directamente sin vistas controladas.

---

## 10. Modelos Gold propuestos

### gold_patient_timeline

Columnas sugeridas:

```text
organization_id
patientid
personid_hash
patient_identifier_hash
event_id
event_date
event_type
event_subtype
source_system
source_table
source_record_id
unit_name
specialization_name
provider_name
title
clinical_text
diagnosis_text
result_text
is_abnormal
is_void
created_at
updated_at
```

### gold_patient_summary

Columnas sugeridas:

```text
organization_id
patientid
patient_identifier_hash
first_event_date
last_event_date
total_events
total_medical_encounters
total_lab_results
total_study_reports
total_hospitalizations
main_health_services
main_units
main_specializations
last_diagnosis
last_evolution
recent_abnormal_labs
recent_hospitalization_flag
high_frequency_patient_flag
data_quality_flags
summary_text
updated_at
```

---

## 11. Resumen médico

### Versión 1: determinística

Debe ser la primera versión.

Se genera con reglas SQL/Python a partir de:

- últimas consultas;
- diagnósticos recientes;
- últimas evoluciones;
- laboratorios relevantes;
- informes recientes;
- internaciones recientes;
- frecuencia de atención;
- especialidades más consultadas.

Ejemplo:

```text
Paciente con 14 eventos clínicos desde enero de 2026: 8 consultas médicas, 3 laboratorios, 2 informes de estudios y 1 internación. Último evento registrado el 12/06/2026 en clínica médica. Presenta actividad frecuente en cardiología. Revisar última evolución, resultados de laboratorio alterados y antecedentes de internación.
```

### Versión 2: IA

Etapa avanzada.

Servicios posibles:

- Amazon Bedrock;
- Amazon Comprehend Medical;
- Amazon HealthLake.

La IA debe usarse con datos minimizados, trazables y seudonimizados.

---

## 12. Dashboards previstos

- Overview asistencial.
- Pacientes hiperfrecuentadores.
- Laboratorio.
- Internaciones.
- Calidad de datos clínicos.
- Vista 360 del paciente.

Indicadores posibles:

- total de eventos;
- pacientes únicos;
- eventos por mes;
- top servicios;
- top unidades;
- top especialidades;
- diagnósticos frecuentes;
- eventos sin diagnóstico;
- eventos sin evolución;
- laboratorios alterados;
- internaciones;
- días de estadía;
- reingresos, si la fuente lo permite.

---

## 13. Arquitectura por fases

### Fase 1 — MVP local sin AWS real

Objetivo:

- construir valor sin costo cloud inicial;
- validar pipeline;
- validar modelo de datos;
- mostrar demo.

Componentes:

```text
Docker
Airflow local
PostgreSQL demo o fuente real controlada
SQL Server demo o fuente real controlada
MinIO
dbt incremental
Metabase
```

Flujo:

```text
Fuentes
   |
   v
Airflow local
   |
   v
Raw local / MinIO
   |
   v
dbt incremental
   |
   v
Silver / Gold
   |
   v
Metabase / resumen médico
```

### Fase 2 — AWS real de bajo costo

Objetivo:

- pasar a nube sin servicios managed caros.

Componentes:

```text
S3
Glue Data Catalog
Athena
IAM
KMS
Secrets Manager
CloudWatch
Airflow en EC2 o Fargate
Terraform
GitHub Actions
```

Servicios a diferir:

- MWAA;
- Redshift Serverless;
- Glue Jobs intensivos;
- QuickSight, si Metabase alcanza para la demo.

### Fase 3 — Escala

Componentes posibles:

```text
Amazon MWAA
Redshift Serverless
QuickSight
Lake Formation
Bedrock
ECR / ECS / Lambda
```

---

## 14. Decisiones técnicas corregidas

| Tema | Decisión recomendada |
|---|---|
| Orquestación inicial | Airflow local con Docker |
| Orquestación cloud inicial | Airflow en EC2/Fargate |
| MWAA | diferir hasta que haya escala |
| Transformación inicial | dbt incremental + SQL |
| Glue Jobs / PySpark | diferir hasta que el volumen lo justifique |
| Query engine inicial | Athena |
| Warehouse | diferir Redshift |
| BI inicial | Metabase |
| BI avanzado | QuickSight |
| Bronze | capa lógica dbt al inicio |
| Actualización | incremental desde el día 1 |
| Multi-tenant | `organization_id` desde el inicio |
| IA | después del resumen determinístico |

---

## 15. Actualización cada 5 minutos

Si el producto se usa en atención médica, la actualización frecuente puede ser necesaria.

No hace falta Kafka ni streaming en el MVP.

Patrón recomendado:

```text
Airflow cada 5 minutos
Extracción incremental
dbt incremental
Actualización de Silver/Gold
Resumen médico actualizado
```

Requisito clave:

- identificar campo incremental por fuente: `updated_at`, `created_at`, `event_date`, ID creciente o fecha de modificación;
- no recalcular todo el historial;
- usar modelos dbt incrementales.

Ejemplo conceptual:

```sql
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

## 16. Modelo comercial: no cobrar solo por clínica

Cobrar únicamente por clínica puede ser insuficiente o injusto para salud argentina.

Una clínica chica, una red de clínicas, una obra social y una prepaga tienen realidades muy distintas. Puede haber pocos establecimientos y mucha cápita, o muchas sedes con bajo volumen. También puede haber pocos usuarios, pero muchos sistemas integrados.

El precio debería considerar varios factores.

### Variables recomendadas

1. Cápita o población cubierta.
2. Volumen de eventos mensuales.
3. Cantidad de fuentes/sistemas integrados.
4. Módulos contratados.
5. Frecuencia de actualización.
6. Cantidad de usuarios.
7. Nivel de soporte/SLA.
8. Tipo de institución.

---

## 17. Pricing sugerido

Principio:

```text
base mensual + tramo de cápita + módulos + sistemas integrados + frecuencia + soporte
```

### Plan Piloto

- una fuente;
- muestra acotada;
- dashboard básico;
- actualización diaria o manual;
- sin IA.

### Plan Básico

- 1 a 2 fuentes;
- dashboard gerencial;
- línea de tiempo básica;
- actualización diaria u horaria;
- soporte básico.

### Plan Profesional

- 3 a 5 fuentes;
- consultas, laboratorio, informes e internaciones;
- patient timeline;
- resumen médico determinístico;
- dashboards de calidad;
- actualización cada 15 o 5 minutos.

### Plan Enterprise

- múltiples fuentes;
- multi-sede;
- multi-organización;
- alertas;
- auditoría;
- IA opcional;
- SLA;
- soporte premium;
- gobierno de datos avanzado.

---

## 18. Variables comerciales para salud argentina

### Cápita

Tramos posibles:

```text
Hasta 5.000 afiliados/pacientes
5.001 a 20.000
20.001 a 100.000
Más de 100.000
```

### Servicios o módulos activos

No cuesta lo mismo integrar solo consultas que integrar:

- consultas;
- laboratorio;
- imágenes;
- internaciones;
- padrón;
- turnos;
- auditoría;
- alertas.

### Sistemas integrados

Cada sistema adicional implica relevamiento, extracción, mantenimiento y soporte.

### Volumen mensual

Tramos posibles:

```text
hasta 100.000 eventos/mes
100.001 a 1.000.000 eventos/mes
más de 1.000.000 eventos/mes
```

### Frecuencia

```text
diaria
cada hora
cada 15 minutos
cada 5 minutos
```

### Usuarios

Puede formar parte del precio, pero no debería ser la única variable.

---

## 19. Propuesta comercial recomendada

No decir:

```text
Precio por clínica
```

Decir:

```text
Licencia mensual según población cubierta, módulos contratados, sistemas integrados, volumen de eventos, frecuencia de actualización y soporte.
```

Fórmula conceptual:

```text
precio mensual =
base de plataforma
+ tramo de cápita
+ módulos contratados
+ sistemas integrados adicionales
+ frecuencia near real-time
+ soporte/SLA
```

Módulos comercializables:

- tablero gerencial;
- paciente 360;
- resumen médico;
- calidad de datos;
- laboratorio;
- internaciones;
- auditoría / alertas;
- IA asistida.

---

## 20. Multi-organización

Aunque el precio no sea por clínica, el modelo técnico debe contemplar múltiples organizaciones.

En vez de `clinic_id`, para salud argentina conviene usar:

```text
organization_id
```

Porque el cliente puede ser:

- clínica;
- sanatorio;
- red de clínicas;
- obra social;
- prepaga;
- gerenciadora;
- grupo prestador.

Agregar desde el inicio:

```text
organization_id
source_system
source_table
extraction_datetime
batch_id
```

Ejemplo S3:

```text
s3://healthcare360/organization_id=001/raw/source=postgres/domain=consultas/year=2026/month=07/
```

---

## 21. Seguridad y privacidad

Principios:

- no subir datos reales a GitHub;
- no subir nombres, DNI, CUIL, teléfonos, domicilios ni emails;
- usar datos anonimizados o seudonimizados para demos;
- cifrar datos en reposo;
- cifrar datos en tránsito;
- gestionar secretos fuera del código;
- aplicar mínimo privilegio;
- auditar accesos;
- separar datos por organización;
- separar datos reales del repositorio.

Repositorio:

```text
healthcare360/
```

Datos reales fuera del repo:

```text
G:/Mariana/DESalud/healthcare360_data/
```

---

## 22. Docker

Docker se usará para desarrollo local reproducible.

Servicios previstos:

```text
airflow-webserver
airflow-scheduler
postgres-airflow-metadata
postgres-source-demo
sqlserver-source-demo
minio
dbt
metabase
```

Objetivos:

- no depender del entorno de cada PC;
- probar DAGs localmente;
- simular S3 con MinIO;
- ejecutar dbt;
- levantar dashboards demo;
- facilitar onboarding.

---

## 23. GitHub Actions

Workflows previstos:

```text
python-check.yml
terraform-check.yml
docker-check.yml
sql-check.yml
deploy-airflow-dags.yml
```

Validaciones:

```text
ruff
pytest
terraform fmt
terraform validate
docker compose config
sqlfluff
dbt compile
dbt test
```

---

## 24. Estructura del repositorio

Estructura inicial, sin sobrediseñar:

```text
healthcare360/
├── docs/
├── sql/
│   ├── raw/
│   ├── profiling/
│   └── quality_checks/
├── src/
│   ├── extractors/
│   ├── quality/
│   └── summary_engine/
├── dags/
├── terraform/
├── docker/
├── tests/
├── README.md
└── requirements.txt
```

dbt se agrega cuando empiece el modelado formal:

```text
dbt/
├── models/
│   ├── bronze/
│   ├── silver/
│   └── gold/
├── tests/
├── macros/
└── dbt_project.yml
```

---

## 25. Ubicación de queries y resultados

### Queries

Van en el repositorio:

```text
sql/raw/
```

Ejemplos:

```text
sql/raw/postgres_consultas_pacientes_top100_raw.sql
sql/raw/postgres_pacientes_demografia_top100_raw.sql
```

### Resultados reales

No van al repositorio.

Van en:

```text
G:/Mariana/DESalud/healthcare360_data/raw/postgres/consultas/
G:/Mariana/DESalud/healthcare360_data/raw/postgres/pacientes/
```

---

## 26. Roadmap actualizado

1. Documentación y decisiones iniciales.
2. GitHub y estructura del repo.
3. Queries raw y profiling.
4. Docker local.
5. Primer pipeline Airflow.
6. dbt incremental.
7. Metabase demo.
8. AWS bajo costo.
9. Seguridad y multi-organización.
10. Servicios managed en escala.
11. Resumen médico avanzado.
12. Presentación vendible.

---

## 27. Decisiones finales

| Tema | Decisión |
|---|---|
| Nombre | healthcare360 |
| Enfoque | producto + aprendizaje |
| Entidad central | paciente |
| Clave clínica | patientid |
| Clave auxiliar | personid |
| Multi-organización | organization_id |
| MVP | 100 pacientes top por consultas |
| Primera fuente | PostgreSQL consultas |
| Próximas fuentes | demografía, laboratorio, informes, internaciones |
| Data lake | raw / bronze / silver / gold |
| Bronze inicial | lógico con dbt |
| Transformación | SQL/dbt incremental |
| Orquestación inicial | Airflow local |
| AWS inicial | bajo costo |
| MWAA | diferido |
| Redshift | diferido |
| BI inicial | Metabase |
| BI avanzado | QuickSight |
| Resumen v1 | determinístico |
| Resumen v2 | IA opcional |
| Pricing | cápita + módulos + sistemas + volumen + frecuencia + soporte |
| Datos reales | fuera del repo |
| Datos públicos | anonimizados |

---

## 28. Próximos pasos inmediatos

1. Guardar este documento como `docs/descripcion_general.md`.
2. Ajustar el README para reflejar la arquitectura por fases.
3. Terminar la query raw de consultas.
4. Crear la query demográfica de los mismos 100 pacientes.
5. Exportar resultados reales fuera del repo.
6. Crear consultas de profiling.
7. Crear `.gitignore`.
8. Crear `.env.example`.
9. Preparar Docker local mínimo.

---

## 29. Conclusión

El proyecto tiene una base conceptual sólida. El ajuste necesario es ordenar el camino técnico y comercial.

Técnicamente, conviene empezar con un MVP local y barato, seguir con AWS de bajo costo y recién después incorporar servicios administrados más caros.

Comercialmente, no conviene cobrar solo por clínica. Para salud argentina es más razonable usar un modelo basado en población cubierta, volumen, módulos, sistemas integrados, frecuencia de actualización y soporte.

Así, healthcare360 puede funcionar como proyecto de aprendizaje avanzado y como base para una solución vendible y sostenible.
