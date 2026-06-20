# Healthcare 360 Analytics Platform on AWS

## 1. Descripción general

Este proyecto tiene como objetivo construir una plataforma integral de ingeniería de datos y analítica clínica sobre AWS, orientada a integrar información longitudinal de pacientes desde múltiples fuentes operacionales.

La plataforma permitirá consolidar datos de consultas médicas, laboratorios, informes de estudios e internaciones para construir una vista 360 del paciente, generar tableros de salud y producir un resumen clínico breve que ayude al médico al momento de la atención.

El proyecto está diseñado como un proyecto integrador de aprendizaje, similar a un proyecto final de bootcamp, incorporando tecnologías modernas de Data Engineering, Cloud, DevOps, infraestructura como código, orquestación, contenedores, calidad de datos, seguridad y visualización.

## 2. Objetivo del proyecto

Construir una solución de datos en AWS que permita:

- Extraer datos clínicos desde PostgreSQL y SQL Server.
- Almacenar datos crudos en un data lake sobre Amazon S3.
- Transformar datos raw en modelos silver y gold.
- Unificar eventos clínicos de distintas fuentes en una línea de tiempo por paciente.
- Crear tableros analíticos para gestión sanitaria.
- Generar un resumen clínico breve y útil para médicos.
- Automatizar pipelines con Apache Airflow / Amazon MWAA.
- Versionar código y automatizar validaciones/despliegues con GitHub Actions.
- Provisionar infraestructura con Terraform.
- Desarrollar localmente con Docker.

## 3. Nombre propuesto

Healthcare 360 Analytics Platform

Nombre de repositorio sugerido:

```text
healthcare360
```

Descripción sugerida:

```text
AWS data engineering platform for patient 360 analytics, clinical timelines, dashboards, and automated medical summaries.
```

## 4. Problema que resuelve

En muchos sistemas de salud, la información del paciente está distribuida en múltiples bases y módulos:

- Consultas médicas.
- Laboratorios.
- Informes de estudios.
- Internaciones.
- Diagnósticos.
- Evoluciones clínicas.
- Prestadores.
- Unidades de atención.

Esto obliga al médico o al personal administrativo a revisar múltiples pantallas o filas de historia clínica para entender rápidamente el estado del paciente.

La solución propuesta busca integrar esa información en una vista longitudinal y analítica, permitiendo tanto explotación gerencial como soporte operativo al médico.

## 5. Fuentes de datos previstas

### 5.1 Consultas médicas

- Motor: PostgreSQL.
- Dominio: consultas médicas / eventos de salud.
- Tablas principales iniciales:
  - `hdata.healthevents`.
  - `medicalencounters.medicalencounters`.
  - `hdata.patients`.
  - `hdata.healthservices`.
  - `bdata.units`.
  - `hdata.attentionplacedetails`.
  - `hdata.attentionplaces`.
  - `hdata.departmentspecializations`.
  - `hdata.specializations`.
  - `bdata.people`.
  - `core.users`.

Campos relevantes:

- `patientid`.
- `healtheventid`.
- `eventdate`.
- `healthserviceid`.
- `unitid`.
- `diagnosis`.
- `evolution`.
- `healtheventdetail`.
- `isvoid`.

### 5.2 Laboratorio

- Motor: SQL Server.
- Dominio: resultados de laboratorio.
- Campos a relevar:
  - clave de paciente.
  - fecha del resultado.
  - código de práctica o análisis.
  - nombre de determinación.
  - valor numérico.
  - unidad.
  - rango de referencia.
  - flag de anormalidad.
  - estado/anulación.
  - identificador del estudio o resultado.

### 5.3 Informes de estudios

- Motor: SQL Server.
- Dominio: informes de estudios, imágenes u otros informes médicos.
- Campos a relevar:
  - clave de paciente.
  - fecha del estudio.
  - tipo de estudio.
  - texto del informe.
  - profesional informante.
  - estado del informe.
  - identificador del informe.

