@echo off
REM ===================================================================
REM run_all.bat - Crea la base "olist", carga los CSV y corre todo.
REM Uso en Windows: doble clic en este archivo (o desde la carpeta del repo:
REM     scripts\run_all.bat)
REM Requisitos: PostgreSQL instalado y los 8 CSV dentro de data\
REM ===================================================================
setlocal
cd /d "%~dp0.."

REM Busca psql.exe en la instalación de PostgreSQL (versión más nueva)
set "PSQL="
for /d %%V in ("C:\Program Files\PostgreSQL\*") do (
    if exist "%%V\bin\psql.exe" set "PSQL=%%V\bin\psql.exe"
)
if not defined PSQL (
    echo No encontre PostgreSQL en C:\Program Files\PostgreSQL. Instalalo y volve a intentar.
    pause & exit /b 1
)
if not exist "data\olist_orders_dataset.csv" (
    echo Faltan los CSV en la carpeta data\. Mira data\README.md.
    pause & exit /b 1
)

set PGCLIENTENCODING=UTF8
set PGUSER=postgres
echo Te va a pedir la contrasena de "postgres" que elegiste al instalar.
set /p PGPASSWORD=Contrasena: 

"%PSQL%" -X -q -d postgres -c "DROP DATABASE IF EXISTS olist;" || goto :error
"%PSQL%" -X -q -d postgres -c "CREATE DATABASE olist ENCODING 'UTF8' TEMPLATE template0;" || goto :error

set "RUN="%PSQL%" -X -q -v ON_ERROR_STOP=1 -d olist"
%RUN% -f sql\01_schema.sql          || goto :error
%RUN% -f scripts\load.sql           || goto :error
%RUN% -f sql\02_quality_checks.sql  || goto :error
%RUN% -f sql\03_views.sql           || goto :error
%RUN% -f sql\04_indexes.sql         || goto :error

if not exist results mkdir results
for %%F in (analysis\*.sql) do (
    echo Corriendo %%F
    %RUN% -f "%%F" > "results\%%~nF.txt" || goto :error
)
echo.
echo Listo. La base "olist" esta cargada y los resultados estan en results\
pause
exit /b 0

:error
echo.
echo Hubo un error. Copia el mensaje de arriba y pasamelo.
pause
exit /b 1
