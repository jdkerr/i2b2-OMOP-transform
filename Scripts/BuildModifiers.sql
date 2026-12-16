GO----------------------------------------------------------------------------------------------------------------------------------------
-- i2o v2020 - revising to no longer require any particular ontology - to support rapidly updating codesets with more agility
-- Of course, OMOP and PCORI ontologies can be adapted to support this new method, for query interoperability. Scripts will be added to the repository.
-- By Jeff Klann, PhD 04/2020
----------------------------------------------------------------------------------------------------------------------------------------
-- This procedure extracts modifiers into temp tables based on the configuration in i2o_config_modifier
-- Now creates real tables called temp_mod_* - the calling procedure should drop them when done. (Global temp tables are across all dbs, and local temp tables only follow the inner scope, so were not feasible.)
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[build_modifiers]') AND type in (N'P', N'PC'))
DROP PROCEDURE [dbo].[build_modifiers]
GO

create procedure [build_modifiers] (@domain varchar(20), @force_update int= 0) as
--------------------------------------------------------------------------------
--Description: For each entry in i2o_config_modifier table 
--               Generates a temp table for joining modifier fields to a query
--               Each temp table is indexed on person_id, encounter_num, provider_id, concept_cd, start_date, instance_num
-- Input parameters: @domain -- domain the temp table modifier is used for (must match value in i2o_config_modifier.c_domain
--                   @force_update -- Forces rebuilding of temp tables
-- Notes: Temp tables persist only during a connection
--        This procedure defaults to NOT overwriting a pre-existing temp table
--        If you need the temp tables rebuilt during a single connection set parameter @force_update = 1
---------------------------------------------------------------------------------
--Variables
declare @sqltext nvarchar (2000)
declare @tablename varchar(50)
declare @path varchar(400)
declare @target_column varchar(50)
declare @temp_tablename varchar(100)
declare @temp_tableidx varchar(100)

--Cursors
declare getconfigsql cursor local for
select c_tablename, c_path, c_target_column from i2o_config_modifier where c_domain=@domain

begin
    --Loop Cursor
    open getconfigsql;
    fetch next from getconfigsql into @tablename,@path,@target_column;
    while @@fetch_status=0
    begin

        --Set table temp name and idx name
        set @temp_tablename = 'temp_mod_' + @target_column;
        set @temp_tableidx = @temp_tablename + '_cidx';

        -- If force_update then drop existing temp table if it exists
        IF @force_update = 1 
            BEGIN
                    IF OBJECT_ID(@temp_tablename) IS NOT NULL
                        BEGIN TRY
                            set @sqltext = 'DROP TABLE ' + @temp_tablename;
                            exec sp_executesql @sqltext;
                        END TRY
                        BEGIN CATCH
                            RAISERROR('ERROR: Failed to execute %s', 0, 1, @sqltext) with NOWAIT;
                        END CATCH;
            END;

        -- If the temp table does not already exist create it and index it
        IF OBJECT_ID(@temp_tablename) IS NULL
            BEGIN TRY
                set @sqltext = 'select patient_num, encounter_num, m.provider_id, concept_cd, start_date, instance_num, o.i_stdcode  ' +@target_column+' ' +
                    'into temp_mod_'+@target_column+' from i2b2fact M ' +
                    ' inner join '+@tablename+' o on m.modifier_cd =o.c_basecode ' +
                    ' where c_fullname LIKE '''+@path+ '%'''
                exec sp_executesql @sqltext
                set @sqltext = 'create clustered index ' + @temp_tableidx + ' on ' + @temp_tablename + '(patient_num, encounter_num, provider_id, concept_cd, start_date, instance_num)'
                exec sp_executesql @sqltext
                PRINT 'CREATED TEMPORARY TABLE ' + @TEMP_TABLENAME;
            END TRY
            BEGIN CATCH
                raiserror('Error: Failed to execute: %s',0, 1, @sqltext) with NOWAIT;
            END CATCH;

        fetch next from getconfigsql into @tablename,@path,@target_column;
    end
    --Close Loop
    close getconfigsql;
    deallocate getconfigsql;
end
GO

--exec build_modifiers lab
--select patient_num, encounter_num, m.provider_id, concept_cd, start_date, o.i_stdcode  priority into #priority from i2b2fact M  inner join pcornet_lab o on m.modifier_cd =o.c_basecode  where c_fullname LIKE '\PCORI_MOD\PRIORITY\%'

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPmeasurementLab') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPmeasurementLab;
GO

create procedure [dbo].[OMOPmeasurementLab] as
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
GO  
