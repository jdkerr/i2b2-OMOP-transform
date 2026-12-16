GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Prescribing - by Aaron Abend and Jeff Klann PhD and Matthew Joss with optimizations by Griffin Weber, MD, PhD
-- Note that now a lot of deprecated codes have been removed entirely from the concept dictionary (pre-2007) and they get a 0 now
----------------------------------------------------------------------------------------------------------------------------------------
-- You must have run the meds_schemachange proc to create the PCORI_NDC and PCORI_CUI columns

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPdrug_exposure') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPdrug_exposure;
GO
create procedure [dbo].[OMOPdrug_exposure] as
--------------------------------------------------------------------
-- DESCRIPTION: Inserts observation_facts that have RxNorm or NDC codes into measurment table as defined in the PCORNET_MED ontology
-- Parameters: None
-- Notes: None
--------------------------------------------------------------------

DECLARE @START_TIME DATETIME;
DECLARE @END_TIME DATETIME;

begin

SET @START_TIME = GETDATE();

-- Griffin's optimization: use temp tables rather than left joining directly - 12/9/15
    select pcori_basecode,c_fullname,instance_num,start_date,basis.provider_id,concept_cd,encounter_num,modifier_cd
        into #basis
        from i2b2fact basis
            --inner join visit_occurrence enc on enc.person_id = basis.patient_num and enc.visit_occurrence_id = basis.encounter_Num
        join pcornet_med basiscode 
            on basis.modifier_cd = basiscode.c_basecode
            and basiscode.c_fullname like '\PCORI_MOD\RX_BASIS\%'

    select pcori_basecode,instance_num,start_date,freq.provider_id,concept_cd,encounter_num,modifier_cd 
        into #freq
        from i2b2fact freq
            --inner join visit_occurrence enc on enc.person_id = freq.patient_num and enc.visit_occurrence_id = freq.encounter_Num
        join pcornet_med freqcode 
            on freq.modifier_cd = freqcode.c_basecode
            and freqcode.c_fullname like '\PCORI_MOD\RX_FREQUENCY\%'

    select nval_num,instance_num,start_date,quantity.provider_id,concept_cd,encounter_num,modifier_cd
        into #quantity
        from i2b2fact quantity
            --inner join visit_occurrence enc on enc.person_id = quantity.patient_num and enc.visit_occurrence_id = quantity.encounter_Num
        join pcornet_med quantitycode 
            on quantity.modifier_cd = quantitycode.c_basecode
            and quantitycode.c_fullname like '\PCORI_MOD\RX_QUANTITY\%'

    select nval_num,instance_num,start_date,refills.provider_id,concept_cd,encounter_num,modifier_cd 
        into #refills
        from i2b2fact refills
            --inner join visit_occurrence enc on enc.person_id = refills.patient_num and enc.visit_occurrence_id = refills.encounter_Num
        join pcornet_med refillscode 
            on refills.modifier_cd = refillscode.c_basecode
            and refillscode.c_fullname like '\PCORI_MOD\RX_REFILLS\%'

    select nval_num,instance_num,start_date,supply.provider_id,concept_cd,encounter_num,modifier_cd 
        into #supply
        from i2b2fact supply
            --inner join visit_occurrence enc on enc.person_id = supply.patient_num and enc.visit_occurrence_id = supply.encounter_Num
        join pcornet_med supplycode 
            on supply.modifier_cd = supplycode.c_basecode
            and supplycode.c_fullname like '\PCORI_MOD\RX_DAYS_SUPPLY\%'

    select tval_char,instance_num,start_date,provider_id,concept_cd,encounter_num,modifier_cd
        into #route
        from i2b2fact route
        where modifier_cd = 'MED:ROUTE'

