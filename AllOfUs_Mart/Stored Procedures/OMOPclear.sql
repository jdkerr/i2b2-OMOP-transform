CREATE OR ALTER procedure [dbo].[OMOPclear]
as 
begin

TRUNCATE TABLE death
TRUNCATE TABLE observation
TRUNCATE TABLE drug_era
TRUNCATE TABLE condition_era
TRUNCATE TABLE observation_period
TRUNCATE TABLE condition_occurrence
TRUNCATE TABLE drug_exposure
TRUNCATE TABLE measurement
TRUNCATE TABLE procedure_occurrence
DELETE FROM visit_occurrence -- Truncate cannot work with FPK constraints
delete from visit_detail
DELETE FROM person -- Truncate cannot work with FPK constraints
DELETE FROM provider -- Truncate cannot work with FPK constraints
DELETE FROM location -- Truncate cannot work with FPK constraints
DELETE FROM care_site -- Truncate cannot work with FPK constraints

end