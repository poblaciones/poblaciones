@echo off
cd /d "%~dp0"
rem Cada repositorio usa la version de Arturito de su submodulo, no la que haya quedado instalada.
set "PYTHONPATH=%~dp0runtime\arturito\src"
if not exist "%PYTHONPATH%\arturito\" (
    echo Falta el submodulo de Arturito. Ejecutar: git submodule update --init
    pause
    exit /b 1
)
python -m arturito run scenarios\ --head --mobile --tag visor
pause
