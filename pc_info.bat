
@echo off
rem ============================================================
rem  pc_info.bat — Практика 8, часть 2
rem  Сбор сведений о компьютере + аудит установленного ПО
rem ============================================================
chcp 65001 >nul
setlocal

rem --- Пути к файлам ---
set "REPORT=%~dp0pc_report.txt"
set "RAWLIST=%TEMP%\apps_raw.txt"
set "APPLIST=%TEMP%\apps_list.txt"

rem --- Шапка отчёта с датой и временем ---
> "%REPORT%" echo ==================================================
>> "%REPORT%" echo  ОТЧЁТ О СОСТОЯНИИ КОМПЬЮТЕРА
>> "%REPORT%" echo  Сформирован: %date%  %time%
>> "%REPORT%" echo ==================================================
call :log ""

echo [1/5] Сбор общих сведений о системе...
call :log "1. ОБЩИЕ СВЕДЕНИЯ О СИСТЕМЕ"
call :log ""

rem --- Очистка переменных перед сбором данных ---
set "OS_NAME="
set "RAM_GB="

for /f "delims=" %%i in ('powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Caption"') do set "OS_NAME=%%i"
if not defined OS_NAME (
    call :log "Операционная система: получить не удалось"
) else (
    call :log "Операционная система: %OS_NAME%"
)

for /f %%i in ('powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory/1GB,0)"') do set "RAM_GB=%%i"
if not defined RAM_GB (
    call :log "Оперативная память: получить не удалось"
) else (
    call :log "Оперативная память: %RAM_GB% ГБ"
)

for /f "delims=" %%i in ('powershell -NoProfile -Command "Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object { $_.DeviceID + ' всего ' + [math]::Round($_.Size/1GB) + ' ГБ, свободно ' + [math]::Round($_.FreeSpace/1GB) + ' ГБ' }"') do call :log "Логический диск %%i"

echo [2/5] Опрос реестра установленных программ...
call :log ""
call :log "2. УСТАНОВЛЕННЫЕ ПРОГРАММЫ"
call :log ""

rem --- Опрос обеих веток реестра: 64-битное и 32-битное ПО ---
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName > "%RAWLIST%" 2>nul
reg query "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName >> "%RAWLIST%" 2>nul
reg query "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName >> "%RAWLIST%" 2>nul

rem --- Перекодировка вывода реестра, чтобы кириллица читалась ---
powershell -NoProfile -Command "Get-Content -LiteralPath '%RAWLIST%' -Encoding OEM | Set-Content -LiteralPath '%RAWLIST%' -Encoding UTF8"

