GO
-------------------------------------------------------------------------------------------------------------------------
--DEATH
-------------------------------------------------------------------------------------------------------------------------



IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPDeath') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPDeath
go

create procedure OMOPDeath as

begin
insert into death( person_id,	death_date,  death_type_concept_id)
select  distinct pat.patient_num, pat.death_date, '38003569'
from i2b2patient pat
where (pat.death_date is not null or vital_status_cd like 'Z%') and pat.patient_num in (select person_id from person)

end
go