### 5.4 Internaciones

- Motor: a relevar.
- Dominio: episodios de internación.
- Campos a relevar:
  - clave de paciente.
  - fecha de ingreso.
  - fecha de egreso.
  - servicio.
  - diagnóstico de ingreso.
  - diagnóstico de egreso.
  - epicrisis o resumen de internación.
  - estado.
  - identificador de episodio.

## 6. Entidad central

La entidad central del proyecto será el paciente.

Clave principal esperada:

```text
patientid
```

Cuando una fuente externa no tenga directamente `patientid`, será necesario definir una estrategia de vinculación mediante identificadores alternativos, por ejemplo:

- documento.
- número de afiliado.
- identificador interno.
- clave maestra de paciente.

Para fines de portfolio, los identificadores sensibles deberán ser anonimizados o seudonimizados.

## 7. Concepto principal: línea de tiempo clínica

La tabla central de producto será:

```text
gold_patient_timeline
```

Cada fila representará un evento clínico del paciente, independientemente de la fuente de origen.

Ejemplo conceptual:

| patientid | event_date | event_type | source_system | title | clinical_text |
|---|---|---|---|---|---|
| 123 | 2026-01-10 | medical_encounter | postgresql | Consulta cardiología | Evolución clínica |
| 123 | 2026-01-15 | lab_result | sqlserver | Hemograma | Hb 11.2, GB 8000 |
| 123 | 2026-01-20 | study_report | sqlserver | Ecografía abdominal | Informe del estudio |
| 123 | 2026-02-03 | hospitalization | source_x | Internación clínica | Epicrisis |

## 8. Capas del data lake

El data lake tendrá una arquitectura por zonas.

### 8.1 Raw

Copia casi directa de las fuentes operacionales.

Objetivo:

- preservar datos originales.
- auditar extracciones.
- evitar transformaciones destructivas.

Ejemplo:

```text
s3://healthcare360/raw/source=postgres/domain=consultas/year=2026/month=06/
s3://healthcare360/raw/source=sqlserver/domain=laboratory/year=2026/month=06/
s3://healthcare360/raw/source=sqlserver/domain=reports/year=2026/month=06/
s3://healthcare360/raw/source=unknown/domain=hospitalizations/year=2026/month=06/
```

### 8.2 Bronze

Datos normalizados técnicamente.

Objetivo:

- tipos de datos corregidos.
- nombres de columnas estandarizados.
- fechas parseadas.
- duplicados técnicos tratados.
- columnas de auditoría agregadas.

### 8.3 Silver

Datos limpios por dominio clínico.

Ejemplos:

```text
silver_medical_encounters
silver_laboratory_results
silver_study_reports
silver_hospitalizations
silver_patients
silver_providers
silver_units
silver_specializations
```

### 8.4 Gold

Datos listos para consumo analítico y producto.

Ejemplos:

```text
gold_patient_timeline
gold_patient_summary
gold_dashboard_activity
gold_dashboard_data_quality
gold_high_frequency_patients
```

## 9. Modelo Gold propuesto

### 9.1 gold_patient_timeline

Columnas sugeridas:

```text
patientid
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

Tipos de evento sugeridos:

```text
medical_encounter
lab_result
study_report
hospitalization
prescription
administrative_event
```

### 9.2 gold_patient_summary

Columnas sugeridas:

```text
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

## 10. Resumen médico automático

El resumen médico se construirá en dos etapas.

### 10.1 Versión 1: resumen determinístico

Sin IA generativa.

Se generará con reglas SQL/Python a partir de:

- últimas consultas.
- diagnósticos recientes.
- últimas evoluciones.
- resultados de laboratorio relevantes.
- estudios recientes.
- internaciones recientes.
- frecuencia de atención.
- especialidades más consultadas.

Ejemplo:

