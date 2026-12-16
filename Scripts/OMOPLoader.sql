GO
----------------------------------------------------------------------------------------------------------------------------------------
-- 12. Load Program
-- If you pass a value >0 , OMOP prep is called to build the patient list
----------------------------------------------------------------------------------------------------------------------------------------
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPloader') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPloader
go

create procedure OMOPloader @xnum INT=0
as
begin

declare @FLAG varchar(30)

exec OMOPclear
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPclear %s', 0, 1,@FLAG) WITH NOWAIT;
IF @xnum>0 BEGIN exec OMOPprep @xnum END;
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPprep %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPProvider --added for v4.0, needs to be run first.
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPProvider %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPdemographics
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPdemographics %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPcare_site
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPcare_site %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPencounter
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPencounter %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPencounter_secondary
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPencounter_secondary %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPobservationperiod
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPobservationperiod %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPdiagnosis
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPdiagnosis %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPdrug_exposure
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPdrug_exposure %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPvital
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPvital %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPmeasurementLab
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPmeasurementLab %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPprocedure
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPprocedure %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPprocedure_secondary -- Add procedures as specified by OMOP to all the non-procedure tables
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPprocedure_secondary %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPera
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPera %s', 0, 1,@FLAG) WITH NOWAIT;
exec OMOPdeath
set @FLAG=cast(getdate() as varchar(30))
RAISERROR('OMOPdeath %s', 0, 1,@FLAG) WITH NOWAIT;
--exec OMOPreport

end
go
