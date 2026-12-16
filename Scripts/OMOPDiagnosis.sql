GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Diagnosis - by Jeff Klann and Matthew Joss and Aaron Abend
-- v2 5/18 - now builds concept map on the fly and inserts into all 4 target tables
-- 5/19 - now uses concept map built in consolidated proc omopbuildmapping
----------------------------------------------------------------------------------------------------------------------------------------
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPdiagnosis') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPdiagnosis
go

create procedure [dbo].[OMOPdiagnosis] as
declare @sqltext nvarchar(4000)
begin

-- Optimized to use temp tables, not views. 
select  patient_num, encounter_num, factline.provider_id, concept_cd, start_date, dxsource.pcori_basecode dxsource, dxsource.c_fullname
into #sourcefact
from i2b2fact factline
--inner join visit_occurrence enc on enc.person_id = factline.patient_num and enc.visit_occurrence_id = factline.encounter_Num
inner join pcornet_diag dxsource on factline.modifier_cd =dxsource.c_basecode  
where dxsource.c_fullname like '\PCORI_MOD\CONDITION_OR_DX\%'

select  patient_num, encounter_num, factline.provider_id, concept_cd, start_date, dxsource.pcori_basecode pdxsource,dxsource.c_fullname 
into #pdxfact from i2b2fact factline 
--inner join visit_occurrence enc on enc.person_id = factline.patient_num and enc.visit_occurrence_id = factline.encounter_Num 
inner join pcornet_diag dxsource on factline.modifier_cd =dxsource.c_basecode  
and dxsource.c_fullname like '\PCORI_MOD\PDX\%'

insert into condition_occurrence with (tablock) (person_id, visit_occurrence_id, condition_start_date, provider_id, condition_concept_id, condition_type_concept_id, condition_end_date, condition_source_value, condition_source_concept_id, condition_start_datetime) --pmndiagnosis (patid,encounterid, X enc_type, admit_date, providerid, dx, dx_type, dx_source, pdx)
select distinct factline.patient_num, factline.encounter_num encounterid, convert(date,factline.start_date), isnull(p.provider_id, enc.provider_id), 
case diag.mapped_domain when 'Condition' then diag.mapped_id else '0' END, -- insufficient, sometimes target domains are non-null and non-condition: isnull(diag.mapped_id, '0'), 
CASE WHEN (sf.c_fullname like '\PCORI_MOD\CONDITION_OR_DX\DX_SOURCE\%' or sf.c_fullname is null) THEN 
    CASE WHEN pf.pdxsource = 'P' THEN 44786627 WHEN pf.pdxsource= 'S' THEN 44786629 ELSE '0' END 
    ELSE 38000245 END, 
end_date, pcori_basecode, diag.concept_id, factline.start_date
from i2b2fact factline
inner join visit_occurrence enc on enc.person_id = factline.patient_num and enc.visit_occurrence_id = factline.encounter_Num -- encounters limit amount of output
    left outer join provider p on factline.provider_id = p.provider_source_value
left outer join #sourcefact sf
on	factline.patient_num=sf.patient_num
and factline.encounter_num=sf.encounter_num
and factline.provider_id=sf.provider_id 
and factline.concept_cd=sf.concept_Cd
and factline.start_date=sf.start_Date 
left outer join #pdxfact pf
on	factline.patient_num=pf.patient_num
and factline.encounter_num=pf.encounter_num
and factline.provider_id=pf.provider_id 
and factline.concept_cd=pf.concept_cd
and factline.start_date=pf.start_Date 
inner join concept_map_dx_dx diag on diag.c_basecode = factline.concept_cd and (diag.mapped_domain='Condition' or diag.domain_id='Condition')
-- Note: old I9inI10 exclusion logic now above in concept_map code

-- Next, update observation table ---
insert into observation with(tablock) (person_id,observation_concept_id,observation_date, observation_datetime, observation_type_concept_id,provider_id,observation_source_value,observation_source_concept_id,visit_occurrence_id)
select  distinct fact.patient_num, case diag.mapped_domain when 'Observation' then diag.mapped_id else '0' END, fact.start_date, fact.start_date, 38000280 -- observation recorded from EHR
, isnull(p.provider_id, enc.provider_id), diag.PCORI_BASECODE, diag.concept_id, fact.encounter_num from i2b2fact fact 
inner join visit_occurrence enc on enc.person_id = fact.patient_num and enc.visit_occurrence_id = fact.encounter_Num -- encounters limit amount of output
inner join concept_map_dx_obs diag on diag.c_basecode = fact.concept_cd
left outer join provider p on fact.provider_id = p.provider_source_value

-- Next, update measurement table ---
INSERT INTO [dbo].[measurement] with(tablock) ([person_id], [measurement_concept_id], [measurement_date], [measurement_datetime], [measurement_type_concept_id], [provider_id], [visit_occurrence_id], [measurement_source_value], [measurement_source_concept_id]) 
select  distinct fact.patient_num, case diag.mapped_domain when 'Measurement' then diag.mapped_id else '0' END, fact.start_date, fact.start_date, 45754907 -- derived value. Other option is 5001, test ordered through EHR 
, isnull(p.provider_id, enc.provider_id), fact.encounter_num, diag.PCORI_BASECODE, diag.concept_id from i2b2fact fact
inner join visit_occurrence enc on enc.person_id = fact.patient_num and enc.visit_occurrence_id = fact.encounter_Num -- encounters limit amount of output
inner join concept_map_dx_meas diag on diag.c_basecode = fact.concept_cd
left outer join provider p on fact.provider_id = p.provider_source_value

-- Next, update procedure table ---
insert into procedure_occurrence with(tablock)( person_id,  procedure_concept_id, procedure_date, procedure_type_concept_id, modifier_concept_id, quantity, provider_id, visit_occurrence_id, procedure_source_value, procedure_source_concept_id, modifier_source_value, procedure_datetime) 
select  distinct fact.patient_num, case diag.mapped_domain when 'Procedure' then diag.mapped_id else '0' END, fact.start_date, 44786630 /*primary*/, 0, null, isnull(p.provider_id, enc.provider_id), fact.encounter_num, diag.PCORI_BASECODE, diag.concept_id, null, fact.start_date
from i2b2fact fact inner join concept_map_dx_proc diag on diag.c_basecode = fact.concept_cd
inner join visit_occurrence enc on enc.person_id = fact.patient_num and enc.visit_occurrence_id = fact.encounter_Num -- encounters limit amount of output
left outer join provider p on fact.provider_id = p.provider_source_value

end
go