```text
Paciente con 14 eventos clínicos desde enero de 2026: 8 consultas médicas, 3 laboratorios, 2 informes de estudios y 1 internación. Último evento registrado el 12/06/2026 en clínica médica. Presenta diagnósticos recientes registrados y actividad frecuente en cardiología. Revisar última evolución, resultados de laboratorio alterados y antecedentes de internación.
```

### 10.2 Versión 2: resumen asistido por IA

Etapa avanzada.

Servicios posibles:

- Amazon Bedrock.
- Amazon Comprehend Medical.
- Amazon HealthLake.

La IA deberá usarse con datos minimizados, anonimizados y con trazabilidad del contenido fuente.

## 11. Dashboards previstos

### 11.1 Overview asistencial

Indicadores:

- total de eventos.
- pacientes únicos.
- consultas por mes.
- top servicios de salud.
- top unidades.
- top especialidades.

### 11.2 Pacientes hiperfrecuentadores

Indicadores:

- top pacientes por cantidad de eventos.
- evolución temporal por paciente.
- servicios usados.
- diagnósticos frecuentes.
- recurrencia de atención.

### 11.3 Laboratorio

Indicadores:

- cantidad de estudios.
- resultados alterados.
- determinaciones más frecuentes.
- pacientes con resultados críticos.
- evolución temporal.

### 11.4 Internaciones

Indicadores:

- cantidad de internaciones.
- días de estadía.
- diagnósticos de egreso.
- servicios con más internaciones.
- reingresos, si la información lo permite.

### 11.5 Calidad de datos clínicos

Indicadores:

- eventos sin diagnóstico.
- eventos sin evolución.
- eventos sin especialidad.
- eventos sin médico.
- eventos anulados.
- informes sin texto.
- laboratorios sin rango de referencia.

### 11.6 Vista 360 del paciente

Indicadores:

- timeline clínico.
- últimas consultas.
- últimos laboratorios.
- últimos estudios.
- internaciones.
- resumen clínico.

## 12. Stack tecnológico

### 12.1 Cloud AWS

Servicios principales:

- Amazon S3.
- AWS IAM.
- AWS KMS.
- AWS Secrets Manager.
- AWS Glue Data Catalog.
- Amazon Athena.
- Amazon MWAA.
- AWS Glue Jobs.
- Amazon Redshift Serverless.
- Amazon QuickSight.
- Amazon CloudWatch.
- AWS CloudTrail.
- AWS Lake Formation.
- Amazon Bedrock, etapa avanzada.

Servicios opcionales:

- Amazon ECR.
- Amazon ECS.
- AWS Lambda.
- AWS DMS.
- Amazon SNS.
- AWS Budgets.

### 12.2 Herramientas externas

- GitHub.
- GitHub Actions.
- Terraform.
- Docker.
- Python.
- SQL.
- PySpark.
- dbt.
- pytest.
- ruff.
- sqlfluff.
- tflint.
- Checkov.
- pre-commit.

## 13. Arquitectura objetivo

```text
PostgreSQL consultas
SQL Server laboratorio
SQL Server informes
Internaciones
        |
        v
Airflow / Amazon MWAA
        |
        v
Amazon S3 Raw Zone
        |
        v
Glue Data Catalog + Athena
        |
        v
Silver transformations
        |
        v
Gold patient timeline
        |
        +----------------------+
        |                      |
        v                      v
Redshift Serverless      Patient Summary Engine
        |                      |
        v                      v
QuickSight Dashboards    Medical Summary Table/API
```

## 14. Arquitectura local con Docker

Docker se usará para desarrollo local reproducible.

Servicios previstos:

```text
postgres_airflow
airflow-webserver
airflow-scheduler
postgres_source
sqlserver_source
minio
dbt
app
```

### 14.1 Uso de cada servicio

