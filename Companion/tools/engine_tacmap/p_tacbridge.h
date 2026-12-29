#pragma once
//==========================================================================
//
// [TACMAP] The engine's own way to the map of the level (p_tacmap.h).
//
// Scripts have zscript/tacmap.zs; this is the same door for C++: monsters (p_enemy.cpp) and bots (bots/b_move.cpp).
// Done in p_tacbridge.cpp.
//
//==========================================================================

#include "p_tacmap.h"

class AActor;
struct FLevelLocals;

// The map of this level, or null while nobody wants it or it is not ready. Null and not null on the same tic on every machine,
// so what is done with it may change the game. Only from the playsim.
Tac::Map *TacMap_Get(FLevelLocals *Level);

// Somebody has a use for it. Said again every tic he does.
void TacMap_Want(FLevelLocals *Level);

// His size, step and keys, and whether lines that stop monsters stop him. No climbing and no jumping: who can, says so himself.
Tac::Body TacMap_BodyOf(AActor *who);

// A number for him that is the same on every machine and nobody else's while he lives (Query::who, Claim::who). Never 0.
int TacMap_NumberOf(AActor *who);
