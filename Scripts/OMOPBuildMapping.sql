GO
----------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------
-- Build Mapping Transform -- Consolidated from other code written by Jeff Klann Ph. D.
-- This is run here and should be rerun whenever the OMOP concept dictionary is updated!
----------------------------------------------------------------------------------------------------------------------------------------

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'OMOPBuildMapping') AND type in (N'P', N'PC')) DROP PROCEDURE OMOPBuildMapping
go

create procedure OMOPBuildMapping as
begin

-- Create a units_cd conversion table
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''i2o_unitsmap'') AND type in (N''U'')) DROP TABLE i2o_unitsmap')

select c1 units_name,isnull(concept2,concept1) concept_id,s2 standard_concept
into i2o_unitsmap
from
(select distinct c.concept_name c1,c.concept_id concept1,c.standard_concept s1,c2.concept_name c2,c2.concept_id concept2,c2.standard_concept s2 from concept c 
left outer join concept_relationship r on c.concept_id  =r.concept_id_1
left outer join concept as c2 on r.concept_id_2=c2.concept_id
where c.domain_id='Unit' 
and (c2.vocabulary_id='UCUM' or c2.vocabulary_id is null) and 
    (c2.standard_concept='S' or c2.standard_concept is null) and 
    (c2.domain_id='Unit' or c2.domain_id is null)) x


-- **** DX MAPPING ***
-- ********************
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_dx_dx'') AND type in (N''U'')) DROP TABLE concept_map_dx_dx')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_dx_obs'') AND type in (N''U'')) DROP TABLE concept_map_dx_obs')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_dx_meas'') AND type in (N''U'')) DROP TABLE concept_map_dx_meas')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_dx_proc'') AND type in (N''U'')) DROP TABLE concept_map_dx_proc')

-- 5/18 jgk - pull OMOP mappings from concept each time
-- Notes on mappings:
-- 1) There is a 1:1 mapping from ICD9/10 code to OMOP id, though this does not always map to Condition
-- 2) There is a mapping from OMOP id to SNOMED, but many times the source domain is Condition but the only entry in SNOMED is a different domain, like Observation
-- * Presently we retain rows when either the ICD9/10 id or the SNOMED id is in Condition, but we fill in id with 0 and populate source_id if mapped domain is not Condition
select c_basecode, substring(pcori_basecode,charindex(':',pcori_basecode)+1,200) pcori_basecode, c.concept_code, c.vocabulary_id, c.domain_id,c.concept_id, c2.concept_code mapped_code, c2.vocabulary_id mapped_vocabulary, c2.domain_id mapped_domain,c2.concept_id mapped_id into #concept_map
from pcornet_diag d inner join concept as c
on concept_code=substring(pcori_basecode,charindex(':',pcori_basecode)+1,200) -- old ontologies had ICD9: in pcori_basecode and it needs to be stripped
and vocabulary_id=case dbo.stringpart(c_fullname,'\',2) when '09' THEN 'ICD9CM' when '10' THEN 'ICD10CM' END
left join  concept_relationship cr  ON c.concept_id = cr.concept_id_1 and cr.relationship_id = 'Maps to'
left join concept c2 ON c2.concept_id =cr.concept_id_2
and c2.standard_concept ='S'
and c2.invalid_reason is null
where c_synonym_cd='N'
and c.invalid_reason is NULL
and sourcesystem_cd not like '%(I9inI10)%'
-- Skip ICD-9 V codes in 10 ontology, ICD-9 E codes in 10 ontology, ICD-10 numeric codes in 10 ontology 
-- SOURCESYSTEM_CD should take care of this, but in case the site used the i2b2 mapping tool, it does not propagate sourcesystem_cd
-- Note: makes the assumption that ICD-9 Ecodes are not ICD-10 Ecodes; same with ICD-9 V codes. On inspection seems to be true.
and (c_fullname not like '\PCORI\DIAGNOSIS\10\%' or
( not ( pcori_basecode like '[V]%' and c_fullname not like '\PCORI\DIAGNOSIS\10\([V]%\([V]%\([V]%' )
and not ( pcori_basecode like '[E]%' and c_fullname not like '\PCORI\DIAGNOSIS\10\([E]%\([E]%\([E]%' ) 
and not (c_fullname like '\PCORI\DIAGNOSIS\10\%' and pcori_basecode like '[0-9]%') ))  

-- I would like an extra temporary table here that would remove null mappings when there exists a non-null mapping
-- The tricky part to remember is many single diagnoses map to multiple SNOMED codes
select * into concept_map_dx_dx from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Condition' or mapped_domain='Condition' ) x
insert into concept_map_dx_dx(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Condition'and concept_id not in (select concept_id from concept_map_dx_dx)  

create index concept_map_dx_dx_idx on concept_map_dx_dx(c_basecode)

-- Next, update observation table ---
select * into concept_map_dx_obs from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Observation' or mapped_domain='Observation' ) x
insert into concept_map_dx_obs(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Observation'  and concept_id not in (select concept_id from concept_map_dx_obs) 
create index concept_map_obs_idx on concept_map_dx_obs(c_basecode)

/*-- Next, update device table --- <-- not required by current projects
select * into #concept_map_dev from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Device' or mapped_domain='Device' ) x
insert into #concept_map_dev(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Device'  and concept_id not in (select concept_id from #concept_map_dev) 
create index concept_map_dev_idx on #concept_map_dev(c_basecode)*/

-- Next, update measurement table ---
select * into concept_map_dx_meas from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Measurement' or mapped_domain='Measurement' ) x
insert into concept_map_dx_meas(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Measurement'  and concept_id not in (select concept_id from concept_map_dx_meas) 
create index concept_map_mea_idx on concept_map_dx_meas(c_basecode)

-- Next, update procedure table ---
select * into concept_map_dx_proc from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Procedure' or mapped_domain='Procedure' ) x
insert into concept_map_dx_proc(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Procedure'  and concept_id not in (select concept_id from concept_map_dx_proc) 
create index concept_map_proc_idx on concept_map_dx_proc(c_basecode)

-- **** PX MAPPING ***
-- ********************
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_px_px'') AND type in (N''U'')) DROP TABLE concept_map_px_px')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_px_obs'') AND type in (N''U'')) DROP TABLE concept_map_px_obs')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_px_meas'') AND type in (N''U'')) DROP TABLE concept_map_px_meas')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_px_dx'') AND type in (N''U'')) DROP TABLE concept_map_px_dx')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''concept_map_px_rx'') AND type in (N''U'')) DROP TABLE concept_map_px_rx')
EXEC('IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''i2o_mapping'') AND type in (N''U'')) DROP TABLE i2o_mapping')