| Servicio | Uso |
|---|---|
| postgres_airflow | Base de metadata de Airflow local |
| airflow-webserver | UI local de Airflow |
| airflow-scheduler | Scheduler local de DAGs |
| postgres_source | Fuente demo PostgreSQL |
| sqlserver_source | Fuente demo SQL Server |
| minio | Simulación local de S3 |
| dbt | Ejecución local de modelos y tests |
| app | Futuro motor/API de resumen clínico |

### 14.2 Flujo local

```text
PostgreSQL demo       SQL Server demo
      |                     |
      v                     v
        Airflow local
             |
             v
        MinIO / S3
             |
             v
        dbt / Python
             |
             v
        gold_patient_timeline
             |
             v
        resumen médico
```

## 15. GitHub y CI/CD

GitHub se usará para:

- versionado de código.
- documentación.
- pull requests.
- validaciones automáticas.
- despliegue de infraestructura.
- despliegue de DAGs.

### 15.1 Estrategia de ramas

```text
main
develop
feature/<nombre-feature>
```

Ejemplos:

```text
feature/terraform-s3-lake
feature/airflow-postgres-extract
feature/dbt-patient-timeline
feature/quicksight-dashboard
feature/summary-engine
```

### 15.2 Workflows previstos

```text
.github/workflows/python-check.yml
.github/workflows/terraform-check.yml
.github/workflows/terraform-deploy.yml
.github/workflows/sql-dbt-check.yml
.github/workflows/deploy-airflow-dags.yml
.github/workflows/docker-check.yml
```

### 15.3 Validaciones previstas

Python:

```text
ruff
pytest
```

Terraform:

```text
terraform fmt
terraform validate
tflint
checkov
```

SQL/dbt:

```text
sqlfluff lint
dbt compile
dbt test
```

Docker:

```text
docker build
docker compose config
```

## 16. Infraestructura como código

Terraform se usará para crear infraestructura AWS.

Recursos previstos:

- buckets S3.
- roles IAM.
- políticas IAM.
- claves KMS.
- Glue Catalog.
- Athena workgroups.
- MWAA environment.
- Redshift Serverless.
- Secrets Manager.
- CloudWatch logs.
- Lake Formation.

Estructura sugerida:

```text
terraform/
├── environments/
│   ├── dev/
│   └── prod/
└── modules/
    ├── s3/
    ├── iam/
    ├── kms/
    ├── glue/
    ├── athena/
    ├── mwaa/
    ├── redshift/
    ├── secrets_manager/
    └── cloudwatch/
```

## 17. Estructura del repositorio

```text
healthcare360/
├── .github/
│   └── workflows/
│       ├── terraform-check.yml
│       ├── terraform-deploy.yml
│       ├── python-check.yml
│       ├── sql-dbt-check.yml
│       ├── docker-check.yml
│       └── deploy-airflow-dags.yml
│
├── dags/
│   ├── extract_postgres_consultas.py
│   ├── extract_sqlserver_labs.py
│   ├── extract_sqlserver_reports.py
│   ├── extract_hospitalizations.py
│   └── build_patient_timeline.py
│
├── terraform/
│   ├── environments/
│   │   ├── dev/
│   │   └── prod/
│   └── modules/
│       ├── s3/
│       ├── iam/
│       ├── kms/
│       ├── glue/
│       ├── athena/
│       ├── mwaa/
│       ├── redshift/
│       ├── secrets_manager/
│       └── cloudwatch/
│
├── sql/
│   ├── sources/
│   │   ├── postgres_consultas_raw.sql
│   │   ├── sqlserver_labs_raw.sql
│   │   ├── sqlserver_reports_raw.sql
│   │   └── hospitalizations_raw.sql
│   ├── profiling/
│   └── quality_checks/
│
├── dbt/
│   ├── models/
│   │   ├── bronze/
│   │   ├── silver/
│   │   └── gold/
│   ├── tests/
│   └── dbt_project.yml
│
├── src/
│   ├── extractors/
│   ├── transformers/
│   ├── quality/
│   └── summary_engine/
│
├── tests/
│   ├── unit/
│   └── integration/
│
├── docs/
│   ├── architecture.md
│   ├── data_sources.md
│   ├── data_model.md
│   ├── security.md
│   ├── cicd.md
│   ├── docker.md
│   └── dashboards.md
│
├── data_contracts/
│   ├── consultas.yml
│   ├── laboratorio.yml
│   ├── informes.yml
│   └── internaciones.yml
│
├── docker/
│   ├── airflow/
│   │   ├── Dockerfile
│   │   └── requirements.txt
│   ├── dbt/
│   │   ├── Dockerfile
│   │   └── profiles.yml
│   ├── app/
│   │   └── Dockerfile
│   └── sqlserver/
│       └── init/
│
├── scripts/
│   ├── bootstrap_aws.sh
│   ├── upload_sample_data.py
│   └── anonymize_sample.py
│
├── docker-compose.yml
├── .env.example
├── .pre-commit-config.yaml
├── .gitignore
├── README.md
├── Makefile
└── requirements.txt
```

