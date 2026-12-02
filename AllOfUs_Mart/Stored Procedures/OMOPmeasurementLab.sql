CREATE OR ALTER procedure [dbo].[OMOPmeasurementLab] as
--------------------------------------------------------------------
-- DESCRIPTION: Inserts observation_facts that have loinc codes into measurment table
-- Parameters: None
-- Notes: None
--------------------------------------------------------------------
DECLARE @START_TIME DATETIME;
DECLARE @END_TIME DATETIME;

begin

SET @START_TIME = GETDATE();
-- Build Modifiers
--exec build_modifiers lab

INSERT INTO dbo.[measurement]
     ([person_id]
      ,[visit_occurrence_id]
      ,[measurement_source_value]
      ,[measurement_date]
      ,[measurement_datetime]
      ,[value_as_concept_id]
      ,[value_as_number]
      ,[unit_source_value]
      ,[range_low]
      ,[range_high]
      ,[value_source_value]
      ,[unit_concept_id]
      ,[measurement_concept_id]
      ,[measurement_source_concept_id]
      ,[measurement_type_concept_id]
      ,[provider_id]
      ,[operator_concept_id])

SELECT
M.patient_num person_id,
M.encounter_num visit_occurrence_id,
isnull(lab.i_stdcode, '') measurement_source_value,
Cast(m.start_date as DATE) measurement_date,   
cast(m.start_Date as datetime) measurement_datetime,
--Sets value as concept in following order
--     TVal matches concept name straight up
--     TVal matches local concept map
--     NVal for 3 covid antibody/antigens are low < 1
--     NVal for 3 covid antibody/antigens are hight > 1
case when m.valtype_cd = 'T' then
			case when m.TVAL_CHAR like '%CANCELED%' OR m.TVAL_CHAR like '%CANCELLED%' OR m.TVAL_CHAR like '%CREDITED%' then '45878602'
				 when  m.TVAL_CHAR like '%UNSATISFACTORY%' then '46237613'
				 else isnull(concept.concept_id, local_concept_map.standard_concept_id)
		     end
	when (m.valtype_cd = 'N' and omap.concept_id in ('706178', '706177', '586522') and m.NVAL_NUM <= 1.0) then '45880296'
	when (m.valtype_cd = 'N' and omap.concept_id in ('706178', '706177', '586522') and m.NVAL_NUM > 1.0) then '45877985'
	else null end value_as_concept_id,
CASE WHEN m.ValType_Cd='N' THEN m.NVAL_NUM ELSE null END value_as_number,
-- NOTE: Units are pulled from PHS Ontology first (extracted from XML) , if not present then it falls back to units_cd on the observation fact
isnull(isnull(lab.i_unit, m.Units_CD),'') unit_source_value, 

-- TODO: Need to get normal ranges working again
--nullif(lab.NORM_RANGE_LOW,'') range_low,
--nullif(lab.NORM_RANGE_HIGH,'') range_high,
null range_low, null range_high,

CASE WHEN m.ValType_Cd='T' THEN substring(m.TVal_Char,1,50) ELSE substring(cast(m.NVal_Num as varchar),1,50) END value_source_value,
-- NOTE: Units are pulled from PHS Ontology first (extracted from XML) , if not present then it falls back to units_cd on the observation fact
isnull(isnull(u2.concept_id, u.concept_id), '0') unit_concept_id, 
isnull(omap.concept_id, '0') measurement_concept_id, 
isnull(omap.source_id, '0') measurement_source_concept_id, 
'44818702'
, isnull(p.provider_id, enc.provider_id)
, '0'

FROM i2b2fact M  
inner join visit_occurrence enc on enc.person_id = m.patient_num and enc.visit_occurrence_id = m.encounter_Num -- Constraint to selected encounters
inner join (select distinct i_stdcode,c_basecode, i_unit from i2o_ontology_lab where i_stddomain='LOINC') lab on lab.c_basecode  = M.concept_cd
inner join i2o_mapping omap on lab.i_stdcode=omap.source_code and omap.source_vocabulary_id='LOINC' and omap.domain_id='Measurement'
-- NOTE: Both m.units_cd (original observation fact unit value) and m.i_unit (extract unit value from PHS XML) are mapped to UCUM standard concepts
left outer join i2o_unitsmap u on u.units_name=m.units_cd
left outer join i2o_unitsmap u2 on u2.units_name=lab.i_unit
left outer join provider p on m.provider_id = p.provider_source_value --provider support
left outer join local_concept_map on m.tval_char = local_concept_map.local_concept_name and local_concept_map.standard_vocabulary_id = 'LOINC'
left outer join concept on m.tval_char = concept.concept_name and concept.domain_id = 'Meas Value' and concept.standard_concept = 'S' and concept.vocabulary_id = 'LOINC'


--LEFT OUTER JOIN
--temp_mod_priority p
--ON  M.patient_num=p.patient_num
--and M.encounter_num=p.encounter_num
--and M.provider_id=p.provider_id
--and M.concept_cd=p.concept_Cd
--and M.start_date=p.start_Date
--and M.instance_num = p.instance_num
 
--LEFT OUTER JOIN
--temp_mod_result_loc l
--ON  M.patient_num=l.patient_num
--and M.encounter_num=l.encounter_num
--and M.provider_id=l.provider_id
--and M.concept_cd=l.concept_Cd
--and M.start_date=l.start_Date
--and M.instance_num = l.instance_num
 
WHERE  m.MODIFIER_CD='@';

SET @END_TIME = GETDATE();
PRINT 'OMOPMEASUREMENT_LAB EXECUTION TIME: ' +  CAST(datediff(s, @start_time, @end_time) as nvarchar(50));


END

