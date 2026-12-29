@echo off
rem [TACMAP] Builds the test program: the three files that know no engine, and the files here. NOT the engine.
rem   build.bat [folder]     where the program goes; if not said, %TEMP%\tacmap_test, so that nothing is left in the tree
setlocal
set HERE=%~dp0
set SRC=%HERE%..\..\src\playsim
set OUT=%~1
if "%OUT%"=="" set OUT=%TEMP%\tacmap_test
if not exist "%OUT%" mkdir "%OUT%"
for %%f in (p_tacmap.cpp p_tacpath.cpp p_tacspots.cpp) do if not exist "%SRC%\%%f" (echo %%f is not there & exit /b 1)
where cl >nul 2>nul
if errorlevel 1 call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
pushd "%OUT%"
cl /nologo /std:c++20 /EHsc /W3 /O2 /MP /Fe:tacmap_test.exe "%HERE%tacmap_test.cpp" "%HERE%wadload.cpp" "%HERE%slowsim.cpp" "%HERE%synth.cpp" "%SRC%\p_tacmap.cpp" "%SRC%\p_tacpath.cpp" "%SRC%\p_tacspots.cpp"
set ERR=%ERRORLEVEL%
popd
if %ERR%==0 echo %OUT%\tacmap_test.exe
exit /b %ERR%
