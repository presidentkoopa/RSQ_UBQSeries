# Message for the Forge2 lane: guns the companion can carry (2026-12-23 08:22)

The owner asked for this message at 08:18. It is the build lane's ask of the Forge2 lane; the reasons are in
`WEAPONS_PLAN.md` beside it. Nothing here is built on the companion's side yet: the format below is a proposal.

---

**For the Forge2 lane, from the RSQ Companion lane (RSQ_UBQSeries `Companion/`).**

The owner wants the companion to carry Forge2's guns. Read `Companion/HANDOFF.md` and `Companion/notes/WEAPONS_PLAN.md`
in RSQ_UBQSeries first. In short: the companion is a second marine in RSQ Avatar's body, on stock QuestZDoom 17.3. He is
an actor, not a player, so he cannot fire a Weapon class: its fire frames need a player. Today he has one gun, written
by hand into his code: Doom II's shotgun, lifted out of `Vanilla_Doom_VR_Arms_Test_3.pk3` by `Companion/tools/take_gun.py`.

**What I need from a Forge2 pack, for each gun in it.** You know the packer; tell me where this should be different.

1. **Pieces he can show.** A plain actor class for each model piece of the gun (body, each moving part, the flash),
   bound in the pack's own MODELDEF. Not a Weapon, no hand drawn in it, the Low size mesh. MODELDEF binds a model to an
   exact class name, so the pieces must be classes your pack defines; his pack cannot point at your files. Same frame as
   his shotgun: centimetres, x along the aim, x = 0 at the trigger, z = 0 on the bore, y left. `USEACTORPITCH`,
   `USEACTORROLL`, `CORRECTPIXELSTRETCH`. A piece must not sit on `TNT1` (17.3 never draws such an actor).
2. **A lump named `RSQCOGUN`, plain text, one block a gun**, which his code reads at map load from every pack loaded:

       gun    <the player's Weapon class this is>
       name   "<what to call it>"
       piece  <actor class>                      one line a piece
       piece  <actor class> slide <cm>           a part that comes back that far when it cycles (pump, bolt, slide)
       piece  <actor class> flash                shown for 3 tics when he fires
       main   <x> <y> <z>                        his right wrist, cm, as your RSQAVHND line gives it
       off    <x> <y> <z> [on <piece class>]     his left wrist; "on" if it rides a moving part
       butt   <cm behind the trigger>            0 for a gun with no stock
       muzzle <cm ahead of the trigger>
       shot   hitscan <pellets> <spread degrees> <damage least> <damage most>
       shot   missile <actor class> <how many> <spread degrees>
       rate   <tics between shots>
       mag    <rounds>   reload <tics>
       sound  fire <name>  cycle <name>  reload <name>

   The numbers should be the gun's own, read from the same place the player's version gets them, not typed twice.
3. **Attachments.** I do not know how a gun's attachments are held at run time. Tell me, and say what is cheap: one
   entry for the bare gun, or an entry for each built combination, or lines he can add up (`attach <piece class>
   <what it changes>`). A silencer should say so (he then makes no noise that wakes monsters); a long magazine changes `mag`.

**Do not change** how any gun works in the player's hands, and nothing in RSQ_UBQSeries. This is added files in a pack.

**Done is:** the Vanilla Doom VR set's pack built with the pieces and the lump for every gun in it, loaded on the rig with
no script error, and one piece spawned by name and seen at the right size. Start with the shotgun: his hand-written
numbers for it are in `Companion/zscript/rsqco/body.zs` (BUTT 24.5, the pump at 30 with 8 of travel, muzzle 72, wrists
from your own RSQAVHND) and `marine.zs` Shoot (7 pellets, 5.6 degrees, 5 x 1 to 3 damage, 36 tics), to check yours against.

**Send back to the owner:** the format as you shipped it if it differs, which guns are covered, what you could not
supply and why, and which pack file to test with. If any part of this is expensive, say so before building it.
