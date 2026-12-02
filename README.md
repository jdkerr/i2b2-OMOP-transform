# i2b2-OMOP-transform

Build SQL Project:

dotnet build AllOfUs_Mart/.sqlproj

Deploy SQL Project:

sqlpackage /Action:Publish /SourceFile:"bin\Debug\AllOfUs_Mart.dacpac" /TargetConnectionString:"Server=YOUR_SERVER;Database=AllOfUs_Dev Integrated Security=true;" /p:DropObjectsNotInSource=false /p:BlockOnPossibleDataLoss=true
