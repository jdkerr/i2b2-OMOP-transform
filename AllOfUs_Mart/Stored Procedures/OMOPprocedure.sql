CREATE OR ALTER procedure [dbo].[OMOPprocedure] as

begin

---------------------------------------
-- Copied and tweaked from condition_ocurrence procedure 'OMOPDiagnosis'
---------------------------------------

---------------------- Old PCORI Columns----------------------------------------------------------
--				patid,			encounterid,	enc_type, admit_date, providerid, px, px_type, px_source,px_date) 
---------------------------------------------------------------------------------------------------
insert into procedure_occurrence( person_id,  
								  procedure_concept_id, 
								  procedure_date, 
								  procedure_type_concept_id, 
								  modifier_concept_id, 
								  quantity, 
								  provider_id, 
								  visit_occurrence_id, 
								  procedure_source_value, 
								  procedure_source_concept_id, 
								  procedure_datetime) 
---------------------- Old PCORI values ----------------------------------------------------------------
--enc.encounterid, fact.patient_num, 	enc.enc_type, enc.admit_date, 
--		enc.providerid, substring(pr.pcori_basecode,charindex(':',pr.pcori_basecode)+1,11) px, substring(pr.c_fullname,18,2) pxtype, 'NI' px_source,fact.start_date
--------------------------------------------------------------------------------------------------------------------------
-- procedure_occurance_id ----------> set to identity column (not shown here)----------------------> Done
-- person_id -----------------------> patient_num unique identifier for the patient in i2b2--------> Done
-- procedure_concept_id ------------> i2o_mapping concept_id---------------------------------------> Done
-- procedure_date ------------------> encounter visit_start_date ----------------------------------> Done
-- procedure_type_concept_id -------> 44786630 (primary), 44786631 (secondary), 0 (unknown), how do we know the difference??????
-- modifier_concept_id -------------> (Set to 0 for Data Sprint 2)
-- quantity ------------------------>  Quantity of procedures done in this visit????? Count of procedures per patient/visit??????
-- provider_id ---------------------> (Set to 0 for Data Sprint 2)
-- visit_occurence_id --------------> observation_fact.encounter_num i2b2 id for the encounter (visit)-> Done
-- procedure_source_value ----------> PCORI base code from ontology -------------------------------> Done
-- procuedure_source_concept_id ----> OMOP source code from ontology ------------------------------> Done
-- qualifier_source_value ----------> The source code for the qualifier as it appears in the source data. What is this????????????? REMOVED IN CDM 5.4
select  distinct fact.patient_num, 
		isnull(prc.mapped_id, '0'), 
		fact.start_date, 
		0, 
		0, 
		null, 
		provider.provider_id, 
		fact.encounter_num, 
		prc.PCORI_BASECODE, 
		prc.concept_id, 
		fact.start_date
from i2b2fact fact
---------------------------------------------------------
-- For every procedure there must be a corresponding visit - added this back bc otherwise not constrained to patientlist
-----------------------------------------------------------
 inner join visit_occurrence enc on enc.person_id = fact.patient_num and enc.visit_occurrence_id = fact.encounter_Num 
/* inner join PCORNET_PROC pproc on pproc.c_basecode = fact.concept_cd
 inner join i2o_mapping omap on pproc.omop_sourcecode=omap.omop_sourcecode and omap.domain_id='Procedure'*/
 inner join concept_map_px_px prc on prc.c_basecode = fact.concept_cd and (prc.mapped_domain='Procedure' or prc.domain_id='Procedure')
 left outer join provider on fact.provider_id = provider.provider_source_value --provider support added MJ 6/16/18
-----------------------------------------------------------
-- look for observation facts that are procedures
-- Q: Which procedures are primary and which are secondary and which are unknown
---------- For the moment setting everything unknown
-----------------------------------------------------------

--where c_fullname like '\PCORI\PROCEDURE\%' 
--and omop_targettable='PROCEDURE_OCCURRENCE' -- this column was added 3/27/18

end
