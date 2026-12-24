# So that Rip Van Tear can carry a weapon set's guns

For whoever is making a weapon set for the owner. Everything needed is on this page; it points at nothing else.

Rip is RSQ Companion, the second marine in the owner's VR Doom (QuestZDoom 17.3, script only). He is an actor, not a player, so **he cannot use a
Weapon class at all.** He reads ONE lump in the weapon pack, named `RSQCOGUN`, and builds each gun from what it says: which models to hold, where his hands
go, how it shoots. No lump, no guns: he keeps his own shotgun. He depends on no class of any pack, so nothing of his has to be loaded or changed.

He has a gun when the player carries it. A pickup of ammo gives him the same.

## The short way: the set was built with the owner's Forge2

**You have nothing to do.** Finish the pack, with RSQ Avatar in it, and give the owner the pk3. The RSQ Companion chat adds the lump and the models in about a
minute and hands back a new pk3. Nothing the player holds is touched. Send with it:
1. the names of the guns that have a stock to put to a shoulder;
2. any melee weapon in the set (blade, club, fist: the tool knows only a chainsaw, so the others are written by hand);
3. any missile class of the set's own, whether it explodes, and how many units it reaches.
It has to be done again after every rebuild of the pack: it is added to the finished file.

## The long way: any other pack

Three things go in the pack. Four letters of your own stand for `XXCO` below; `XX_` is your prefix.

**1. The pieces: plain actors, one for each part that moves by itself.** The body, and if it has them the slide or pump, the magazine, the barrels, the flash.

    class XX_CoPiece : Actor abstract
    {
        Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTIMEFREEZE }
        States { Spawn: XXCO A -1; Stop;  Names: XXCO BC 0; Stop; }
    }
    class XX_CoShotgunBody : XX_CoPiece {}
    class XX_CoShotgunPump : XX_CoPiece {}
    class XX_CoShotgunFlash : XX_CoPiece { Default { RenderStyle "Add"; +BRIGHT } }

`XXCO` needs real sprites, a clear pixel each: `sprites/XXCOA0.png`, `XXCOB0.png`, `XXCOC0.png`. On `TNT1` an actor is never drawn, model or not.

**2. Their models, in MODELDEF.** A block belongs to exactly the class it names, not to its children: one block a piece. A flash has three frames (A, B, C).

    Model XX_CoShotgunBody
    {
        Model 0 "models/xx/co/shotgunbody.md3"
        SurfaceSkin 0 0 "models/xx/co/shotgun.jpg"
        Scale 1.0 1.0 1.0
        USEACTORPITCH
        USEACTORROLL
        CORRECTPIXELSTRETCH
        FrameIndex XXCO A 0 0
    }

**The models' frame, and every number below, is CENTIMETRES:** x forward along the aim with the TRIGGER at 0; y to the left; z up with the BORE at 0. Every piece of a gun
is modelled in that one frame, where it sits at rest. 7,000 to 10,000 triangles a gun and pictures of 1024 are plenty: he is another man across the room.

**3. The lump `RSQCOGUN`**, a text file of that name (no folder) at the top of the pack. Blocks parted by an empty line. **Words parted by spaces, never tabs. The words are small
letters.** A line that begins with `//` is skipped, and so is a word he does not know at the end of a line.

    gun    XX_Shotgun                                   the player's Weapon class this is
    name   "Shotgun"
    piece  XX_CoShotgunBody
    piece  XX_CoShotgunPump slide 8.06                  slides back 8.06 cm with each shot
    piece  XX_CoShotgunFlash flash                      shown for the shot
    main   -12.15 -5.19 -1.22                           where his RIGHT wrist is
    off    34.78 0.92 -11.66 on XX_CoShotgunPump        where his LEFT wrist is, and the piece it rides (leave "on ..." out if none)
    butt   29.1                                         cm from the trigger back to the end of the stock; 0 for none
    muzzle 68.8                                         cm from the trigger forward to the muzzle
    shot   hitscan 7 5.60 5 15 step 5                   see below
    rate   37                                           tics from one shot to the next (35 are a second). MUST be there
    mag    7   reload 102                               rounds before he reloads, tics it takes. Leave out for none
    sound  fire xx/shotgun/fire  cycle xx/shotgun/rack  reload xx/shotgun/magin

The notes on the right are for you; leave them out. The sounds are SNDINFO names, in pairs (a saw has one more, `idle`), and nothing may follow them.

How a piece moves (one of these after its class, or nothing for a still one):

    slide <cm>                  back with the shot: a slide, a pump
    hinge <degrees> <x> <z>     barrels that drop open, about the point x, z
    spin  <degrees a tic> <z>   turns about an axle at height z: a chaingun
    mag   <x> <y> <z>           the magazine, and the way it comes out (0 0 -1 is straight down)
    flash                       the muzzle's flash

How it shoots (one of these):

    shot hitscan <pellets> <spread, degrees> <least damage> <most> [step <n>] [high <degrees up and down>]
    shot missile <class> <how many> <spread> burst <units it reaches; 0 if it does not explode>
    shot melee   <reach, cm> <least damage> <most>

**`burst` matters.** Without it he takes a missile of the set's own for an explosive, whatever it is, and will not fire it near the player.
Give the numbers of the player's own gun: a companion who hits harder than the player is not wanted.

Attachments, only if the set has them. In a gun's block, where each goes; then each attachment as a block of its own, after the guns:

    mount  top 13.45 0.00 1.63 2                        place (muzzle top under side stock mag charm), x y z, size 1 to 3, [on <piece>]

    attach XX_RedDot                                    the item class the player carries
    name   "Red Dot"
    piece  XX_CoRedDot                                  its own 0 is put on the mount
    place  top 2 3                                      it goes on a mount of this place, of size 2 to 3
    gives  spread 0.88  kick 0.72                       spread, kick, hurt: times the gun's. quiet 0 to 1. long: cm. more: rounds. light 1. laser 1

## A gun is left out, without a word on the screen, when
- it has no `piece`, or one of its pieces is not a class in the loaded files (a letter wrong is enough);
- it has no `rate`;
- its missile is not a class in the loaded files;
- the class after `gun` is not the class the player really carries: he waits for it for ever.

## To know it is right
- `packcheck.py` (it comes with this page): `python packcheck.py the_pack.pk3` says GOOD, LOOK or NO for each gun, and why.
- In the game: carry the guns, press Use on Rip twice, quickly. The guns he can use are on his screen (RSQ Gun Bonsai VR loaded).
