GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Provider Transform -- Written by Matthew Joss, and Jeff Klann Ph. D.
--NEW 06-12-18!
-- Bugfix 0619: Aggressively removes duplicate providers which caused duplicate visits
----------------------------------------------------------------------------------------------------------------------------------------

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPProvider') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPProvider
go

create procedure OMOPProvider as
begin

insert into provider(provider_id, provider_name, provider_source_value)
select  distinct ROW_NUMBER() OVER (ORDER BY provider_id) New_ID, prov.name_char, prov.provider_id 
from (select provider_id, min(NAME_CHAR) name_char from i2b2provider group by provider_id) prov

end
go

