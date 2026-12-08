@echo off
rem Model looks test on your QuestZDoom 17.3 in VR (vr_mode 10, backend 0). Hands-free: nothing to type.
rem A tour runs by itself: every 30 seconds it moves to the next look and prints its name in front of you.
rem   1-4  the 15 shaders, four at a time, on a gun and a sphere (put in front of wherever you face)
rem   5    shader demos (flash dummy, dissolve loop, heat levels)
rem   6-13 outline shells, hit flash, tier auras, deaths, recolours, power-up gun (2 stops), dissolve steps
rem   then it starts over. Quit the game when you are done.
rem If QZD closes at load with a shader error, send Claude E:\DOOMWork\qzdoom-17-3-Windows-64bit\questzdoom.log
set ML=E:\DOOMWork\_modellooks
cd /d E:\DOOMWork\qzdoom-17-3-Windows-64bit
qzdoom.exe -iwad E:\DOOMWork\doom2.wad -file "%ML%\RS_ModelLooksDemo.pk3" "%ML%\RS_ModelLooksShaders.pk3" "%ML%\rsqt_tour.pk3" ^
 +vid_preferbackend 0 ^
 +vr_mode 10 ^
 +vid_vsync false ^
 +vr_joy_mode 1 ^
 +use_joystick true ^
 +joy_xinput true ^
 +vid_fullscreen 0 ^
 +vid_defheight 1400 ^
 +vid_defwidth 1400 ^
 +vid_scalemode 0 ^
 +rs_demo 99 ^
 +rsqt_secs 30 ^
 +god ^
 +map map01
