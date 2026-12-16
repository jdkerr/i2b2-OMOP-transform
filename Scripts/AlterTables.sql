GO
----------------------------------------------------------------------------------------------------------------------------------------
-- ALTER THE TABLES - 
----------------------------------------------------------------------------------------------------------------------------------------

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[visit_provids]') AND type in (N'U'))
DROP TABLE [dbo].[visit_provids]
GO
CREATE TABLE [dbo].[visit_provids]  ( 
    [encounter_num]	int NULL,
    [provider_id]  	varchar(50) NULL 
    )
GO

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[PMN_LabNormal]') AND type in (N'U'))
DROP TABLE [dbo].[PMN_LabNormal]
GO
-- Lab Normal ranges table
CREATE TABLE [dbo].[PMN_LabNormal]  ( 
    [LAB_NAME]          	varchar(150) NULL,
    [NORM_RANGE_LOW]    	varchar(10) NULL,
    [NORM_MODIFIER_LOW] 	varchar(2) NULL,
    [NORM_RANGE_HIGH]   	varchar(10) NULL,
    [NORM_MODIFIER_HIGH]	varchar(2) NULL 
    )
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:LDL', '0', 'GE', '165', 'LE')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:A1C', '', 'NI', '', 'NI')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:CK', '50', 'GE', '236', 'LE')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:CK_MB', '', 'NI', '', 'NI')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:CK_MBI', '', 'NI', '', 'NI')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:CREATININE', '0', 'GE', '1.6', 'LE')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:CREATININE', '0', 'GE', '1.6', 'LE')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:HGB', '12', 'GE', '17.5', 'LE')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:INR', '0.8', 'GE', '1.3', 'LE')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:TROP_I', '0', 'GE', '0.49', 'LE')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:TROP_T_QL', '', 'NI', '', 'NI')
GO
INSERT INTO [dbo].[PMN_LabNormal]([LAB_NAME], [NORM_RANGE_LOW], [NORM_MODIFIER_LOW], [NORM_RANGE_HIGH], [NORM_MODIFIER_HIGH])
VALUES('LAB_NAME:TROP_T_QN', '0', 'GE', '0.09', 'LE')
GO

PRINT N'- Populating condition_occurrence_id';
GO

IF EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'xpk_condition_occurrence' AND parent_object_id = OBJECT_ID('condition_occurrence'))
    Alter table condition_occurrence DROP constraint xpk_condition_occurrence
Go
IF COL_LENGTH('condition_occurrence', 'condition_occurrence_id') IS NOT NULL
    ALTER TABLE condition_occurrence DROP COLUMN condition_occurrence_id
Go

Alter Table condition_occurrence
Add condition_occurrence_id Int Identity(1, 1)
Go

PRINT N'- Populating procedure_occurrence_id';
GO

IF EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'xpk_procedure_occurrence' AND parent_object_id = OBJECT_ID('procedure_occurrence'))
    Alter table procedure_occurrence DROP constraint xpk_procedure_occurrence
Go
IF COL_LENGTH('procedure_occurrence', 'procedure_occurrence_id') IS NOT NULL
    ALTER TABLE procedure_occurrence DROP COLUMN procedure_occurrence_id
Go

Alter Table procedure_occurrence
Add procedure_occurrence_id Int Identity(1, 1)
Go

PRINT N'- Populating measurement_id';
GO

IF EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'xpk_measurement' AND parent_object_id = OBJECT_ID('measurement'))
    Alter table measurement DROP constraint xpk_measurement
Go
IF COL_LENGTH('measurement', 'measurement_id') IS NOT NULL
    ALTER TABLE measurement DROP COLUMN measurement_id
Go

Alter Table measurement
Add measurement_id Int Identity(1, 1)
Go

PRINT N'- Populating drug_exposure_id';
GO

IF EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'xpk_drug_exposure' AND parent_object_id = OBJECT_ID('drug_exposure'))
    Alter table drug_exposure DROP constraint xpk_drug_exposure
Go
IF COL_LENGTH('drug_exposure', 'drug_exposure_id') IS NOT NULL
    ALTER TABLE drug_exposure DROP COLUMN drug_exposure_id
Go

Alter Table drug_exposure
Add drug_exposure_id Int Identity(1, 1)
Go

PRINT N'- Populating observation_period_id';
GO

IF EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'xpk_observation_period' AND parent_object_id = OBJECT_ID('observation_period'))
    Alter table observation_period DROP constraint xpk_observation_period
Go
IF COL_LENGTH('observation_period', 'observation_period_id') IS NOT NULL
    ALTER TABLE observation_period DROP COLUMN observation_period_id
Go

Alter Table observation_period
Add observation_period_id Int Identity(1, 1)
Go

PRINT N'- Populating observation_id';
GO

IF COL_LENGTH('observation_period', 'observation_period_start_date') IS NOT NULL
    ALTER TABLE [dbo].[observation_period] ALTER COLUMN [observation_period_start_date] datetime NULL
GO

IF COL_LENGTH('observation_period', 'observation_period_end_date') IS NOT NULL
    ALTER TABLE [dbo].[observation_period] ALTER COLUMN [observation_period_end_date] datetime NULL
GO


IF EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'xpk_observation' AND parent_object_id = OBJECT_ID('observation'))
    Alter table observation DROP constraint xpk_observation
Go
IF COL_LENGTH('observation', 'observation_id') IS NOT NULL
    ALTER TABLE observation DROP COLUMN observation_id
Go

Alter Table observation
Add observation_id BigInt Identity(1, 1)
Go

PRINT N'- Populating care_site_id';
GO
-- todo: I should recreate these constraints or ask users to rerun the omop constraint script
IF OBJECT_ID('fpk_person_care_site', 'F') IS NOT NULL
    ALTER TABLE person DROP CONSTRAINT fpk_person_care_site
GO
IF OBJECT_ID('fpk_provider_care_site', 'F') IS NOT NULL
    ALTER TABLE provider DROP CONSTRAINT fpk_provider_care_site
GO
IF OBJECT_ID('xpk_care_site', 'PK') IS NOT NULL
    ALTER TABLE care_site DROP CONSTRAINT xpk_care_site
GO
IF COL_LENGTH('care_site', 'care_site_id') IS NOT NULL
    ALTER TABLE care_site DROP COLUMN care_site_id
Go
Alter Table care_site
Add care_site_id Int Identity(1, 1)
Go