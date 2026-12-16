GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Care Site Transform -- Written by Matthew Joss, and Jeff Klann Ph. D.
--NEW 08-23-18!
----------------------------------------------------------------------------------------------------------------------------------------

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPCare_site') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPCare_site
go

create procedure OMOPCare_site as
begin

insert into care_site(place_of_service_source_value, care_site_name)
select distinct location_cd, location_cd
from i2b2visit where location_cd is not null

end
go