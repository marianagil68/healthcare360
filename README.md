# healthcare360

Plataforma de ingeniería de datos en salud para analítica 360 de pacientes en AWS.

## Descripción

healthcare360 es un proyecto de ingeniería de datos orientado a integrar información clínica proveniente de múltiples sistemas de salud en una arquitectura tipo data lakehouse sobre AWS.

El objetivo es consolidar consultas médicas, resultados de laboratorio, informes de estudios e internaciones en una línea de tiempo única por paciente. A partir de esa información, el proyecto busca construir tableros analíticos y generar resúmenes clínicos breves para asistir al médico durante la atención.

## Objetivos principales

- Construir un data lakehouse de salud sobre AWS.
- Integrar fuentes clínicas desde PostgreSQL y SQL Server.
- Orquestar pipelines de datos con Apache Airflow / Amazon MWAA.
- Gestionar infraestructura como código con Terraform.
- Usar Docker para desarrollo local reproducible.
- Implementar CI/CD con GitHub Actions.
- Crear modelos analíticos para una vista 360 del paciente.
- Desarrollar tableros para análisis operativo y clínico.
- Generar resúmenes breves de pacientes para médicos.
- Aplicar buenas prácticas de seguridad, privacidad y gobierno de datos.

## Fuentes de datos previstas

- Consultas médicas desde PostgreSQL.
- Resultados de laboratorio desde SQL Server.
- Informes de estudios desde SQL Server.
- Datos de internaciones.
- Otras fuentes clínicas que puedan incorporarse en futuras etapas.

## Arquitectura general

El proyecto utilizará una arquitectura basada en capas:

```text
Fuentes clínicas
        |
        v
Extracción y orquestación con Airflow
        |
        v
Amazon S3 - Raw / Bronze / Silver / Gold
        |
        v
Glue Data Catalog + Athena
        |
        v
Modelos analíticos / Redshift Serverless
        |
        v
QuickSight / Resumen clínico por paciente
```

## Capas del data lake

### Raw

Zona de datos crudos. Contiene extracciones casi textuales desde los sistemas origen.

Ejemplos:

```text
raw/postgres/consultas/
raw/sqlserver/laboratorio/
raw/sqlserver/informes/
raw/internaciones/
```

### Bronze

Zona de datos estandarizados técnicamente, con nombres de columnas normalizados, tipos de datos corregidos y metadatos de extracción.

### Silver

Zona de datos limpios y modelados por dominio clínico.

Ejemplos:

```text
silver_consultas
silver_laboratorio
silver_informes_estudios
silver_internaciones
silver_pacientes
silver_profesionales
```

### Gold

Zona de datos listos para consumo analítico y de producto.

Ejemplos:

```text
gold_patient_timeline
gold_patient_summary
gold_dashboard_activity
gold_dashboard_data_quality
gold_high_frequency_patients
```

## Entidad central del proyecto

La entidad central del proyecto es el paciente.

La tabla principal esperada será una línea de tiempo clínica unificada:

```text
gold_patient_timeline
```

Esta tabla buscará integrar eventos clínicos provenientes de distintas fuentes:

- consultas médicas;
- laboratorios;
- informes de estudios;
- internaciones;
- otros eventos clínicos relevantes.

Ejemplo conceptual:

| patientid | event_date | event_type | source_system | title | detail |
|---|---:|---|---|---|---|
| 123 | 2026-01-10 | medical_encounter | postgres | Consulta cardiología | Evolución clínica |
| 123 | 2026-01-15 | lab_result | sqlserver | Hemograma | Resultado de laboratorio |
| 123 | 2026-01-20 | study_report | sqlserver | Ecografía abdominal | Informe del estudio |
| 123 | 2026-02-03 | hospitalization | internaciones | Internación clínica | Diagnóstico de egreso |

## Resumen clínico por paciente

Uno de los entregables principales será una tabla o servicio de resumen clínico por paciente.

La primera versión del resumen será determinística y trazable, generada a partir de reglas de negocio y datos estructurados.

Ejemplo:

```text
Paciente con múltiples eventos clínicos recientes.
Registra consultas en clínica médica y cardiología, laboratorios recientes e internación previa.
Se recomienda revisar la última evolución médica, los diagnósticos registrados y los últimos resultados alterados.
```

En una etapa avanzada se evaluará incorporar IA generativa mediante Amazon Bedrock, manteniendo criterios de seguridad, privacidad, trazabilidad y minimización de datos.

## Dashboards previstos

El proyecto incluirá tableros orientados a gestión sanitaria y soporte clínico.

Dashboards iniciales:

1. Overview asistencial.
2. Pacientes hiperfrecuentadores.
3. Calidad de datos clínicos.
4. Actividad por unidad, servicio y especialidad.
5. Laboratorio y resultados relevantes.
6. Internaciones.
7. Vista 360 del paciente.

## Tecnologías principales

### Ingeniería de datos

- SQL
- Python
- Apache Airflow
- dbt
- PySpark

### AWS

- Amazon S3
- AWS IAM
- AWS KMS
- AWS Secrets Manager
- AWS Glue Data Catalog
- Amazon Athena
- Amazon MWAA
- AWS Glue Jobs
- Amazon Redshift Serverless
- Amazon QuickSight
- Amazon CloudWatch
- AWS CloudTrail
- AWS Lake Formation
- Amazon Bedrock, en una etapa avanzada

