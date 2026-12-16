GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Procedure Seconday - by Jeff Klann, adapted from procedure
-- Insert procedures into observation, measurement, drug, dx tables
-- Device not supported - not required by AllOfUs at the moment
-- 5/19 - now uses concept map built in consolidated proc omopbuildmapping
----------------------------------------------------------------------------------------------------------------------------------------
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPprocedure_secondary') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPprocedure_secondary
go

create procedure [dbo].[OMOPprocedure_secondary] as

begin


-- Update observation table ---
-- When mapped domain is not present, use unmapped code if it is CPT4, ICD-10, or HCPCS - these that do not have mappings are standard codes
-- =============================================================================
-- Changed by: Ana Holzbach, 02/23/2024
-- Join with concept table to find only standard concepts
-- =============================================================================
insert into observation with(tablock) 
    (person_id,
    observation_concept_id,
    observation_date, 
    observation_datetime, 
    observation_type_concept_id,
    provider_id,
    observation_source_value,
    observation_source_concept_id,
    visit_occurrence_id)
select distinct 
    fact.patient_num, 
    case prc.mapped_domain 
        when 'Observation' then prc.mapped_id 
        else '0' 
    end, 
    fact.start_date, 
    fact.start_date, 
    38000280, -- observation recorded from EHR
    isnull(p.provider_id, enc.provider_id), 
    prc.PCORI_BASECODE, 
    prc.concept_id, 
    fact.encounter_num 
from i2b2fact fact
inner join visit_occurrence enc on enc.person_id = fact.patient_num and enc.visit_occurrence_id = fact.encounter_Num -- Constraint to selected encounters
inner join concept_map_px_obs prc on prc.c_basecode = fact.concept_cd
left outer join provider p on fact.provider_id = p.provider_source_value 
left outer join concept on prc.concept_id = concept.concept_id
where concept.standard_concept = 'S';

-- Next, update measurement table ---
-- Millions of records (7k codes) get thrown into here - measurements like PTT that we have no value for
INSERT INTO [dbo].[measurement] with(tablock) ([person_id], [measurement_concept_id], [measurement_date], [measurement_datetime], [measurement_type_concept_id], [provider_id], [visit_occurrence_id], [measurement_source_value], [measurement_source_concept_id]) 
select  distinct fact.patient_num, case prc.mapped_domain when 'Measurement' then prc.mapped_id else '0' END, fact.start_date, fact.start_date, 45754907 -- derived value. Other option is 5001, test ordered through EHR 
, isnull(p.provider_id, enc.provider_id), fact.encounter_num, prc.PCORI_BASECODE, prc.concept_id from i2b2fact fact
inner join visit_occurrence enc on enc.person_id = fact.patient_num and enc.visit_occurrence_id = fact.encounter_Num -- Constraint to selected encounters
inner join concept_map_px_meas prc on prc.c_basecode = fact.concept_cd
left outer join provider p on fact.provider_id = p.provider_source_value 

-- Next, update dx table ---
insert into condition_occurrence with (tablock) (person_id, visit_occurrence_id, condition_start_date, provider_id, condition_concept_id, condition_type_concept_id, condition_end_date, condition_source_value, condition_source_concept_id, condition_start_datetime) --pmndiagnosis (patid,encounterid, X enc_type, admit_date, providerid, dx, dx_type, dx_source, pdx)
select distinct factline.patient_num, factline.encounter_num encounterid, enc.visit_start_date, isnull(p.provider_id, enc.provider_id), 
case diag.mapped_domain when 'Condition' then diag.mapped_id else '0' END,  5086, -- Condition tested for by diagnostic procedure
end_date, pcori_basecode, diag.concept_id, factline.start_date
from i2b2fact factline
inner join visit_occurrence enc on enc.person_id = factline.patient_num and enc.visit_occurrence_id = factline.encounter_Num
inner join concept_map_px_dx diag on diag.c_basecode = factline.concept_cd
left outer join provider p on factline.provider_id = p.provider_source_value 

-- Next, update drug table
-- These are all (apparently) entries for vaccines
insert into drug_exposure with (tablock) (person_id  , drug_concept_id, drug_exposure_start_date , drug_exposure_start_datetime, drug_exposure_end_date , drug_exposure_end_datetime  , drug_type_concept_id 
, visit_occurrence_id , drug_source_value , drug_source_concept_id , dose_unit_source_value, provider_id )
select distinct m.patient_num, rx.mapped_id, m.start_date, cast(m.start_Date as datetime), isnull(m.end_date,m.start_date), cast(isnull(m.end_date,m.start_date) as datetime),
'43542358' -- Physician administered drug - these are all vaccines...
, m.Encounter_num, rx.concept_code, rx.concept_id, units_cd, isnull(p.provider_id, enc.provider_id)
from i2b2fact m inner join concept_map_px_rx rx on rx.c_basecode = m.concept_cd 
inner join visit_occurrence enc on enc.person_id = m.patient_num and enc.visit_occurrence_id = m.encounter_Num -- Constraint to selected encounters
left outer join provider p on m.provider_id = p.provider_source_value 

end

go
