// RSQ Wheel -- WHAT IS LEFT OF THE SUPPORT FOR MODS THE OWNER HAS NO SETS FOR (2026-12-23).
//
// His card: of the Wheel's thirteen support files he ticked LegenDoom (it is in his load order); of the others: "i will
// make sets one day but i have none now", then "drop support for now". So the readers for DoomRL Arsenal, Doomablo,
// Pandemonia (with Anarchy and Insurrection), Guncaster, MetaDoom, BorderDoom, Combined Arms, Doom Infinite, Final Doomer
// and Lithium are out, with every row, color and stat the Wheel took from them (the data sheet, inspect and compare, the
// stat resolver, the card's tier color). They are in git's history up to this day for the day he makes sets:
// Wheel/zscript/wheel/wr_compat_<mod>.zs. LegenDoom's reader and the Model Swapper's page stand as they were.
//
// One class of theirs could be in a saved game (Lithium's latch, an item given to the player): it keeps its name, empty,
// so such a save still loads.
class wr_LithAcsBlocked : Inventory
{
	default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}
}
