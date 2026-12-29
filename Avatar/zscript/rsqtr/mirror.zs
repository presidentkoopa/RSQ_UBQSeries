// THE MIRROR (rsqtr_mirror): see yourself wearing the rig.
//
// You can look down at your hips, but never at your own shoulders or back. So a copy of you stands in front of you: the torso, every region's sphere, what
// each region holds, and your two hands, moving as you move.
//
// HANDS, NOT SPHERES (2026-12-14, the owner's Tutorial notes 1 and 17: "show hands on the player mirror, not green spheres";
// "with hands on it, it can show what each room expects of the player"): with Brutal Doom VR's FBX hand loaded (the
// ghost hand's mesh, ghost.zs HAND_MD3), each hand in the mirror is that hand, posed where your controller is
// (RSQTR_GhostHand.PoseAt on an unseen copy, mHandSrc) and then reflected whole (Reflect: the pose turned in the plane
// and the mesh flipped, so the copy is the other hand, as a mirror shows it); the ghost hand's own move (Show Me, the
// Tutorial's booths) is reflected into the mirror the same way while it plays. Without that mesh, and on the Wheel's
// web view, the hands stay the small green spheres they were.
//   rsqtr_mirror       0 off, 1 while moving the regions (the default), 2 always
//   rsqtr_mirror_view  0 your front, as a mirror shows it (reach for your right shoulder
//                        and the mirrored hand goes to the mirrored shoulder)
//                      1 your back, as someone behind you sees it (left is on the left)
//                      2 both, side by side (front on the left, back on the right)
//   rsqtr_mirror_m     metres from your eyes to it
//
// Copies only (this machine's own actors, like the rings): no camera texture, nothing
// rendered twice. The front view reflects positions and headings; a mesh is not turned
// inside out, so a gun's left side shows where its right side would.
//
// THE WEB'S MIRROR (RSQ Wheel's "Web View: Mirror", owner 2026-11-07 10:32): the same front view, drawn small on the
// Wheel's holster web panel, asked by name (RSQTR_RigService "mirror.web", hooks.zs). A third view, `web`: every copy is
// carried from your body (its yaw, from your eyes) onto the panel, reflected as the front view is (you see your left on
// your left), shrunk so the highest and lowest gun holsters land where the Wheel asks, its front at the panel's middle.
class RSQTR_MirrorView play
{
	Actor mAv[RSQAV_Handler.P_COUNT], mAvPulse[RSQAV_Handler.P_COUNT];     // this body's own pieces and its red low-health copies (RSQ Avatar, 2026-12-21: the rig's torso and helmet are not in this mod)
	Actor mMark[RSQTR_Region.N];
	Actor mIcon[RSQTR_Region.N];
	Actor mHand[2];
	// THE GUN IN EACH HAND (2026-12-14, the owner: "it would be helpful to have an actual weapon showing in hand on the
	// mirror"): the held gun's own pickup, unseen by play (no pickup, no gravity, no collision), at the copy's hand
	Actor mGun[2];
	class<Actor> mGunCls[2];
	// THE HELD GUN AS YOU HOLD IT (owner 2026-12-15 03:42: "it would be extremely helpful if we could see weapons in hand
	// in mirror"): a set whose guns are models (BD22 VR Reloaded, the saber) has a stand-in for every held layer, at the
	// controller, in the layer's own frame (mirrorbody.zs RSQTR_HeldShow); the copy wears each one's image, reflected in
	// the front view as a hand is (Reflect) and carried over in the back view. A hand with a stand-in drops the pickup
	// above; a gun drawn as a flat sprite has none and keeps the pickup.
	Array<RSQTR_HeldShow> mHeld;
	RSQTR_HeldShow Held(RSQTR_HeldShow m, RSQTR_HeldShow s)
	{
		if (!m || m.bDestroyed)
		{
			m = RSQTR_HeldShow(Actor.Spawn("RSQTR_HeldShow", head));
			if (!m) return null;
			m.bONLYVISIBLEINMIRRORS = false;     // the copy IS the mirror
		}
		if (m.wearing != s.wearing)
		{
			m.wearing = s.wearing;
			m.A_ChangeModel(s.wearing);
			m.SetModelFlag(MDL_USEACTORPITCH | MDL_USEACTORROLL);
		}
		m.sprite = s.sprite;
		m.frame = s.frame;
		Vector3 F, L, U;
		[F, L, U] = RSQTR_Fit.Basis(s.angle, s.pitch, s.roll);
		double sy = s.Scale.Y;
		if (!back) { F = Refl(F); L = Refl(L); sy = -sy; }
		m.Face(F, L, false);
		m.Scale = (s.Scale.X, sy);
		RSQTR_Carry.Put(m, Map(s.pos));
		m.Alpha = s.Alpha;
		m.bINVISIBLE = false;
		return m;
	}
	// THE REST OF WHAT YOU WEAR (11-03, the owner: "the torso rig will need to always show cigarette, whip, grenade, sabers,
	// shieldsaw"): the grenade beside the ammo pouch (rig.nadeShow), the cigarettes in the pocket (RSQTR_Cig.packShow) and RSQ
	// ShieldSaw's shield on your back (its SSQ_Prop, found by name within EXTRA_NEAR of you). The stowed guns, sabers,
	// whip and flare are icon[] above.
	const NEXTRA = 8;
	const EXTRA_NEAR = 1.5;    // metres
	const MIRROR_MARK = 0x52534D52;
	Actor mExtra[NEXTRA];
	// 2026-12-12 code read: the SSQ_Prop search walked every thinker in the map every tic while the mirror was up (a
	// class-filtered ThinkerIterator still visits them all: Mirror Always on a Brutal Doom map full of gibs and casings).
	// The shield found is kept while it is still shown and near; a new search runs at most once a second (SHIELD_SCAN).
	const SHIELD_SCAN = 35;    // tics
	Actor shieldKeep;
	int shieldScanAt;          // level.maptime of the last search (+1; 0 never)