-- Create on-the-fly vocab mappings
truncate table #concept_map
insert into #concept_map
select c_basecode, substring(pcori_basecode,charindex(':',pcori_basecode)+1,200) pcori_basecode, c.concept_code, c.vocabulary_id, c.domain_id,c.concept_id, c2.concept_code mapped_code, c2.vocabulary_id mapped_vocabulary, c2.domain_id mapped_domain,c2.concept_id mapped_id
from pcornet_proc p inner join concept as c
on concept_code=substring(pcori_basecode,charindex(':',pcori_basecode)+1,200) -- old ontologies had ICD9: in pcori_basecode and it needs to be stripped
and vocabulary_id=case dbo.stringpart(c_fullname,'\',2) when '09' THEN 'ICD9Proc' when '10' THEN 'ICD10PCS' WHEN 'CH' THEN 
case dbo.stringpart(c_fullname,'\',3) when 'HC' THEN 'HCPCS' ELSE 'CPT4' END END
left join  concept_relationship cr  ON c.concept_id = cr.concept_id_1 and cr.relationship_id = 'Maps to'
left join concept c2 ON c2.concept_id =cr.concept_id_2
and c2.standard_concept ='S'
and c2.invalid_reason is null
where c_synonym_cd='N'
-- still want old codes -- and c.invalid_reason is NULL

/* Interesting discovery: OMOP deletes mappings from concept_relationship for deleted CPT codes. CPT codes are deleted regularly. They still live in concept and self-mappings are legal for CPT and ICD in Procedure. So we create
self-mappings to them rather than null mappings. This increases our total procedures to > last version. */
select * into concept_map_px_px from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where (domain_id='Procedure' or mapped_domain='Procedure') and mapped_id is not null ) x
insert into concept_map_px_px(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where domain_id='Procedure'and concept_id not in (select concept_id from concept_map_px_px)  and mapped_id is not null 
insert into concept_map_px_px(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, concept_code mapped_code, vocabulary_id mapped_vocabulary, domain_id mapped_domain, concept_id mapped_id from #concept_map 
where domain_id='Procedure' and vocabulary_id in ('CPT4','ICD10PCS','HCPCS') and concept_id not in (select concept_id from concept_map_px_px) 
create index concept_map_pxpx_idx on concept_map_px_px(c_basecode)

-- observation table ---
-- When mapped domain is not present, use unmapped code if it is CPT4, ICD-10, or HCPCS - these that do not have mappings are standard codes
select * into concept_map_px_obs from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where mapped_domain='Observation' ) x
insert into concept_map_px_obs(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, concept_code mapped_code, vocabulary_id mapped_vocabulary, domain_id mapped_domain, concept_id mapped_id from #concept_map 
where domain_id='Observation' and vocabulary_id in ('CPT4','ICD10PCS','HCPCS') and concept_id not in (select concept_id from concept_map_px_obs) 
create index concept_map_pxobs_idx on concept_map_px_obs(c_basecode)

-- Next, update measurement table ---
-- Millions of records (7k codes) get thrown into here - measurements like PTT that we have no value for
select * into concept_map_px_meas from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where mapped_domain='Measurement' ) x
insert into concept_map_px_meas(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, concept_code mapped_code, vocabulary_id mapped_vocabulary, domain_id mapped_domain, concept_id mapped_id from #concept_map 
where domain_id='Measurement' and vocabulary_id in ('CPT4','ICD10PCS','HCPCS') and concept_id not in (select concept_id from concept_map_px_meas) 
create index concept_map_pxmea_idx on concept_map_px_meas(c_basecode)

-- Next, update dx table ---
select * into concept_map_px_dx from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where mapped_domain='Condition' ) x
insert into concept_map_px_dx(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, concept_code mapped_code, vocabulary_id mapped_vocabulary, domain_id mapped_domain, concept_id mapped_id from #concept_map 
where domain_id='Condition' and vocabulary_id in ('CPT4','ICD10PCS','HCPCS') and concept_id not in (select concept_id from concept_map_px_dx) 
create index concept_map_pxmea_idx on concept_map_px_dx(c_basecode)

-- Next, update drug table
-- These are all (apparently) entries for vaccines
select * into concept_map_px_rx from
(select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id from #concept_map 
where mapped_domain='Drug' ) x
insert into concept_map_px_rx(c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, mapped_code, mapped_vocabulary, mapped_domain, mapped_id)
select c_basecode, pcori_basecode, concept_code, vocabulary_id, domain_id,concept_id, concept_code mapped_code, vocabulary_id mapped_vocabulary, domain_id mapped_domain, concept_id mapped_id from #concept_map 
where domain_id='Drug' and vocabulary_id in ('CPT4','ICD10PCS','HCPCS') and concept_id not in (select concept_id from concept_map_px_rx) 
create index concept_map_pxrx_idx on concept_map_px_rx(c_basecode)

EXEC('DROP TABLE #concept_map')

-- New 04-20, no now builds i2o-mapping on the fly, which was needed for labs and drug exposure

-- Add labs from the ontology
select distinct c1.concept_code source_code, c1.vocabulary_id source_vocabulary_id, c1.concept_id source_id, convert(int, c2.concept_id) concept_id,convert(varchar(20),c2.domain_id) domain_id -- convert is to allow nulls
into i2o_mapping
from i2o_ontology_lab d inner join concept c1 on (c1.concept_code=d.i_stdcode and d.i_stddomain='LOINC' and c1.vocabulary_id=d.i_stddomain and c1.domain_id='Measurement')
inner join  concept_relationship cr   ON  c1.concept_id = cr.concept_id_1 and cr.relationship_id = 'Maps to'
inner join concept c2 ON c2.concept_id =cr.concept_id_2
and c2.standard_concept ='S'
and c2.invalid_reason is null
and c2.domain_id='Measurement';

-- Add drugs from the ontology
-- Update 6/2026: previously when multiple non-standard mappings existed, standard mapping was ignored.
;with candidate_mappings as (
    select distinct
        c1.concept_code as source_code,
        c1.vocabulary_id as source_vocabulary_id,
        c1.concept_id as source_id,
        c2.concept_id as concept_id,
        isnull(c2.domain_id, c1.domain_id) as domain_id
    from i2o_ontology_drug d
    inner join concept c1
        on c1.concept_code = d.i_stdcode
    and (d.i_stddomain = 'RxNorm' or d.i_stddomain = 'NDC')
    -- Concept codes are only unique within their source vocabulary.
    and c1.vocabulary_id = d.i_stddomain
    and c1.domain_id = 'Drug'
    left join concept_relationship cr
        on c1.concept_id = cr.concept_id_1
    and cr.relationship_id = 'Maps to'
    left join concept c2
        on c2.concept_id = cr.concept_id_2
    and c2.standard_concept = 'S'
    and c2.invalid_reason is null
    and c2.domain_id = 'Drug'
),
flagged_mappings as (
    select
        source_code,
        source_vocabulary_id,
        source_id,
        concept_id,
        domain_id,
        max(case when concept_id is not null then 1 else 0 end)
            over (partition by source_code, source_vocabulary_id, source_id) as has_mapped_concept
    from candidate_mappings
)
insert into i2o_mapping(source_code, source_vocabulary_id, source_id, concept_id, domain_id)
select
    source_code,
    source_vocabulary_id,
    source_id,
    concept_id,
    domain_id
from flagged_mappings
where
    concept_id is not null
    or has_mapped_concept = 0;

-- Index it
CREATE NONCLUSTERED INDEX [i2omap_index]
    ON [dbo].[i2o_mapping]([source_code], [source_vocabulary_id]);

end
go
exec OMOPBuildMapping