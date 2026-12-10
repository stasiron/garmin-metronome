@echo off
rem Buduje Metronom.prg dla FR965 oraz Metronom.iq (wszystkie zegarki) do folderu bin
setlocal
for /f "delims=" %%d in ('dir /b /ad /o-n "%APPDATA%\Garmin\ConnectIQ\Sdks"') do (set "SDK=%APPDATA%\Garmin\ConnectIQ\Sdks\%%d" & goto found)
:found
set "KEY=%USERPROFILE%\.garmin-dev\developer_key.der"
if not exist bin mkdir bin
java -Dfile.encoding=UTF-8 -jar "%SDK%\bin\monkeybrains.jar" -r -o bin\Metronom.prg -f monkey.jungle -y "%KEY%" -d fr965 || exit /b 1
java -Xmx4g -Dfile.encoding=UTF-8 -jar "%SDK%\bin\monkeybrains.jar" -e -r -o bin\Metronom.iq -f monkey.jungle -y "%KEY%" || exit /b 1
echo Gotowe: bin\Metronom.prg (FR965) i bin\Metronom.iq (sklep)
