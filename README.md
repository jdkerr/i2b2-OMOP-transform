# i2b2-OMOP-transform

## Build SQL Project:

dotnet build i2b2-OMOP.sqlproj

## Install sqlpackage (once):

dotnet tool install -g microsoft.sqlpackage

## Set Alias for sqlpackage (once):

### Create the profile file if it doesn't exist, then open it
if (!(Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force }
notepad $PROFILE

### Add this line to the opened file and save
Set-Alias sqlpackage "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\IDE\Extensions\Microsoft\SQLDB\DAC\SqlPackage.exe"

## Deploy SQL Project:

### Template
sqlpackage /Action:Publish `
  /SourceFile:".\bin\Debug\i2b2-OMOP.dacpac" `
  /TargetConnectionString:"Server=MY_SERVER;Database=MY_DATABASE;Integrated Security=true;Encrypt=True;TrustServerCertificate=True;" `
  /p:DropObjectsNotInSource=false `
  /p:BlockOnPossibleDataLoss=true

### AllOfUs_Test

sqlpackage /Action:Publish `                                    
   /SourceFile:".\bin\Debug\i2b2-OMOP.dacpac" `
   /TargetConnectionString:"Server=MGBSQL0055.partners.org;Database=AllOfUs_Test;Integrated Security=true;Encrypt=True;TrustServerCertificate=True;" `
   /p:DropObjectsNotInSource=false `
   /p:BlockOnPossibleDataLoss=true