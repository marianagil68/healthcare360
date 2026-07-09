/*
Proyecto: healthcare360
Archivo: postgres_consultas_pacientes_top100_raw.sql
Fuente: PostgreSQL
Dominio: Consultas médicas / eventos de salud
Descripción:
    Extrae eventos clínicos desde hdata.healthevents para una muestra
    de los 100 pacientes con más consultas desde 2026-01-01.

Destino esperado:
    raw/postgres/consultas/

Notas:
    Esta query se usa como extracción raw inicial para el MVP.
    No debe contener datos sensibles exportados al repositorio.

Fecha creación: 2026-07-09
*/

WITH pac AS (
    SELECT
        he.patientid,
        COUNT(*) AS consultas
    FROM hdata.healthevents he
    WHERE he.eventdate >= '2026-05-01'
    GROUP BY he.patientid
    ORDER BY consultas DESC
    LIMIT 100
)
SELECT
    he.healtheventid, he.eventdate, he.healthserviceid
	, he.patientid, pt.identifier
	, hs.name as healthservicename, he.registrationdate
	, he.registrationuserid, he.description, he.attentioncode
	, he.reasonwithoutcode, he.unitid, un.name as unitname
	, me.ocurrenceplaceid, me.healthserviceproviderid 
	, me.healthserviceproviderspecialityid, me.healthserviceproviderresourceid
	, me.absent, me.attentionplacedetailid, me.isvoid
	, apd.id, apd.attentionplaceid, apd.departmentspecializationid
	, apd.delegacionsqlid, ds.specializationid, sp.name as specializationname
	, p.personid medicopersonid, p.fullname as medico
	, p2.personid as usuariopersonid, p2.fullname as usuario
	, me.healtheventdetail, me.diagnosis, me.evolution
FROM hdata.healthevents he 
LEFT JOIN medicalencounters.medicalencounters me
	ON me.healtheventid = he.healtheventid
INNER JOIN hdata.healthservices hs
	ON he.healthserviceid = hs.healthserviceid
INNER JOIN bdata.units un
	ON he.unitid = un.unitid
INNER JOIN hdata.patients pt
	ON he.patientid = pt.patientid
-- Si viene de consulta médicoa
left join hdata.attentionplacedetails apd on me.attentionplacedetailid = apd.id
left join hdata.attentionplaces ap on apd.attentionplaceid = ap.id
left join hdata.departmentspecializations ds on apd.departmentspecializationid = ds.departmentspecializationid
left join hdata.specializations sp on ds.specializationid = sp.subactivityid
left join bdata.personextensions pe on ap.providerid = pe.personextensionid
left join bdata.people p on pe.personid = p.personid
-- Si viene de prescripción
left join core.users u on he.registrationuserid = u.userid
left join bdata.peoplebyusers pu ON pu.userid = u.userid
and pu.personextensiontypeid = -1780702460
left join bdata.people as p2 on pu.personid = p2.personid
INNER JOIN pac
    ON he.patientid = pac.patientid
WHERE he.eventdate >= '2026-01-01';
