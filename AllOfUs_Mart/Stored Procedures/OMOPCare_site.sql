CREATE OR ALTER procedure [dbo].[OMOPCare_site] as
begin

insert into care_site(place_of_service_source_value, care_site_name)
select distinct location_cd, location_cd
from i2b2visit where location_cd is not null

end
