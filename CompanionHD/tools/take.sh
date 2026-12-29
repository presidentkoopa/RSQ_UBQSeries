#!/bin/bash
# the owner's files -> his Hideous Destructor guns. For this PC; elsewhere give the four files by hand.
cd "$(dirname "$0")" && python take_hd_guns.py "${1:-D:/DOOMWORK/RS_Survival_PLAY_3/HideousDestructor_5.0.1a.pk3}" "${2:-E:/DOOMWork/doom2.wad}" "${3:-D:/DOOMWORK/RS_Engine_survival/wadsrc/static/sprites/pista0.png}" "${4:-D:/DOOMWORK/RS_Survival_PLAY_3/RS_HideousModels.pk3}" $5