-- insert data with outer joins to ensure all records are included even if some data elements are missing
insert into drug_exposure(
-- drug_exposure_id -------- --------> set to identity column (not shown here)----------------------> Done
person_id   -----------------------> patient_num unique identifier for the patient in i2b2--------> Done
, drug_concept_id -------------> i2o_mapping concept_id---------------------------------------> Done
, drug_exposure_start_date --------> i2b2fact visit_start_date ----------------------------------> Done
, drug_exposure_start_datetime -----> i2b2fact visit_start_date ---------------------------------> Done
, drug_exposure_end_date  -----------> i2b2fact end_end ------------------------------------> Done
, drug_exposure_end_datetime  ----------->  i2b2fact end_end --------------------------------> Done
, drug_type_concept_id -------> jgk 32918 added prescribed & dispensed... there are more variants ----> NOT DONE
, stop_reason ------------------> Reason the drug was stoppped varchar(20) ... Do we have this?---> NO
, refills   --------------------------> from ontology \PCORI_MOD\RX_REFILLS\ ----------------> Done
, quantity	--------------------------> from ontology \PCORI_MOD\RX_QUANTITY ----------------> Done
, days_supply	--------------------------> from ontology \PCORI_MOD\RX_DAYS_SUPPLY ----------> Done
, sig----------------------------> The directions "signetur" on the Drug prescription as recorded in the original prescription or dispensing record -- Passing the frequency---> Done
, route_concept_id ---------------> routes of administrating medication oral, intravenous, etc... Added route mapping for MED:ROUTE values. ---> DONE
-- NOT IN 5.2 -- , effective_drug_dose ------------> Numerical Value of Drug dose for this Drug_Exposure... Do we have this? --> No 
-- NOT IN 5.2 -- , dose_unit_concept_id -----------> UCUM Codes concpet c where c.vocabulary_id = 'UCUM and c.standard_concept='S' and c.domain_id='Unit'----> NOT DONE
, lot_number ----------------------> varchar... do we have this value?------------------------> No
, provider_id ---------------------> (Set to 0 for Data Sprint 2)-----------------------------> Done
, visit_occurrence_id -----------------> observation_fact.encounter_num i2b2 id for the encounter (visit)-> Done
, drug_source_value ----------> PCORI base code from ontology preffered vocabularies RxNorm, NDC, CVX, or the name, do we have this? ---> Use the base_code which NDC or RXNorm ---> Done
, drug_source_concept_id ----> Original source concept from i2o_mapping; preserves combination identity ---> Done
, route_source_value ----------> Varchar ....Do we have this?-------yes-----------------------> Pulling values from MED:ROUTE modifiers
, dose_unit_source_value ----------> Varchar .....Do we have this?--yes-----------------------> NOT DONE
)
select distinct m.patient_num
, isnull(isnull(omap.concept_id,omap.source_id),0) 
, m.start_date
, cast(m.start_Date as datetime)
, isnull(m.end_date,m.start_date)
, cast(isnull(m.end_date,m.start_date) as datetime),
case 
when basis.c_fullname is null or basis.c_fullname like '\PCORI_MOD\RX_BASIS\PR\%' then '38000177'
when basis.c_fullname like '\PCORI_MOD\RX_BASIS\DI\%' then '38000175'
end
, null
, refills.nval_num refills
, quantity.nval_num quantity
, supply.nval_num supply
, substring(freq.pcori_basecode,charindex(':',freq.pcori_basecode)+1,2) frequency
, local.standard_concept_id
, null
, isnull(p.provider_id, enc.provider_id)
, m.Encounter_num
, mo.C_BASECODE
, isnull(omap.source_id, 0)
, local.local_concept_name
, units_cd
from i2b2fact m
inner join pcornet_med mo on m.concept_cd = mo.c_basecode 
inner join visit_occurrence enc on enc.person_id = m.patient_num and enc.visit_occurrence_id = m.encounter_Num 
-- Retain both the standard drug concept and the original source concept, including one-to-many mappings.
left join i2o_mapping omap on mo.i_stdcode=omap.source_code and mo.i_stddomain=omap.source_vocabulary_id and omap.domain_id='Drug'
left outer join provider p on p.provider_source_value = m.provider_id

-- TODO: This join adds several minutes to the load - must be debugged

    left join #route route
    on m.encounter_num = route.encounter_num
    and m.concept_cd = route.concept_Cd
    and m.start_date = route.start_date
    and m.provider_id = route.provider_id
    and m.instance_num = route.instance_num
    left join local_concept_map local on route.tval_char = local.local_concept_name

    left join #basis basis
    on m.encounter_num = basis.encounter_num
    and m.concept_cd = basis.concept_Cd
    and m.start_date = basis.start_date
    and m.provider_id = basis.provider_id
    and m.instance_num = basis.instance_num

    left join #freq freq
    on m.encounter_num = freq.encounter_num
    and m.concept_cd = freq.concept_Cd
    and m.start_date = freq.start_date
    and m.provider_id = freq.provider_id
    and m.instance_num = freq.instance_num

    left join #quantity quantity 
    on m.encounter_num = quantity.encounter_num
    and m.concept_cd = quantity.concept_Cd
    and m.start_date = quantity.start_date
    and m.provider_id = quantity.provider_id
    and m.instance_num = quantity.instance_num

    left join #refills refills
    on m.encounter_num = refills.encounter_num
    and m.concept_cd = refills.concept_Cd
    and m.start_date = refills.start_date
    and m.provider_id = refills.provider_id
    and m.instance_num = refills.instance_num

    left join #supply supply
    on m.encounter_num = supply.encounter_num
    and m.concept_cd = supply.concept_Cd
    and m.start_date = supply.start_date
    and m.provider_id = supply.provider_id
    and m.instance_num = supply.instance_num
    
    left outer join provider on m.provider_id = provider.provider_source_value --provider support MJ 6/17/18

    where mo.i_stdcode is not null

    SET @END_TIME = GETDATE();
    PRINT 'OMOPDRUG_EXPOSURE EXECUTION TIME: ' +  CAST(datediff(s, @start_time, @end_time) as nvarchar(50));
end
GO