	// The plane: a point on it, its normal (the body's forward), the body's yaw; `back`
	// shows the rig turned to face away instead of reflected; `side` shifts it to the left.
	Vector2 plane, n;
	double yaw, side;
	Vector3 head;
	bool back;

	// the web's view (RSQ Wheel's panel): body frame (bF forward, bL left, up) from `anchor`, onto the panel's frame (wN
	// toward your eyes, wRt right, wUp up) at wO, shrunk by wk
	bool web;
	double wk;
	Vector3 anchor, bF, bL, wO, wN, wRt, wUp;

	// RS Engine draws its own body here, holsters, hands and guns with it (enginemirror.zs): which of its copies this view is, and whether it stood here last tic
	int slot;
	bool engineOn;

	Vector3 WebMap(Vector3 v)
	{
		Vector3 d = v - anchor;
		return wO + (wN * (d dot bF) - wRt * (d dot bL) + wUp * d.z) * wk;
	}
	Vector3 WebDir(Vector3 v) { return wN * (v dot bF) - wRt * (v dot bL) + wUp * v.z; }

	// HOW TO PLAY'S SHOW ON MY BODY (ghost.zs litPlace): the places with no ring are lit in the mirror only: the lips and the
	// cigarette pocket (litPt, a ring each), and the hands (litHand 1 main, 2 off, 3 both: their spheres drawn bigger)
	const LIT_N = 2;
	Actor mLit[LIT_N];
	Vector3 litPt[LIT_N];
	int litN, litHand;

	// the hands as hands (2026-12-14): each hand's pose (unseen), its reflection, and the ghost hand's two reflected
	RSQTR_GhostHand mHandSrc[2], mHandM[2], mDemoM[2];
	int handMesh;              // 0 not looked yet, 1 the FBX hand is loaded, 2 it is not
	const HAND_MIRROR_ALPHA = 0.85;

	// a direction reflected in the mirror's plane (n is its normal, level)
	Vector3 Refl(Vector3 v) { return (v.xy - n * (2 * (v.xy dot n)), v.z); }