rem --- Разбор строк в цикле for: оставляем только названия программ ---
type nul > "%APPLIST%"
for /f "tokens=2*" %%a in ('type "%RAWLIST%"') do if /i "%%a"=="REG_SZ" >>"%APPLIST%" echo(%%b

rem --- Сортировка списка и удаление повторов ---
powershell -NoProfile -Command "Get-Content -LiteralPath '%APPLIST%' | Where-Object { $_ -ne '' } | Sort-Object -Unique | Set-Content -LiteralPath '%APPLIST%' -Encoding UTF8"

set "APP_COUNT="
for /f %%c in ('powershell -NoProfile -Command "(Get-Content -LiteralPath '%APPLIST%').Count"') do set "APP_COUNT=%%c"
if not defined APP_COUNT set "APP_COUNT=0"
call :log "Всего записей о программах: %APP_COUNT%"

echo [3/5] Проверка базового офисного ПО...
call :log ""
call :log "3. ПРОВЕРКА БАЗОВОГО ПО"
call :log ""

rem ---- Офисный пакет ----
set "FOUND="
for /f "delims=" %%p in ('findstr /i /c:"Office" /c:"LibreOffice" /c:"OpenOffice" /c:"МойОфис" "%APPLIST%" 2^>nul') do if not defined FOUND set "FOUND=%%p"
if defined FOUND (
    call :log "  [OK] Офисный пакет обнаружен: %FOUND%"
) else (
    call :log "  [ВНИМАНИЕ] Не обнаружен офисный пакет. Рекомендуется установить LibreOffice или МойОфис."
)

rem ---- Браузер ----
set "FOUND="
for /f "delims=" %%p in ('findstr /i /c:"Chrome" /c:"Firefox" /c:"Edge" /c:"Яндекс" "%APPLIST%" 2^>nul') do if not defined FOUND set "FOUND=%%p"
if defined FOUND (
    call :log "  [OK] Браузер обнаружен: %FOUND%"
) else (
    call :log "  [ВНИМАНИЕ] Не обнаружен браузер. Рекомендуется установить Chrome или Firefox."
)
call :log "  Примечание: Edge входит в состав Windows как компонент системы, его наличие не означает, что рабочее место настроено."

rem ---- Средство чтения PDF ----
set "FOUND="
for /f "delims=" %%p in ('findstr /i /c:"Acrobat" /c:"Foxit" /c:"SumatraPDF" "%APPLIST%" 2^>nul') do if not defined FOUND set "FOUND=%%p"
if defined FOUND (
    call :log "  [OK] Средство чтения PDF обнаружено: %FOUND%"
) else (
    call :log "  [ВНИМАНИЕ] Не обнаружено средство чтения PDF. Рекомендуется установить SumatraPDF или Adobe Acrobat Reader."
)

rem ---- Архиватор ----
set "FOUND="
for /f "delims=" %%p in ('findstr /i /c:"7-Zip" /c:"WinRAR" /c:"WinZip" "%APPLIST%" 2^>nul') do if not defined FOUND set "FOUND=%%p"
if defined FOUND (
    call :log "  [OK] Архиватор обнаружен: %FOUND%"
) else (
    call :log "  [ВНИМАНИЕ] Не обнаружен архиватор. Для работы с вложениями в почте рекомендуется установить 7-Zip или WinRAR."
)

rem ---- Антивирус ----
set "FOUND="
for /f "delims=" %%p in ('findstr /i /c:"Defender" /c:"Kaspersky" /c:"ESET" /c:"Dr.Web" "%APPLIST%" 2^>nul') do if not defined FOUND set "FOUND=%%p"
if defined FOUND (
    call :log "  [OK] Антивирус обнаружен: %FOUND%"
) else (
    call :log "  [ВНИМАНИЕ] Не обнаружен антивирус. Рекомендуется установить Kaspersky, ESET или проверить встроенный Defender."
)

echo [4/5] Поиск излишнего ПО...
call :log ""
call :log "4. ПРОВЕРКА ИЗЛИШНЕГО ПО"
call :log "(вывод скрипта — рекомендация к проверке, а не указание к удалению; решение принимает администратор)"
call :log ""

rem ---- Группа 1: игровое ПО и игровые платформы ----
call :log "--- Игровое ПО и игровые платформы ---"
set "HIT_COUNT=0"
for /f "delims=" %%p in ('findstr /i /c:"Steam" /c:"Epic Games" /c:"GOG" /c:"Origin" /c:"Ubisoft" /c:"Battle.net" /c:"Riot" /c:"game" "%APPLIST%" 2^>nul') do (
    set /a HIT_COUNT+=1
    call :log "  Найдено: %%p"
)
if "%HIT_COUNT%"=="0" call :log "  Игровое ПО не обнаружено."

rem ---- Группа 2: торрент-клиенты ----
call :log "--- Торрент-клиенты и файлообменные программы ---"
set "HIT_COUNT=0"
for /f "delims=" %%p in ('findstr /i /c:"torrent" /c:"qBittorrent" /c:"Vuze" "%APPLIST%" 2^>nul') do (
    set /a HIT_COUNT+=1
    call :log "  Найдено: %%p"
)
if "%HIT_COUNT%"=="0" call :log "  Торрент-клиенты не обнаружены."

rem ---- Группа 3: мессенджеры ----
call :log "--- Мессенджеры и личное общение ---"
set "HIT_COUNT=0"
for /f "delims=" %%p in ('findstr /i /c:"Discord" /c:"Telegram" /c:"WhatsApp" /c:"Viber" /c:"Skype" "%APPLIST%" 2^>nul') do (
    set /a HIT_COUNT+=1
    call :log "  Найдено: %%p (проверить, входит ли в корпоративный стандарт)"
)
if "%HIT_COUNT%"=="0" call :log "  Мессенджеры не обнаружены."

rem ---- Группа 4: развлечения и оформление ----
call :log "--- Развлечения и оформление ---"
set "HIT_COUNT=0"
for /f "delims=" %%p in ('findstr /i /c:"Wallpaper" /c:"OBS" /c:"Soundpad" /c:"VLC" /c:"AIMP" "%APPLIST%" 2^>nul') do (
    set /a HIT_COUNT+=1
    call :log "  Найдено: %%p"
)
if "%HIT_COUNT%"=="0" call :log "  Программы для развлечений и оформления не обнаружены."

echo [5/5] Завершение...
call :log ""
call :log "5. ИТОГИ ПРОВЕРКИ"
call :log "Категорий базового ПО проверено: 5"
call :log "Групп излишнего ПО проверено: 4"
call :log "Подробные рекомендации — в разделах выше."
call :log "Отчёт сохранён: %REPORT%"

rem --- Удаление временных файлов ---
del "%RAWLIST%" "%APPLIST%" >nul 2>nul

pause
exit /b 0

rem ============================================================
rem  Подпрограмма вывода: печатает текст на экран и дописывает
rem  его в файл отчёта. %~1 — переданный текст без кавычек.
rem ============================================================
:log
echo(%~1
>>"%REPORT%" echo(%~1
exit /b
