CREATE OR ALTER procedure [dbo].[OMOPprep] 
    @xnum INT=100000000 
as
begin
DECLARE @sql varchar(4000);

truncate table i2b2patient_list ;
truncate table visit_provids ;

SET @sql='insert into i2b2patient_list WITH (TABLOCK) (patient_num)
select distinct top '+cast(@xnum as varchar)+' f.patient_num from i2b2fact f
inner join i2b2visit v on f.patient_num=v.patient_num'
exec(@sql);

-- calculate providerID for every visit_dimension record
insert into visit_provids
SELECT enc.encounter_num, MAX(ofa.provider_id) AS ProviderID
FROM i2b2visit enc
     LEFT OUTER JOIN (select patient_num, encounter_num, provider_id from i2b2fact where provider_id!='@') ofa ON enc.encounter_num = ofa.encounter_num
      --^ bugfix 4/8/20 lots of encounters were not being included because they didn't have a provider
     JOIN i2b2patient_list d on enc.patient_num=d.patient_num -- this line is only to speed up the selection for smaller patient sets
GROUP BY enc.encounter_num

end