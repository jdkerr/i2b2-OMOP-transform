GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Encounter - by Jeff Klann and Aaron Abend and Matthew Joss
----------------------------------------------------------------------------------------------------------------------------------------
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPencounter') AND type in (N'P', N'PC'))
DROP PROCEDURE OMOPencounter
GO

create procedure OMOPencounter as

DECLARE @sqltext NVARCHAR(4000);
begin

insert into visit_occurrence with(tablock) (person_id,visit_occurrence_id,visit_start_date,visit_start_datetime, 
        visit_end_date,visit_end_datetime,provider_id,  
        visit_concept_id ,care_site_id,visit_type_concept_id,visit_source_value) 
select distinct v.patient_num, v.encounter_num,  
    convert(date, start_Date) as visit_start_date, 
    start_Date as visit_start_datetime, 
    ISNULL(convert(date, end_date), ISNULL((select convert(date, max(f.start_date)) from i2b2fact f where f.encounter_num = v.encounter_num group by f.encounter_num), convert(date, start_date))) end_Date, 
    ISNULL(end_date, ISNULL((select max(f.start_date) from i2b2fact f where f.encounter_num = v.encounter_num group by f.encounter_num), start_date)) end_datetime,  
    provider.provider_id, --insert provider id instead of '0.'
    -- =================================================================
    -- Changed by Ana Holzbach, 03/27/2024
    -- Code for LAB type visits based on visit_dimension.sourcesystem_cd
    -- ================================================================= 
--(case when e.omop_basecode is not null then e.omop_basecode else '0' end) enc_type, 
(case 
            when (e.omop_basecode is not null and e.OMOP_BASECODE <> '') then e.omop_basecode 
            when v.SOURCESYSTEM_CD like '%LAB%'  then '32036'
            else '0' 
        end) enc_type, 
care.care_site_id, '44818518' as visit_type_concept_id,v.inout_cd 
from i2b2visit v inner join person d on v.patient_num=d.person_id
inner join visit_provids t on t.encounter_num=v.encounter_num
left outer join  pcornet_enc e on c_dimcode like '%'''+inout_cd+'''%' and e.c_fullname like '\PCORI\ENCOUNTER\ENC_TYPE\%'
left outer join provider on t.provider_id = provider.provider_source_value 
left outer join care_site care on v.location_cd = care.place_of_service_source_value


end
go