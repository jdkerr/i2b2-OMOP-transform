GO
----------------------------------------------------------------------------------------------------------
--Drop synonyms/views for i2b2 datamart
----------------------------------------------------------------------------------------------------------
IF  EXISTS (SELECT * FROM sys.views WHERE object_id = OBJECT_ID('i2b2patient')) DROP VIEW i2b2patient
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2concept') DROP SYNONYM i2b2concept
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2fact') DROP SYNONYM i2b2fact
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2visit') DROP SYNONYM  i2b2visit
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2provider') DROP SYNONYM i2b2provider


--Remove deprecated synonyms/views 
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'provider_dimension') DROP SYNONYM  provider_dimension
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2patient') DROP SYNONYM  i2b2patient
GO

-------------------------------------------------------------------------------------------------------
-- Create synonyms/views for i2b2 datamart  based on values in i2o_transform_config table
-------------------------------------------------------------------------------------------------------
DECLARE @SQL nvarchar(4000)
DECLARE @SCHEMA nvarchar(100)
DECLARE @EthnicityColumns nvarchar(1000)

BEGIN TRY
    SET @SCHEMA = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'i2b2mart.db.schema.')
END TRY
BEGIN CATCH
    RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
END CATCH
IF NOT EXISTS (SELECT * FROM sys.views WHERE object_id = OBJECT_ID('i2b2patient'))
    BEGIN TRY
        -- NULL means the optional source column is absent: retain legacy ethnicity mapping.
        SET @EthnicityColumns = N'cast(null as int) as i2o_ethnicity_concept_id, cast(null as varchar(50)) as i2o_ethnicity_source_value'
        IF COL_LENGTH(@SCHEMA + N'patient_dimension', 'Ethnic_Group') IS NOT NULL
            SET @EthnicityColumns = N'case when upper(ltrim(rtrim(Ethnic_Group))) = ''HISPANIC'' then 38003563 
            when upper(Ethnic_Group) like ''%NON%'' and upper(Ethnic_Group) like ''%HISPANIC%'' then 38003564
            else 0 end as i2o_ethnicity_concept_id, 
            convert(varchar(50), Ethnic_Group) as i2o_ethnicity_source_value'
        -- Only generate a reference to Ethnic_Group when it exists in the source schema.
        SET @SQL = N'create view i2b2patient as select *, ' + @EthnicityColumns + N' from ' + @SCHEMA + N'patient_dimension where patient_num in (select patient_num from i2b2patient_list)'
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2concept')
    BEGIN TRY
        SET @SQL = 'create synonym i2b2concept for ' + @SCHEMA + 'concept_dimension'
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2fact')
    BEGIN TRY
        SET @SQL = 'create synonym i2b2fact for ' + @SCHEMA + 'observation_fact'
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2visit')
    BEGIN TRY
        SET @SQL = 'create synonym i2b2visit for ' + @SCHEMA + 'visit_dimension'
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'i2b2provider')
    BEGIN TRY
        SET @SQL = 'create synonym i2b2provider for ' + @SCHEMA + 'provider_dimension'
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
GO

----------------------------------------------------------------------------------------------------------
--Drop synonyms/views for i2b2 datamart
----------------------------------------------------------------------------------------------------------
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_diag') DROP SYNONYM pcornet_diag
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_demo') DROP SYNONYM pcornet_demo
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_proc') DROP SYNONYM pcornet_proc
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_med') DROP SYNONYM pcornet_med
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_vital') DROP SYNONYM pcornet_vital
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_enc') DROP SYNONYM pcornet_enc
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_enroll') DROP SYNONYM pcornet_enroll
IF  EXISTS (SELECT * FROM sys.views WHERE object_id = OBJECT_ID(N'i2o_ontology_lab')) DROP VIEW i2o_ontology_lab
--IF  EXISTS (SELECT * FROM sys.views WHERE object_id = OBJECT_ID(N'i2o_ontology_drug')) DROP VIEW i2o_ontology_drug

--Remove deprecated synonyms/views
IF  EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_lab') DROP SYNONYM pcornet_lab
GO

-------------------------------------------------------------------------------------------------------
-- Create synonyms/views for ontologies based on values in i2o_transform_config table
-------------------------------------------------------------------------------------------------------
DECLARE @SQL nvarchar(4000)
DECLARE @TABLE_NAME nvarchar(100)

IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_demo')
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.demo.db.schema.table')
        SET @SQL = 'create synonym pcornet_demo for ' + @TABLE_NAME 
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_diag')
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.diag.db.schema.table')
        SET @SQL = 'create synonym pcornet_diag for ' + @TABLE_NAME 
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_proc')
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.proc.db.schema.table')
        SET @SQL = 'create synonym pcornet_proc for ' + @TABLE_NAME 
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_med')
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.med.db.schema.table')
        ---------------------------------------------------------------------------------------
        -- To be removed once all references to pcornet_med have been removed and replaced with i2o_ontology_drug
        ---------------------------------------------------------------------------------------
        SET @SQL = 'create synonym pcornet_med for ' + @TABLE_NAME 
        EXEC SP_EXECUTESQL @SQL
        ---------------------------------------------------------------------------------------
        SET @SQL = 'create view i2o_ontology_drug as (select * from ' + @TABLE_NAME + ')'
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_vital')
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.vital.db.schema.table')
        SET @SQL = 'create synonym pcornet_vital for ' + @TABLE_NAME 
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_enc')
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.enc.db.schema.table')
        SET @SQL = 'create synonym pcornet_enc for ' + @TABLE_NAME 
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.synonyms WHERE name = N'pcornet_enroll')
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.enroll.db.schema.table')
        SET @SQL = 'create synonym pcornet_enroll for ' + @TABLE_NAME 
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF NOT EXISTS (SELECT * FROM sys.views WHERE object_id = OBJECT_ID(N'i2o_ontology_lab'))
    BEGIN TRY
        SET @TABLE_NAME = (SELECT tc.VALUE FROM i2o_transform_config tc where tc.[key] = 'ontology.lab.db.schema.table')
        SET @SQL = 'create view i2o_ontology_lab as (select * from  ' + @TABLE_NAME + ')'
        EXEC SP_EXECUTESQL @SQL
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
GO

-------------------------------------------------------------------------------------------------------------------------
-- Add indexes for increased performance
-------------------------------------------------------------------------------------------------------------------------
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = object_id(N'dbo.visit_occurrence') AND NAME = N'idx_visit_occurrence_id')
    CREATE INDEX idx_visit_occurrence_id ON dbo.visit_occurrence(visit_occurrence_id);
GO

IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = object_id(N'dbo.provider') AND NAME = N'idx_provider_source')
    CREATE INDEX idx_provider_source ON dbo.provider(provider_source_value);
GO

-- Create the demographics codelist (no need to modify)
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[omop_codelist]') AND type in (N'U'))
DROP TABLE [dbo].[omop_codelist]
GO

create table omop_codelist (codetype varchar(20), code varchar(50))
go