	// m made the mirror image of src (a posed hand): the front view reflects it whole, its forward and left reflected and
	// the mesh flipped up and down (Scale.Y, which GZDoom applies to a model's height) so the frame stays a turn: a right
	// hand shows as a left one. Its origin is reflected as it is, since the mesh's offset from it turns with it. The back
	// view only carries it over (Map), as every other copy.
	void Reflect(RSQTR_GhostHand m, Actor src, double alpha)
	{
		Vector3 F, L, U;
		[F, L, U] = RSQTR_Fit.Basis(src.angle, src.pitch, src.roll);
		double sy = src.Scale.Y;
		if (!back)
		{
			F = Refl(F);
			L = Refl(L);
			sy = -sy;
		}
		m.angle = atan2(F.y, F.x);
		m.pitch = -asin(clamp(F.z, -1.0, 1.0));
		Vector3 F0, L0, U0;
		[F0, L0, U0] = RSQTR_Fit.Basis(m.angle, m.pitch, 0);
		m.roll = atan2(L dot U0, L dot L0);
		m.Scale = (src.Scale.X, sy);
		RSQTR_Carry.Put(m, Map(src.pos));
		m.A_SetRenderStyle(alpha, STYLE_Translucent);
		m.bINVISIBLE = false;
		m.liveTo = level.maptime + 1;
	}
	// a mirror hand wears the FBX hand the first time (PoseAt does it), whatever pose it gets then
	RSQTR_GhostHand MirrorHand(RSQTR_GhostHand m, PlayerPawn pmo)
	{
		if (!m) m = RSQTR_GhostHand(Actor.Spawn("RSQTR_GhostHand", head));
		if (m && !m.worn) m.PoseAt(pmo.AttackPos, pmo.AttackAngle, pmo.AttackPitch, -pmo.AttackRoll, RSQTR_Body.LeftHanded(), (0, 0, 0));
		return m;
	}

	Vector3 Map(Vector3 v)
	{
		if (web) return WebMap(v);
		Vector2 lft = (-n.y, n.x);
		Vector2 xy;
		if (back) xy = v.xy + n * (2 * ((plane - head.xy) dot n));   // carried out to where the mirror image stands
		else xy = v.xy - n * (2 * ((v.xy - plane) dot n));          // reflected in the plane
		return (xy + lft * side, v.z);
	}
	double MapAngle(double a) { return back ? a : 2 * yaw + 180 - a; }
	double MapRoll(double r) { return back ? r : -r; }

	Actor Copy(Actor m, Actor src, class<Actor> wear = null)
	{
		if (!src || src.bINVISIBLE)
		{
			if (m) m.bINVISIBLE = true;
			return m;
		}
		if (!wear) wear = src.GetClass();
		if (m && m.GetClass() != wear) { m.Destroy(); m = null; }
		if (!m) m = Actor.Spawn(wear, src.pos);
		if (!m) return null;
		let si = RSQTR_Icon(src), mi = RSQTR_Icon(m);
		if (si && mi && si.wearing != "") mi.Wear(si.wearing, si.Scale.X, si.Alpha);
		let sn = RSQTR_NadeShow(src), mn = RSQTR_NadeShow(m);
		if (sn && mn) mn.Mimic(sn);
		RSQTR_Carry.Put(m, Map(src.pos));
		if (web)
		{
			// reflected as the front view is: forward and up carried over, left made from them (the mesh is not turned
			// inside out)
			Vector3 sF, sL, sU;
			[sF, sL, sU] = RSQTR_Fit.Basis(src.angle, src.pitch, src.roll);   // an actor's roll is drawn as Basis's (rig.zs Icon.Fit, fitcal 11-24)
			Vector3 F = WebDir(sF), U = WebDir(sU);
			Vector3 L = U cross F;
			m.angle = atan2(F.y, F.x);
			m.pitch = -asin(clamp(F.z, -1.0, 1.0));
			Vector3 F0, L0, U0;
			[F0, L0, U0] = RSQTR_Fit.Basis(m.angle, m.pitch, 0);
			m.roll = atan2(L dot U0, L dot L0);
		}
		else
		{
			m.angle = MapAngle(src.angle);
			m.pitch = src.pitch;
			m.roll = MapRoll(src.roll);
		}
		// A model drawn off its own origin (a held model's grip offset) cannot be reflected by its
		// origin alone: the mesh is not turned inside out, so its side offset would land on the
		// wrong side. Its middle is reflected instead, and the offset applied in the copy's turn.
		if (si && si.hasOff)
		{
			Vector3 F, L, U;
			[F, L, U] = RSQTR_Fit.Basis(m.angle, m.pitch, m.roll);
			Vector3 od = F * si.cOff.x + L * si.cOff.y + U * si.cOff.z;
			if (si.tall) od.z /= RSQTR_Body.Ps();
			RSQTR_Carry.Put(m, Map(si.placed) - od * (web ? wk : 1.0));
		}
		m.sprite = src.sprite;
		m.frame = src.frame;
		m.Scale = src.Scale * (web ? wk : 1.0);
		m.A_SetRenderStyle(src.Alpha, src.GetRenderStyle());
		m.Translation = src.Translation;
		m.SetShade(src.fillcolor);
		m.bINVISIBLE = false;
		return m;
	}

