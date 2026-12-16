GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- clear Program - includes all tables
----------------------------------------------------------------------------------------------------------------------------------------
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPclear') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPclear
go 

/* Useful code snippet - disable all FK constraints. Still does not allow truncate!
EXEC sp_MSforeachtable "ALTER TABLE ? NOCHECK CONSTRAINT all"
exec sp_MSforeachtable @command1="print '?'", @command2="ALTER TABLE ? WITH CHECK CHECK CONSTRAINT all"
*/

create procedure OMOPclear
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
DELETE FROM visit_detail
DELETE FROM person -- Truncate cannot work with FPK constraints
DELETE FROM provider -- Truncate cannot work with FPK constraints
DELETE FROM location -- Truncate cannot work with FPK constraints
DELETE FROM care_site -- Truncate cannot work with FPK constraints

end
go
