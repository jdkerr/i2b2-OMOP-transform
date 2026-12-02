CREATE OR ALTER procedure [dbo].[OMOPProvider] as
begin

insert into provider(provider_id, provider_name, provider_source_value)
select  distinct ROW_NUMBER() OVER (ORDER BY provider_id) New_ID, prov.name_char, prov.provider_id 
from (select provider_id, min(NAME_CHAR) name_char from i2b2provider group by provider_id) prov

end
