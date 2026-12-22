// THE SLAYER'S ARMS DRAWN WITH HIS HANDS, on Brutal Doom's guns too (2026-12-22, the owner: "Fix it, get push access").
//
// His forearm and upper arm are layers of the body's own pieces (RSQ_Avatar's armlayer.zs ByPieces). The engine asks the OFF-HAND weapon where a layer
// goes that is not the ready weapon's, every frame: that is BD22 VR Reloaded's RSQ_Hands, which asks whoever has signed up as its guest
// (rsq/guest.zs there, 3.0.6.17). This is the guest: it hands the question to the Avatar.
class RSQAV_BD22Arms : RSQ_LayerGuest
{
	override Vector3, Vector3 Place(Weapon hands, int layer, double f)
	{
		Vector3 t, r;
		[t, r] = RSQAV_ArmNow.Place3D(hands, layer, f);
		return t, r;
	}
}