## 18. Roadmap de aprendizaje

### Módulo 0: Producto y arquitectura

Entregables:

- definición del producto.
- alcance del MVP.
- arquitectura inicial.
- documentación base.

### Módulo 1: GitHub y estructura del repo

Entregables:

- repositorio creado.
- ramas iniciales.
- README inicial.
- estructura de carpetas.

### Módulo 2: Docker local

Entregables:

- docker-compose inicial.
- Airflow local.
- PostgreSQL demo.
- SQL Server demo.
- MinIO.

### Módulo 3: SQL profiling de fuentes clínicas

Entregables:

- queries de extracción.
- análisis de nulos.
- conteos por fuente.
- diccionario de datos.

### Módulo 4: AWS fundamentals

Entregables:

- configuración AWS CLI.
- IAM básico.
- S3 inicial.
- KMS.
- CloudWatch.

### Módulo 5: Terraform base

Entregables:

- módulos Terraform.
- ambiente dev.
- backend remoto.
- validación automática.

### Módulo 6: GitHub Actions CI/CD

Entregables:

- workflows de Python.
- workflows de Terraform.
- workflows de Docker.
- workflows de SQL/dbt.

### Módulo 7: S3 data lake

Entregables:

- raw zone.
- bronze zone.
- silver zone.
- gold zone.
- convenciones de particionado.

### Módulo 8: Airflow local

Entregables:

- DAG de extracción PostgreSQL.
- DAG de extracción SQL Server.
- DAG de validación.
- DAG de transformación.

### Módulo 9: Amazon MWAA

Entregables:

- entorno MWAA.
- bucket de DAGs.
- logs en CloudWatch.
- deploy automático de DAGs.

### Módulo 10: Glue Catalog + Athena

Entregables:

- bases Glue.
- tablas externas.
- particiones.
- consultas Athena.

### Módulo 11: dbt / PySpark / Glue Jobs

Entregables:

- modelos bronze.
- modelos silver.
- modelos gold.
- tests de datos.

### Módulo 12: Redshift Serverless

Entregables:

- modelo dimensional.
- tablas fact y dim.
- carga desde S3.
- queries optimizadas.

### Módulo 13: QuickSight

Entregables:

- dashboard ejecutivo.
- dashboard clínico.
- dashboard de calidad de datos.
- vista paciente 360.

### Módulo 14: Patient timeline

Entregables:

- tabla unificada de eventos clínicos.
- clasificación de eventos.
- vista longitudinal por paciente.

### Módulo 15: Patient summary engine

Entregables:

- resumen clínico determinístico.
- reglas de negocio.
- tabla `gold_patient_summary`.

### Módulo 16: Observabilidad, seguridad y costos

Entregables:

- CloudWatch logs.
- CloudTrail.
- alertas.
- AWS Budgets.
- documentación de seguridad.

