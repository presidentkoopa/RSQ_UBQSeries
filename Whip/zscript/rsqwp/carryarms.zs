// IN THE OTHER HAND THIS CARRIES THE ARMS (2027-01-01). QuestZDoom asks the weapon in the other hand, every frame, where each layer goes: a gun's moving parts, and the arms of RSQ Avatar's body. With one of this mod's things there nobody
// answered, and the arms fell back to pieces of the world, which trail the hand: you looked into two open cuffs. So it answers: the arms by the avatar's own service, and the gun's parts by the set's free hand, which this pushed out and
// which is still carried (RSQ ShieldSaw's way, its shield.zs). RSQ Avatar knows by this class's name that it may leave the arms here (own.zs ArmPieces)
class RSQWP_ArmsCarried : Object {}
mixin class RSQWP_CarryArms
{
	private ui transient Weapon caTheirs; private ui int caAt, caFor; private ui transient Service caBody; private ui transient bool caLooked;
	private ui Weapon CaHands()
	{
		if (!Owner) return null;
		if (caTheirs && caTheirs.Owner == Owner) return caTheirs;
		if (gametic == caAt) return null;
		caAt = gametic; caTheirs = null;
		for (let i = Owner.Inv; i; i = i.Inv)
		{
			let w = Weapon(i);
			if (!w || w == self) continue;
			String n = w.GetClassName();
			if (n == "RSQ_Hands" || (n.Length() > 9 && n.Mid(n.Length() - 9) == "_FreeHand")) { caTheirs = w; break; }
		}
		return caTheirs;
	}
	override Vector3 ModifyBobPivotLayer3D(int layer, double ticfrac)
	{
		if (caFor != 0 && caTheirs && caTheirs.Owner == Owner) return caTheirs.ModifyBobPivotLayer3D(caFor, ticfrac);
		return Super.ModifyBobPivotLayer3D(layer, ticfrac);
	}
	override Vector3, Vector3 ModifyBobLayer3D(Vector3 translation, Vector3 rotation, int layer, double ticfrac)
	{
		caFor = 0;
		let p = Owner ? Owner.player : null;
		if (!p || layer == PSP_WEAPON || layer == PSP_OFFHANDWEAPON) return translation, rotation;
		if (layer >= 71270 && layer <= 71276)                      // RSQ Avatar's armlayer.zs, RSQAV_ArmNow
		{
			if (!caLooked) { caLooked = true; let it = ServiceIterator.Find("RSQAV_ArmsService"); caBody = it.Next(); }
			if (!caBody || caBody.GetIntUI("solve", "", layer, ticfrac, self) == 0) return translation, rotation;
			return (caBody.GetDoubleUI("t", "", 0), caBody.GetDoubleUI("t", "", 1), caBody.GetDoubleUI("t", "", 2)), (caBody.GetDoubleUI("r", "", 0), caBody.GetDoubleUI("r", "", 1), caBody.GetDoubleUI("r", "", 2));
		}
		let ps = p.FindPSprite(layer);
		if (!ps || ps.Caller == self || p.OffhandWeapon != self) return translation, rotation;      // (its own layers stay where they are)
		let w = CaHands();
		if (!w) return translation, rotation;
		caFor = layer;
		Vector3 t, r;
		[t, r] = w.ModifyBobLayer3D(translation, rotation, layer, ticfrac);
		return t, r;
	}
}
