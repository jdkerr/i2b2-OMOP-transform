# i2b2-OMOP-transform

## dotnet build AllOfUs_Mart/.sqlproj

## sqlpackage /Action:Publish `
##  /SourceFile:"bin\Debug\AllOfUs_Mart.dacpac" `
##  /TargetConnectionString:"Server=YOUR_SERVER;Database=AllOfUs_Mart_Dev Integrated Security=true;" `
##  /p:DropObjectsNotInSource=false `
##  /p:BlockOnPossibleDataLoss=true