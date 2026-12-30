// RSQ Companion: the guns of Weapons of Saturn in his hands, out of the set's own models. MADE BY tools/take_sets.py FROM Vanilla_Doom_VR_0.99.4_4K.pk3, Weapons_of_Saturn_VR_2.15.12_QuestZDoom.pk3, Weapons_of_Saturn_VR_2.19_RS_Engine_4K.pk3. DO NOT EDIT BY HAND: run the tool again.
// A piece as every other (body.zs), but its model is the loaded set's and is put on here: named in MODELDEF it would be a warning in the console for everybody without the set.
class RSQCO_SetPiece : RSQCO_GunPiece abstract
{
	const HOME = "models/wosf";
	override void BeginPlay() { Super.BeginPlay(); Dress(); }
	abstract void Dress();
	void Put(int i, Name what, Name skin) { A_ChangeModel("", i, HOME, what, i, HOME, skin); }
	// the light copy the set hangs in a holster. False: this build of the set has none
	bool Light(String stem)
	{
		if (Wads.CheckNumForFullName(HOME .. "/hung/" .. stem .. ".md3") < 0) return false;
		A_ChangeModel("", 0, HOME .. "/hung", stem .. ".md3", 0, HOME .. "/hung", stem .. ".png");
		return true;
	}
}
class RSQCO_SatBeretta : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_beretta")) return;
		A_ChangeModel('RSQCO_SatBerettaWhole');
		Put(0, "beretta_body.md3", "beretta.jpg");
		Put(1, "beretta_mag.md3", "beretta.jpg");
		Put(2, "beretta_charge.md3", "beretta.jpg");
		Put(3, "beretta_trigger.md3", "beretta.jpg");
		Put(4, "beretta_tube.md3", "beretta.jpg");
		Put(5, "beretta_lever.md3", "beretta.jpg");
		Put(6, "beretta_floor_barrel.md3", "part_berettabarrel.jpg");
		Put(7, "beretta_floor_front.md3", "part_berettafront.jpg");
		Put(8, "beretta_floor_stock.md3", "part_berettastock.jpg");
		Put(9, "beretta_floor_top.md3", "part_berettasight.jpg");
	}
}
class RSQCO_SatBerettaWhole : RSQCO_GunPiece {}
class RSQCO_SatBerettaFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "beretta_flash.md3", "beretta_flash.jpg"); }
}
class RSQCO_SatColt : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_colt")) return;
		A_ChangeModel('RSQCO_SatColtWhole');
		Put(0, "colt_body.md3", "colt.jpg");
		Put(1, "colt_mag.md3", "colt.jpg");
		Put(2, "colt_charge.md3", "colt.jpg");
		Put(3, "colt_trigger.md3", "colt.jpg");
		Put(4, "colt_tube.md3", "colt.jpg");
		Put(5, "colt_lever.md3", "colt.jpg");
		Put(6, "colt_floor_barrel.md3", "part_coltbarrel.jpg");
		Put(7, "colt_floor_front.md3", "part_coltfront.jpg");
		Put(8, "colt_floor_stock.md3", "part_coltstock.jpg");
		Put(9, "colt_floor_top.md3", "part_coltsight.jpg");
	}
}
class RSQCO_SatColtWhole : RSQCO_GunPiece {}
class RSQCO_SatColtFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "colt_flash.md3", "colt_flash.jpg"); }
}
class RSQCO_SatSchmeisser : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_schmeisser")) return;
		A_ChangeModel('RSQCO_SatSchmeisserWhole');
		Put(0, "schmeisser_body.md3", "schmeisser.jpg");
		Put(1, "schmeisser_mag.md3", "schmeisser.jpg");
		Put(2, "schmeisser_bolt.md3", "schmeisser.jpg");
		Put(3, "schmeisser_charge.md3", "schmeisser.jpg");
		Put(4, "schmeisser_trigger.md3", "schmeisser.jpg");
		Put(5, "schmeisser_sway0.md3", "schmeisser.jpg");
		Put(6, "schmeisser_sway1.md3", "schmeisser.jpg");
		Put(7, "schmeisser_sway2.md3", "schmeisser.jpg");
		Put(8, "schmeisser_floor_barrel.md3", "part_schmeisserbarrel.jpg");
		Put(9, "schmeisser_floor_front.md3", "part_schmeisserfront.jpg");
		Put(10, "schmeisser_floor_stock.md3", "part_schmeisserstockfolded.jpg");
		Put(11, "schmeisser_floor_top.md3", "part_schmeissersightleaf.jpg");
	}
}
class RSQCO_SatSchmeisserWhole : RSQCO_GunPiece {}
class RSQCO_SatSchmeisserFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "schmeisser_flash.md3", "schmeisser_flash.jpg"); }
}
class RSQCO_SatRiot : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_riot")) return;
		A_ChangeModel('RSQCO_SatRiotWhole');
		Put(0, "riot_body.md3", "riot.jpg");
		Put(1, "riot_bolt.md3", "riot.jpg");
		Put(2, "riot_charge.md3", "riot.jpg");
		Put(3, "riot_trigger.md3", "riot.jpg");
		Put(4, "riot_tube.md3", "riot.jpg");
		Put(5, "riot_sway0.md3", "riot.jpg");
		Put(6, "riot_sway1.md3", "riot.jpg");
		Put(7, "riot_floor_barrel.md3", "part_riotbarrel.jpg");
		Put(8, "riot_floor_front.md3", "part_riotfront.jpg");
		Put(9, "riot_floor_stock.md3", "part_riotstock.jpg");
		Put(10, "riot_floor_top.md3", "part_riotsight.jpg");
	}
}
class RSQCO_SatRiotWhole : RSQCO_GunPiece {}
class RSQCO_SatRiotFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "riot_flash.md3", "riot_flash.jpg"); }
}
class RSQCO_SatCoach : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_coach")) return;
		A_ChangeModel('RSQCO_SatCoachWhole');
		Put(0, "coach_body.md3", "coach.jpg");
		Put(1, "coach_mag.md3", "coach.jpg");
		Put(2, "coach_charge.md3", "coach.jpg");
		Put(3, "coach_trigger.md3", "coach.jpg");
		Put(4, "coach_sway0.md3", "coach.jpg");
		Put(5, "coach_sway1.md3", "coach.jpg");
		Put(6, "coach_floor_barrel.md3", "part_coachbarrel.jpg");
		Put(7, "coach_floor_front.md3", "part_coachfront.jpg");
		Put(8, "coach_floor_stock.md3", "part_coachstock.jpg");
	}
}
class RSQCO_SatCoachWhole : RSQCO_GunPiece {}
class RSQCO_SatCoachFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "coach_flash.md3", "coach_flash.jpg"); }
}
class RSQCO_SatMaschine : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_maschine")) return;
		A_ChangeModel('RSQCO_SatMaschineWhole');
		Put(0, "maschine_body.md3", "maschine.jpg");
		Put(1, "maschine_mag.md3", "maschine.jpg");
		Put(2, "maschine_bolt.md3", "maschine.jpg");
		Put(3, "maschine_charge.md3", "maschine.jpg");
		Put(4, "maschine_trigger.md3", "maschine.jpg");
		Put(5, "maschine_sway0.md3", "maschine.jpg");
		Put(6, "maschine_sway1.md3", "maschine.jpg");
		Put(7, "maschine_floor_barrel.md3", "part_maschinebarrel.jpg");
		Put(8, "maschine_floor_front.md3", "part_maschinefront.jpg");
		Put(9, "maschine_floor_stock.md3", "part_maschinestock.jpg");
		Put(10, "maschine_floor_top.md3", "part_maschinesight.jpg");
	}
}
class RSQCO_SatMaschineWhole : RSQCO_GunPiece {}
class RSQCO_SatMaschineFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "maschine_flash.md3", "maschine_flash.jpg"); }
}
class RSQCO_SatRotary : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_rotary")) return;
		A_ChangeModel('RSQCO_SatRotaryWhole');
		Put(0, "rotary_body.md3", "rotary.jpg");
		Put(1, "rotary_mag.md3", "rotary.jpg");
		Put(2, "rotary_trigger.md3", "rotary.jpg");
		Put(3, "rotary_spin.md3", "rotary.jpg");
		Put(4, "rotary_tube.md3", "rotary.jpg");
		Put(5, "rotary_sway0.md3", "rotary.jpg");
		Put(6, "rotary_floor_barrel.md3", "part_rotarybarrel.jpg");
		Put(7, "rotary_floor_front.md3", "part_rotaryfront.jpg");
		Put(8, "rotary_floor_stock.md3", "part_rotarystock.jpg");
		Put(9, "rotary_floor_top.md3", "part_rotarysight.jpg");
	}
}
class RSQCO_SatRotaryWhole : RSQCO_GunPiece {}
class RSQCO_SatRotaryFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "rotary_flash.md3", "rotary_flash.jpg"); }
}
class RSQCO_SatSaturnV : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_saturnv")) return;
		A_ChangeModel('RSQCO_SatSaturnVWhole');
		Put(0, "saturnv_body.md3", "saturnv.jpg");
		Put(1, "saturnv_mag.md3", "saturnv.jpg");
		Put(2, "saturnv_trigger.md3", "saturnv.jpg");
		Put(3, "saturnv_spin.md3", "saturnv.jpg");
		Put(4, "saturnv_sway0.md3", "saturnv.jpg");
		Put(5, "saturnv_floor_barrel.md3", "part_saturnvbarrel.jpg");
		Put(6, "saturnv_floor_front.md3", "part_saturnvfront.jpg");
		Put(7, "saturnv_floor_stock.md3", "part_saturnvstock.jpg");
		Put(8, "saturnv_floor_top.md3", "part_saturnvsight.jpg");
	}
}
class RSQCO_SatSaturnVWhole : RSQCO_GunPiece {}
class RSQCO_SatSaturnVFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "saturnv_flash.md3", "saturnv_flash.jpg"); }
}
class RSQCO_SatNova : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_nova")) return;
		A_ChangeModel('RSQCO_SatNovaWhole');
		Put(0, "nova_body.md3", "nova.jpg");
		Put(1, "nova_mag.md3", "nova.jpg");
		Put(2, "nova_trigger.md3", "nova.jpg");
		Put(3, "nova_sway0.md3", "nova.jpg");
		Put(4, "nova_sway1.md3", "nova.jpg");
		Put(5, "nova_floor_barrel.md3", "part_novabarrel.jpg");
		Put(6, "nova_floor_front.md3", "part_novafront.jpg");
		Put(7, "nova_floor_stock.md3", "part_novastock.jpg");
		Put(8, "nova_floor_top.md3", "part_novasight.jpg");
	}
}
class RSQCO_SatNovaWhole : RSQCO_GunPiece {}
class RSQCO_SatNovaFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "nova_flash.md3", "nova_flash.jpg"); }
}
class RSQCO_SatTitan : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_titan")) return;
		A_ChangeModel('RSQCO_SatTitanWhole');
		Put(0, "titan_body.md3", "titan.jpg");
		Put(1, "titan_mag.md3", "titan.jpg");
		Put(2, "titan_trigger.md3", "titan.jpg");
		Put(3, "titan_sway0.md3", "titan.jpg");
		Put(4, "titan_sway1.md3", "titan.jpg");
		Put(5, "titan_sway2.md3", "titan.jpg");
		Put(6, "titan_floor_barrel.md3", "part_titanbarrel.jpg");
		Put(7, "titan_floor_front.md3", "part_titanfront.jpg");
		Put(8, "titan_floor_stock.md3", "part_titanstock.jpg");
		Put(9, "titan_floor_top.md3", "part_titansight.jpg");
	}
}
class RSQCO_SatTitanWhole : RSQCO_GunPiece {}
class RSQCO_SatTitanFlash : RSQCO_SetPiece
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Dress() { Put(0, "titan_flash.md3", "titan_flash.jpg"); }
}
class RSQCO_SatSaw : RSQCO_SetPiece
{
	override void Dress()
	{
		if (Light("hung_saw")) return;
		A_ChangeModel('RSQCO_SatSawWhole');
		Put(0, "saw_body.md3", "saw.jpg");
		Put(1, "saw_charge.md3", "saw.jpg");
		Put(2, "saw_trigger.md3", "saw.jpg");
		Put(3, "saw_spin.md3", "saw.jpg");
		Put(4, "saw_sway0.md3", "saw.jpg");
		Put(5, "saw_sway1.md3", "saw.jpg");
		Put(6, "saw_sway2.md3", "saw.jpg");
		Put(7, "saw_floor_barrel.md3", "part_sawbarrel.jpg");
		Put(8, "saw_floor_front.md3", "part_sawfront.jpg");
		Put(9, "saw_floor_stock.md3", "part_sawstock.jpg");
	}
}
class RSQCO_SatSawWhole : RSQCO_GunPiece {}
