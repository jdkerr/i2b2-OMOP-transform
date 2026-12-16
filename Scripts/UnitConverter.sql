GO
----------------------------------------------------------------------------------------------------------------------------------------
-- Unit Converter - By Matthew Joss
-- Here are two functions that need to be edited depending on the base units used at your site: unit_ht() and unit_wt(). 
-- Use the corresponding RETURN statement depending on which units your site uses: 
-- Inches (RETURN 1) versus Centimeters(RETURN 0.393701) and Pounds (RETURN 1) versus Kilograms(RETURN 2.20462).  
----------------------------------------------------------------------------------------------------------------------------------------
IF OBJECTPROPERTY (object_id('dbo.unit_ht'), 'IsScalarFunction') = 1 DROP function unit_ht

IF OBJECTPROPERTY (object_id('dbo.unit_wt'), 'IsScalarFunction') = 1 DROP function unit_wt
go

DECLARE @SQL nvarchar(4000)
DECLARE @UNIT_TYPE nvarchar(50)
SET @UNIT_TYPE = (SELECT tc.VALUE FROM i2o_transform_config tc WHERE tc.[key] = N'height.units');
IF @UNIT_TYPE = 'IMPERIAL'
    BEGIN TRY
        SET @SQL = 'CREATE FUNCTION unit_ht() RETURNS float(10) AS BEGIN RETURN 1 END'
        EXEC SP_EXECUTESQL @SQL
        -- Use this statement if your site stores HT data in units of Inches 
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF @UNIT_TYPE = 'METRIC'
    BEGIN TRY
        SET @SQL = 'CREATE FUNCTION unit_ht() RETURNS float(10) AS BEGIN RETURN 0.393701 END'
        EXEC SP_EXECUTESQL @SQL
        -- Use this statement if your site stores HT data in units of Centimeters
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
SET @UNIT_TYPE = (SELECT tc.VALUE FROM i2o_transform_config tc WHERE tc.[key] = 'weight.units');
IF @UNIT_TYPE = 'IMPERIAL'
    BEGIN TRY
        SET @SQL = 'CREATE FUNCTION unit_wt() RETURNS float(10) AS BEGIN RETURN 1 END'
        EXEC SP_EXECUTESQL @SQL
        -- Use this statement if your site stores WT data in units of Pounds
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH
IF @UNIT_TYPE = 'METRIC'
    BEGIN TRY
        SET @SQL = 'CREATE FUNCTION unit_wt() RETURNS float(10) AS BEGIN RETURN 2.20462 END'
        EXEC SP_EXECUTESQL @SQL
        -- Use this statement if your site stores WT data in units of Kilograms
    END TRY
    BEGIN CATCH
        RAISERROR('ERROR: Failed to execute %s', 0, 1, @SQL) with NOWAIT;
    END CATCH 
GO