	void Update(PlayerPawn pmo, RSQTR_Rig rig)
	{
		// THE BODY IN THIS MIRROR IS RSQ AVATAR'S OWN (2026-12-21). A piece kept out of your own view (its cull, or the head and
		// collar, which only mirrors show) is still a piece of the body: the copy IS the mirror, so it is always drawn.
		let av = RSQAV_Handler(RSQTR_CvKeep.Handler("RSQAV_Handler"));
		int eng = RSQTR_EngineMirror.Show(self, pmo);
		engineOn = eng != 0;
		for (int i = 0; i < RSQAV_Handler.P_COUNT; i++)
		{
			// the chest's two holsters hang off the middle of the torso and a copy's mesh is not turned inside out: seen from the front each wears the other's
			class<Actor> wear = null;
			if ((web || !back) && i == RSQAV_Handler.P_CHEST_R) wear = "RSQAV_ChestL";
			if ((web || !back) && i == RSQAV_Handler.P_CHEST_L) wear = "RSQAV_ChestR";
			mAv[i] = Copy(mAv[i], av ? av.parts[i] : null, wear);
			if (mAv[i]) mAv[i].bONLYVISIBLEINMIRRORS = false;
			mAvPulse[i] = Copy(mAvPulse[i], av ? av.pulse[i] : null);
			if (mAvPulse[i]) mAvPulse[i].bONLYVISIBLEINMIRRORS = false;
		}
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			mMark[r] = Copy(mMark[r], rig.marker[r]);
			// (a gun on a bone of the engine's body is on the engine's copy of it)
			let ic = RSQTR_Icon(rig.icon[r]);
			mIcon[r] = Copy(mIcon[r], engineOn && ic && ic.hung ? null : rig.icon[r]);
		}
		Actor src[NEXTRA];
		int ns = 0;
		src[ns++] = rig.nadeShow;
		let cig = RSQTR_Cig.Get();
		for (int k = 0; k < RSQTR_Cig.PACK_SHOWN; k++) src[ns++] = cig ? cig.packShow[k] : null;
		Name sn = 'SSQ_Prop';
		class<Actor> sc = sn;
		Actor shield = null;
		Vector3 mid = pmo.pos + (0, 0, pmo.height * 0.5);
		if (!sc) shieldKeep = null;
		else if (shieldKeep && !shieldKeep.bINVISIBLE && RSQTR_Body.RoomMetres(shieldKeep.pos, mid) < EXTRA_NEAR) shield = shieldKeep;
		else
		{
			shieldKeep = null;
			int now = level.maptime + 1;
			if (shieldScanAt == 0 || now - shieldScanAt >= SHIELD_SCAN || now < shieldScanAt)
			{
				shieldScanAt = now;
				let it = ThinkerIterator.Create(sc);
				Actor a;
				while (a = Actor(it.Next())) if (!a.bINVISIBLE && RSQTR_Body.RoomMetres(a.pos, mid) < EXTRA_NEAR) { shield = a; break; }
				shieldKeep = shield;
			}
		}
		src[ns++] = shield;
		for (int k = 0; k < 2; k++) src[ns++] = rig.fnfMark[k];    // RSQ FlashFlare's pocket and clip spheres (rig.zs DrawFnFMarkers)
		for (int k = 0; k < NEXTRA; k++)
		{
			mExtra[k] = Copy(mExtra[k], k < ns ? src[k] : null);
			if (mExtra[k]) mExtra[k].special2 = MIRROR_MARK;    // a copy of another mod's class: ClearLocalMarks knows it by this
		}
		if (handMesh == 0)
			handMesh = (Wads.CheckNumForFullName(RSQTR_Ghost.HAND_MD3) >= 0 && Wads.CheckNumForFullName(RSQTR_Ghost.HAND_PNG) >= 0) ? 1 : 2;
		bool meshHands = handMesh == 1 && !web;
		// what the hands hold, as models (Held above)
		bool model[2];
		int nh = 0;
		let mb = web || engineOn ? null : RSQTR_MirrorBody(RSQTR_CvKeep.Handler("RSQTR_MirrorBody"));
		for (int i = 0; mb && i < mb.shows.Size(); i++)
		{
			let s = mb.shows[i];
			if (!s || s.bDestroyed || !s.used || s.bINVISIBLE) continue;
			if (nh >= mHeld.Size()) mHeld.Push(null);
			mHeld[nh] = Held(mHeld[nh], s);
			if (!mHeld[nh]) continue;
			model[s.offHand ? 1 : 0] = true;
			nh++;
		}
		for (int i = nh; i < mHeld.Size(); i++) if (mHeld[i] && !mHeld[i].bDestroyed) mHeld[i].bINVISIBLE = true;
		for (int h = 0; h < 2; h++)
		{
			Weapon hw = (pmo.player && !web && !model[h]) ? (h == 0 ? pmo.player.ReadyWeapon : pmo.player.OffhandWeapon) : null;
			// (the engine has a model of it in the hand already, or there is only a hand there, and the body has its own)
			if (engineOn && hw && ((eng & (h == 0 ? RSQTR_EngineMirror.MAIN : RSQTR_EngineMirror.OFF)) || RSQAV_Own.OnlyAHand(hw))) hw = null;
			class<Actor> hc = null;
			if (hw) hc = hw.GetClass();
			if (mGun[h] && (mGunCls[h] != hc || mGun[h].bDestroyed)) { if (!mGun[h].bDestroyed) mGun[h].Destroy(); mGun[h] = null; }
			if (hc && !mGun[h])
			{
				mGun[h] = Actor.Spawn(hc, head, NO_REPLACE);
				mGunCls[h] = hc;
				if (mGun[h])
				{
					mGun[h].bSPECIAL = false; mGun[h].bNOGRAVITY = true; mGun[h].bNOINTERACTION = true; mGun[h].bCOUNTITEM = false;
					mGun[h].A_ChangeLinkFlags(1, 1);
					mGun[h].special2 = MIRROR_MARK;
				}
			}
			if (mGun[h]) { RSQTR_Carry.Put(mGun[h], Map(RSQTR_Body.Hand(pmo, h)) - (0, 0, 6)); mGun[h].bINVISIBLE = false; }
			bool lit = litHand == 3 || litHand == h + 1;
			// the engine's body has its hands: only a place that is being shown gets its sphere
			if (engineOn && !lit)
			{
				if (mHandM[h]) mHandM[h].bINVISIBLE = true;
				if (mHand[h]) mHand[h].bINVISIBLE = true;
				continue;
			}
			if (meshHands && !engineOn)
			{
				// the hand, posed where the controller is (unseen: your own is there), then reflected; a lit hand (Show On
				// My Body's hands) is drawn solid
				bool lh = RSQTR_Body.LeftHanded();
				if (!mHandSrc[h]) mHandSrc[h] = RSQTR_GhostHand(Actor.Spawn("RSQTR_GhostHand", head));
				mHandM[h] = MirrorHand(mHandM[h], pmo);
				let src = mHandSrc[h];
				if (src && mHandM[h])
				{
					if (h == 0) src.PoseAt(pmo.AttackPos, pmo.AttackAngle, pmo.AttackPitch, -pmo.AttackRoll, lh, (0, 0, 0));
					else src.PoseAt(pmo.OffhandPos, pmo.OffhandAngle, pmo.OffhandPitch, -pmo.OffhandRoll, !lh, (0, 0, 0));
					src.bINVISIBLE = true;
					src.liveTo = 0;
					Reflect(mHandM[h], src, (litHand == 3 || litHand == h + 1) ? 1.0 : HAND_MIRROR_ALPHA);
				}
				if (mHand[h]) mHand[h].bINVISIBLE = true;
				continue;
			}
			if (mHandM[h]) mHandM[h].bINVISIBLE = true;
			if (!mHand[h]) mHand[h] = Actor.Spawn("RSQTR_Marker", head);
			if (!mHand[h]) continue;
			RSQTR_Carry.Put(mHand[h], Map(RSQTR_Body.Hand(pmo, h)));
			double s = 0.035 * RSQTR_Body.Upm() * (web ? wk : 1.0) * (lit ? 2.5 : 1.0);
			mHand[h].Scale = (s, s);
			mHand[h].frame = RSQTR_Rig.MarkerFrame(true, 1);
			mHand[h].Alpha = 0.9;
			mHand[h].bINVISIBLE = false;
		}
		// the ghost hand's move (Show Me, the Tutorial's booths), reflected while it plays
		RSQTR_Ghost gh = rig ? rig.ghost : null;
		for (int g = 0; g < 2; g++)
		{
			RSQTR_GhostHand gsrc = gh ? (g == 0 ? gh.hand : gh.offHand) : null;
			bool playing = meshHands && gsrc && !gsrc.bDestroyed && !gsrc.bINVISIBLE && gsrc.liveTo >= level.maptime;
			if (!playing) { if (mDemoM[g]) mDemoM[g].bINVISIBLE = true; continue; }
			mDemoM[g] = MirrorHand(mDemoM[g], pmo);
			if (mDemoM[g]) Reflect(mDemoM[g], gsrc, RSQTR_Ghost.HAND_ALPHA + 0.25);
		}
		for (int k = 0; k < LIT_N; k++)
		{
			if (k >= litN) { if (mLit[k]) mLit[k].bINVISIBLE = true; continue; }
			if (!mLit[k]) mLit[k] = Actor.Spawn("RSQTR_Marker", head);
			if (!mLit[k]) continue;
			RSQTR_Carry.Put(mLit[k], Map(litPt[k]));
			double s = 0.06 * RSQTR_Body.Upm() * (web ? wk : 1.0);
			mLit[k].Scale = (s, s);
			mLit[k].frame = RSQTR_Rig.MarkerFrame(true, 1);
			mLit[k].Alpha = 0.9;
			mLit[k].bINVISIBLE = false;
		}
	}

	void Hide()
	{
		if (engineOn) { RSQTR_EngineMirror.Hide(slot); engineOn = false; }
		for (int i = 0; i < RSQAV_Handler.P_COUNT; i++)
		{
			if (mAv[i]) mAv[i].bINVISIBLE = true;
			if (mAvPulse[i]) mAvPulse[i].bINVISIBLE = true;
		}
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			if (mMark[r]) mMark[r].bINVISIBLE = true;
			if (mIcon[r]) mIcon[r].bINVISIBLE = true;
		}
		for (int h = 0; h < 2; h++)
		{
			if (mGun[h]) mGun[h].bINVISIBLE = true;
			if (mHand[h]) mHand[h].bINVISIBLE = true;
			if (mHandM[h]) mHandM[h].bINVISIBLE = true;
			if (mDemoM[h]) mDemoM[h].bINVISIBLE = true;
			if (mHandSrc[h]) mHandSrc[h].bINVISIBLE = true;
		}
		for (int k = 0; k < NEXTRA; k++) if (mExtra[k]) mExtra[k].bINVISIBLE = true;
		for (int k = 0; k < LIT_N; k++) if (mLit[k]) mLit[k].bINVISIBLE = true;
		for (int i = 0; i < mHeld.Size(); i++) if (mHeld[i] && !mHeld[i].bDestroyed) mHeld[i].bINVISIBLE = true;
	}
}

