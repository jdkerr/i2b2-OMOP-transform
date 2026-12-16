GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Observation Period  - Jeff Klann
-- Very simple adaptation of PCORNet Enrollment table
----------------------------------------------------------------------------------------------------------------------------------------
------------------------- Enrollment Code ------------------------------------------------ 
-- Written by Jeff Klann, PhD
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPObservationPeriod') AND type in (N'P', N'PC'))
DROP PROCEDURE OMOPObservationPeriod
GO

create procedure OMOPObservationPeriod as
begin

INSERT INTO [Observation_Period]([person_id], [observation_period_start_date], [observation_period_end_date], [period_type_concept_id] ) 
    select person_id
        , ISNULL(min_start, ISNULL(dob, SYSDATETIME())) observation_period_start_date
        , ISNULL(max_end, ISNULL(max_start, ISNULL(dob, SYSDATETIME()))) observation_period_end_date
        , CASE when min_start IS NULL then 44814725 else 44814724 end period_type_concept_id
    from (
        select p.person_id, min(v.start_date) min_start, max(v.start_date) max_start, max(end_date) max_end, min(p.birth_datetime) dob from person p
        left outer join i2b2visit v on p.person_id = v.patient_num
        group by p.person_id) person_dates

end
go