### Módulo 17: ECR/ECS/Lambda opcional

Entregables:

- imagen Docker publicada en ECR.
- servicio o job opcional.
- API opcional de resumen clínico.

### Módulo 18: Presentación final vendible

Entregables:

- README profesional.
- diagramas.
- screenshots.
- explicación de arquitectura.
- demo.
- documentación técnica y funcional.

## 19. MVP inicial

El MVP no intentará cubrir todo desde el primer día.

Alcance inicial:

- muestra de 100 pacientes con más consultas.
- extracción desde PostgreSQL.
- estructura de repositorio.
- Docker local.
- primer DAG de Airflow.
- almacenamiento raw en MinIO o S3.
- primera tabla `gold_patient_timeline` solo con consultas.
- primer resumen médico determinístico.
- dashboard inicial de consultas.

Luego se incorporarán:

- laboratorio.
- informes.
- internaciones.
- AWS completo.
- CI/CD completo.
- QuickSight.
- Redshift.
- Bedrock.

## 20. Consideraciones de seguridad y privacidad

El proyecto trabaja con datos clínicos, por lo tanto deben aplicarse buenas prácticas desde el inicio.

Principios:

- no exponer datos reales en GitHub.
- no subir documentos, identificadores ni nombres reales.
- usar datos anonimizados o seudonimizados.
- cifrar datos en S3 con KMS.
- usar Secrets Manager para credenciales.
- controlar accesos con IAM.
- auditar accesos con CloudTrail.
- monitorear logs con CloudWatch.
- separar ambientes dev/prod.
- aplicar mínimo privilegio.
- documentar riesgos y mitigaciones.

## 21. Próximos pasos inmediatos

Orden recomendado:

1. Crear el repositorio `healthcare360`.
2. Crear la estructura base de carpetas.
3. Crear `README.md` inicial.
4. Crear `.gitignore`.
5. Crear `.env.example`.
6. Crear `docker-compose.yml` mínimo.
7. Crear workflow `python-check.yml`.
8. Crear workflow `terraform-check.yml`.
9. Agregar primera query raw de PostgreSQL.
10. Crear documentación de fuentes en `docs/data_sources.md`.

## 22. Decisiones iniciales adoptadas

| Decisión | Valor |
|---|---|
| Arquitectura | AWS data lakehouse |
| Orquestación | Airflow local + Amazon MWAA |
| Storage | S3 + Parquet |
| Desarrollo local | Docker + docker-compose |
| CI/CD | GitHub Actions |
| Infraestructura | Terraform |
| Catálogo | Glue Data Catalog |
| Query engine | Athena |
| Warehouse | Redshift Serverless |
| BI | QuickSight |
| Resumen médico v1 | Reglas determinísticas |
| Resumen médico v2 | Amazon Bedrock |
| Entidad central | patientid |
| Granularidad principal | una fila por evento clínico |
| Seguridad | anonimización, IAM, KMS, Secrets Manager |

## 23. Estado actual del proyecto

Estado: documentación inicial y diseño conceptual.

Aún falta relevar:

- tablas y campos de laboratorio.
- tablas y campos de informes de estudios.
- tablas y campos de internaciones.
- estrategia de matching contra `patientid`.
- ambiente AWS objetivo.
- herramienta final de BI si se decide usar QuickSight o alternativa externa.

## 24. Resultado esperado final

Al finalizar, el proyecto deberá demostrar capacidad para:

- diseñar una arquitectura cloud de datos.
- integrar fuentes heterogéneas PostgreSQL y SQL Server.
- construir un data lake en AWS.
- crear pipelines orquestados.
- aplicar infraestructura como código.
- implementar CI/CD.
- usar contenedores para desarrollo reproducible.
- modelar datos clínicos.
- generar dashboards.
- producir un resumen clínico útil para médicos.
- documentar una solución vendible y profesional.