class RSQTR_Mirror : EventHandler
{
	private transient RSQTR_MirrorView views[2];
	transient int upTic;       // the last tic a copy of you was drawn (mirrorbody.zs makes the held guns' stand-ins while it is)
	// THE MIRROR STANDS STILL. Placed in front of you when it appears and left there, like
	// a real one: it does not follow your head or body round (it did: "it keeps spinning all
	// around me"). It is put back in front of you when you walk 3 m from it or turn more than
	// 100 degrees away from it.
	// STEADY (2026-12-14, owner's notes 9 and 13, "the mirror keeps appearing and disappearing"): each of those must now
	// hold for MOVE_TICS in a row (a look over the shoulder, or a step past the line and back, no longer throws the mirror
	// round in front of you, which read as it vanishing and coming back), and a mirror held until hidden ("mirror.show"
	// with -1, hooks.zs) is never moved for a turn at all: it stands where it stood up (where the Tutorial's countdown said
	// it would), and only a walk away from it moves it. A tic or a few without the mirror (LOST_TICS) keep its place.
	const MOVE_TICS = 35;
	const LOST_TICS = 35;
	private transient bool anchored;
	private transient Vector2 aPlane, aN;
	private transient double aYaw;
	private transient int farFor, lostFor;
	// A FIXED PLACE (2026-12-14, the owner on the Tutorial: "any room that needs to show the rig has to have it always in
	// one place when we enter the room"): RSQTR_RigService "mirror.at" with a thing (hooks.zs) stands YOUR COPY on that
	// thing, wherever you are: every tic the mirror's plane is put halfway between your head and the thing, square to the
	// line between them, so the copy's head is over the thing and it faces you. Until "mirror.at" comes with no thing.
	private transient bool fixedAt;
	private transient Vector2 fixPlane;
	private transient double fixYaw;
	void FixAt(Actor a)
	{
		fixedAt = a != null;
		if (a) { fixPlane = a.pos.xy; fixYaw = a.angle; }
		else anchored = false;
	}

