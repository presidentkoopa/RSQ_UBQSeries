// RSQ Controls: A JUMP FROM ANY HEAD HEIGHT (2026-12-15, owner 06:09: "why can i not jump in your map that requires me
// to jump"). His log: the jump button arrives (BT_JUMP), the level allows jumping, he is on the ground, and four tics
// later he is still on it. QuestZDoom 17.3's own jump (qzdoom.pk3 zscript/actors/player/player.zs CheckJump, line 1520)
// does this first:
//     if (player.crouchfactor < 0.75) { player.crouching = 1; }   // "Jumping while crouching will force an un-crouch but not jump"
// and RSQ Controls turns NATURAL CROUCH on (vr_crouch_use_button false, the layout's [CVars]): the crouch factor is then
// your headset's height over your standing height, with no button to let go of. Sit down, or stand a quarter under the
// height the engine has for you, and every jump press is swallowed: there is nothing to un-crouch.
// So when the engine has refused a jump for that reason alone, the jump is made here, as CheckJump makes it (JumpZ, the
// best PowerHighJump, "*jump"). A crouch BUTTON held is still the engine's rule: that player can let go of it.
// Play code, every map (the series' maps ask for jumps too); it reads only the player's own synced state.
class RSQCT_LowJump : EventHandler
{
	override void WorldTick()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			let p = players[i];
			let mo = p.mo;
			if (!mo || p.health <= 0 || p.playerstate != PST_LIVE) continue;
			if (!(p.cmd.buttons & BT_JUMP) || (p.cmd.buttons & BT_CROUCH)) continue;
			if (p.crouchfactor >= 0.75) continue;                       // the engine's own jump has this one
			if (mo.waterlevel >= 2 || mo.bNoGravity) continue;            // (it swims or flies up instead)
			if (!level.IsJumpingAllowed() || !p.onground || p.jumpTics != 0) continue;
			double jv = mo.JumpZ * 35.0 / TICRATE;
			double fac = 0;
			for (let it = mo.Inv; it; it = it.Inv)
			{
				let hj = PowerHighJump(it);
				if (hj && hj.Strength > fac) fac = hj.Strength;
			}
			if (fac > 0) jv *= fac;
			mo.Vel.Z += jv;
			mo.bOnMobj = false;
			p.jumpTics = -1;
			mo.A_StartSound("*jump", CHAN_BODY);
		}
	}
}
