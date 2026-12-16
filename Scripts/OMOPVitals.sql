GO
----------------------------------------------------------------------------------------------------------------------------------------
------------------------- Vitals ------------------------------------------------ 
-- Written by Jeff Klann, PhD, and Matthew Joss
----------------------------------------------------------------------------------------------------------------------------------------


IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPvital') AND type in (N'P', N'PC'))
DROP PROCEDURE OMOPvital
GO

create procedure [dbo].[OMOPvital] as
begin


INSERT INTO dbo.[measurement]
    ([person_id]--[PATID]
    ,[visit_occurrence_id]--[ENCOUNTERID]
    ,[measurement_source_value]--[LAB_LOINC]
    ,[measurement_date]--[RESULT_DATE]
    ,[measurement_datetime]--[RESULT_TIME]
    ,[value_as_concept_id]--[RESULT_QUAL]
    ,[value_as_number]--[RESULT_NUM]
    ,[unit_source_value]--[RESULT_UNIT]
    ,[value_source_value]--[RAW_RESULT]
    ,[unit_concept_id]
    ,[measurement_concept_id]
    ,[measurement_source_concept_id]
    ,[measurement_type_concept_id]
    ,[provider_id]
    ,[operator_concept_id])

Select distinct m.patient_num, m.encounter_num, substring(vital.i_loinc, 1, 50), 
convert(date, m.start_date) meaure_date,   
M.start_date measure_time,
'0', m.nval_num, substring(m.units_cd, 1, 50), substring(concat (tval_char, nval_num), 1, 50), 
isnull(u.concept_id, '0'), isnull(vital.omop_sourcecode, '0'), isnull(vital.omop_sourcecode, '0'),
'44818701', isnull(p.provider_id, enc.provider_id), '0'
from i2b2fact m
inner join visit_occurrence enc on enc.person_id = m.patient_num and enc.visit_occurrence_id = m.encounter_Num
inner join pcornet_vital vital on vital.c_basecode  = m.concept_cd
left outer join i2o_unitsmap u on u.units_name=m.units_cd
left outer join provider p on m.provider_id = p.provider_source_value --provider support MJ 6/17/18
where vital.c_fullname like '\PCORI\VITAL\%'
and vital.i_loinc is not null 


end
go