	// THE WEB'S MIRROR (hooks.zs "mirror.web"): shown while RSQ Wheel asks for it, every tic; hidden the tic it stops
	private transient RSQTR_MirrorView webView;
	private transient int webTic;
	const WEB_FRONT_M = 0.30;   // the copy's front: this far in front of the most forward gun holster (metres; the torso reaches past
	                            // it: at 0.05 it hid the chest and hip rings, rig frames 2026-11-07)
	const WEB_BACK_M = 0.30;    // its back: this far behind the rearmost one (the ShieldSaw over the shoulder, the torso)
	static const int GUNS[] = { 0, 1, 4, 5, 6, 7 };

	String WebShow(String args, bool show)
	{
		if (!show) { if (webView) webView.Hide(); webTic = 0; return ""; }
		let p = players[consoleplayer];
		let rig = RSQTR_Rig.Get();
		if (!rig || !p || !p.mo || p.mo.health <= 0 || !RSQTR_Rig.Flag("rsqtr_on", p, true)) { if (webView) webView.Hide(); return ""; }
		Array<String> t;
		args.Split(t, " ", TOK_SKIPEMPTY);
		if (t.Size() < 7) return "";
		let pmo = p.mo;
		Vector3 c = (t[0].ToDouble(), t[1].ToDouble(), t[2].ToDouble());
		double yaw = t[3].ToDouble(), tilt = t[4].ToDouble(), top = t[5].ToDouble(), bottom = t[6].ToDouble();
		if (!webView) { webView = new("RSQTR_MirrorView"); webView.slot = 2; }
		let v = webView;
		v.web = true;
		double by = rig.BodyYaw(pmo);
		v.bF = (cos(by), sin(by), 0);
		v.bL = (-sin(by), cos(by), 0);
		v.anchor = RSQTR_Body.Head(pmo);
		v.head = v.anchor;
		double cy = cos(yaw), sy = sin(yaw), ct = cos(tilt), st = sin(tilt);
		v.wRt = (-sy, cy, 0);
		v.wUp = (-cy * st, -sy * st, ct);
		v.wN = (cy * ct, sy * ct, st);
		// the gun holsters' spread, from your eyes: up (map units) and forward
		double uHi = -1e9, uLo = 1e9, fHi = -1e9, fLo = 1e9;
		for (int i = 0; i < 6; i++)
		{
			Vector3 d = rig.RegionAt(pmo, GUNS[i]) - v.anchor;
			uHi = max(uHi, d.z); uLo = min(uLo, d.z);
			double f = d dot v.bF;
			fHi = max(fHi, f); fLo = min(fLo, f);
		}
		double upm = RSQTR_Body.Upm();
		v.wk = (uHi - uLo) > 1.0 ? (top - bottom) / (uHi - uLo) : 0.4;
		double front = fHi + WEB_FRONT_M * upm;
		v.wO = c + v.wUp * (top - v.wk * uHi) - v.wN * (v.wk * front);
		v.Update(pmo, rig);
		webTic = gametic;
		String ans = String.Format("%.3f", v.wk * (front - (fLo - WEB_BACK_M * upm)));
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			Vector3 q = v.WebMap(rig.RegionAt(pmo, r));
			let hung = RSQTR_Icon(rig.icon[r]);
			bool item = (v.mIcon[r] && !v.mIcon[r].bINVISIBLE) || (v.engineOn && hung && hung.hung && !hung.bINVISIBLE);   // the copy shows what that place holds
			ans = ans .. String.Format(" %.3f %.3f %.3f %d", q.x, q.y, q.z, item ? 1 : 0);
		}
		return ans;
	}

	override void WorldTick()
	{
		if (RSQTR_Rig.StandDown()) return;      // the loaded rig's (rig.zs Outranked)
		if (webView && webTic > 0 && gametic > webTic + 1) { webView.Hide(); webTic = 0; }
		let p = players[consoleplayer];
		let rig = RSQTR_Rig.Get();
		int mode = (p && p.mo) ? RSQTR_Rig.Opt("rsqtr_mirror", p, 1) : 0;
		// How To Play's Show On My Body (ghost.zs): the mirror stands for its 10 s whatever Mirror says; a held show
		// (MirrorLit with litHold, "mirror.show" -1) until "mirror.hide"
		RSQTR_Ghost gh = rig ? rig.ghost : null;
		bool asked = gh && gh.MirrorLit();
		bool held = gh && gh.litHold;
		bool want = rig && p.mo && p.mo.health > 0 && RSQTR_Rig.Flag("rsqtr_on", p, true)
			&& (asked || mode == 2 || (mode == 1 && RSQTR_Rig.Flag("rsqtr_edit", p, false)));
		int view = want ? RSQTR_Rig.Opt("rsqtr_mirror_view", p, 2) : -1;
		let pmo = want ? p.mo : null;
		if (!want)
		{
			// a short gap keeps the mirror's place: it comes back where it was
			if (anchored && ++lostFor > LOST_TICS) anchored = false;
			farFor = 0;
		}
		else
		{
			lostFor = 0;
			double by = rig.BodyYaw(pmo);
			Vector3 h3 = RSQTR_Body.Head(pmo);
			Vector2 hd = h3.xy;
			double dist = RSQTR_Rig.Num("rsqtr_mirror_m", p, 1.0) * RSQTR_Body.Upm();
			bool away = anchored && ((hd - aPlane).Length() > 3.0 * RSQTR_Body.Upm() + dist || (!held && abs(Actor.DeltaAngle(aYaw, by)) > 100));
			farFor = away ? farFor + 1 : 0;
			if (farFor >= MOVE_TICS) { anchored = false; farFor = 0; }
			if (!anchored)
			{
				aYaw = by;
				aN = (cos(by), sin(by));
				aPlane = hd + aN * dist;
				anchored = true;
			}
			if (fixedAt)
			{
				Vector2 d = fixPlane - hd;
				if (d.Length() > 16) { aN = d.Unit(); aYaw = atan2(d.y, d.x); aPlane = hd + d * 0.5; }
				else if (!anchored) { aYaw = fixYaw; aN = (cos(fixYaw), sin(fixYaw)); aPlane = fixPlane; }
				anchored = true; farFor = 0;
			}
		}
		for (int i = 0; i < 2; i++)
		{
			// view 0: the front only; 1: the back only; 2: both, front left, back right
			bool show = view == 2 || view == i;
			if (!views[i]) { views[i] = new("RSQTR_MirrorView"); views[i].slot = i; }
			let v = views[i];
			if (!show) { v.Hide(); continue; }
			v.yaw = aYaw;
			v.n = aN;
			v.head = RSQTR_Body.Head(pmo);
			v.plane = aPlane;
			v.back = i == 1;
			v.side = view == 2 ? (i == 0 ? 0.45 : -0.45) * RSQTR_Body.Upm() : 0;
			v.litN = 0;
			v.litHand = 0;
			if (asked)
			{
				String pl = RSQTR_Ghost.PLACES[clamp(gh.litPlace, 0, RSQTR_Ghost.PLACES.Size() - 1)];
				if (pl == "MOUTH") { v.litPt[0] = RSQTR_Cig.Mouth(pmo); v.litN = 1; }
				else if (pl == "CHEST") { let cg = RSQTR_Cig.Get(); if (cg && RSQTR_Rig.Flag("rsqtr_cig", p, false)) { v.litPt[0] = cg.Pocket(pmo); v.litN = 1; } }
				else if (pl == "MAIN") v.litHand = 1;
				else if (pl == "OFF") v.litHand = 2;
				else if (pl == "BOTH") v.litHand = 3;
			}
			upTic = level.maptime;
			v.Update(pmo, rig);
		}
	}
}