### DevOps y desarrollo

- Git
- GitHub
- GitHub Actions
- Docker
- Terraform
- Makefile
- pre-commit

## Uso de Docker

Docker se utilizará para crear un entorno local reproducible.

Objetivos:

- Levantar Airflow localmente.
- Simular fuentes PostgreSQL y SQL Server.
- Probar scripts de extracción.
- Ejecutar validaciones y tests.
- Ejecutar dbt localmente.
- Evitar diferencias entre entornos de desarrollo.

Servicios locales previstos:

```text
airflow-webserver
airflow-scheduler
postgres-airflow-metadata
postgres-source-demo
sqlserver-source-demo
minio
dbt-runner
```

## Uso de GitHub Actions

GitHub Actions se utilizará para CI/CD.

Workflows previstos:

- Validación de Python.
- Validación de Terraform.
- Validación de SQL/dbt.
- Build de imágenes Docker.
- Deploy de DAGs a S3 para MWAA.
- Terraform plan y apply controlado.
- Ejecución de tests automáticos.

## Uso de Terraform

Terraform se utilizará para definir y desplegar infraestructura como código.

Recursos previstos:

- Buckets S3.
- Roles IAM.
- Políticas IAM.
- Claves KMS.
- Secrets Manager.
- Glue Data Catalog.
- Athena Workgroups.
- MWAA.
- Redshift Serverless.
- CloudWatch Logs.
- Lake Formation.

## Estructura inicial del repositorio

```text
healthcare360/
├── .github/
│   └── workflows/
├── dags/
├── dbt/
├── docker/
├── docs/
├── sql/
├── src/
├── terraform/
├── tests/
├── data_contracts/
├── docker-compose.yml
├── Makefile
├── README.md
└── requirements.txt
```

## Documentación

La documentación inicial del proyecto se encuentra en:

- [Descripción general del proyecto](docs/descripcion_general.md)

## Seguridad y privacidad

Dado que el proyecto trabaja con datos de salud, la seguridad y la privacidad son requisitos centrales.

Principios:

- Trabajar con datos anonimizados o seudonimizados.
- Evitar exponer identificadores personales innecesarios.
- Usar cifrado en reposo y en tránsito.
- Gestionar secretos fuera del código fuente.
- Aplicar mínimos privilegios con IAM.
- Auditar accesos y ejecuciones.
- Separar datos raw, procesados y de consumo.
- Documentar supuestos y limitaciones.

## Roadmap de aprendizaje

### Módulo 0 - Definición del producto

- Alcance funcional.
- Objetivo de negocio.
- Fuentes de datos.
- Arquitectura conceptual.

### Módulo 1 - GitHub y documentación

- Crear repositorio.
- Crear README.
- Organizar documentación.
- Definir estructura base.

### Módulo 2 - Docker local

- Crear entorno local reproducible.
- Levantar servicios de prueba.
- Preparar Airflow local.

### Módulo 3 - SQL y profiling de datos

- Analizar fuentes clínicas.
- Crear queries raw.
- Medir calidad de datos.
- Documentar contratos de datos.

### Módulo 4 - AWS foundations

- IAM.
- S3.
- KMS.
- AWS CLI.
- CloudWatch.
- CloudTrail.

### Módulo 5 - Terraform

- Crear infraestructura base.
- Versionar módulos.
- Separar ambientes.

### Módulo 6 - CI/CD

- GitHub Actions.
- Validaciones automáticas.
- Deploy controlado.

### Módulo 7 - Data lake

- Raw.
- Bronze.
- Silver.
- Gold.
- Particionamiento.
- Formato Parquet.

### Módulo 8 - Airflow / MWAA

- DAGs de extracción.
- DAGs de transformación.
- Logs y monitoreo.

### Módulo 9 - Glue Catalog y Athena

- Catálogo de tablas.
- Queries serverless.
- Validaciones sobre S3.

### Módulo 10 - Transformaciones

- dbt.
- PySpark.
- Glue Jobs.
- Modelos silver y gold.

### Módulo 11 - Redshift Serverless

- Modelo dimensional.
- Tablas analíticas.
- Consumo para BI.

### Módulo 12 - QuickSight

- Dashboards.
- Métricas.
- Visualizaciones.

### Módulo 13 - Resumen médico

- Línea de tiempo del paciente.
- Resumen determinístico.
- Posible integración con Bedrock.

### Módulo 14 - Observabilidad, seguridad y costos

- Monitoreo.
- Alertas.
- Auditoría.
- Control de costos.

### Módulo 15 - Presentación final

- README profesional.
- Documentación técnica.
- Demo.
- Capturas de dashboards.
- Storytelling del producto.

## Estado del proyecto

Proyecto inicializado.

Fase actual:

```text
Documentación inicial y estructura base del repositorio.
```

## Próximos pasos

1. Crear el repositorio en GitHub.
2. Subir el README y la documentación inicial.
3. Crear la estructura base de carpetas.
4. Agregar `.gitignore`.
5. Agregar configuración básica de Docker.
6. Agregar workflows iniciales de GitHub Actions.
7. Definir contratos de datos para las fuentes clínicas.
8. Crear scripts iniciales de extracción.
9. Preparar infraestructura base en Terraform.
