"""Vanilla+'s guns: RS_VR_Weapons' Vanilla+ set (zscript/rs_vr_weapons_plus/loadout_plus.zs slots, its Weapon Sheets
WMSHEET.*, its gun classes' WM_Gun numbers, its Model Cards WMCARD.* for capacities) as data for tools/build.py.

prop: RS_VR_Weapons' MODELDEF block the gun is drawn as (WM_Prop<name>: mesh, skin, Scale, Offset, frame).
Numbers marked RS are RS_VR_Weapons' own; 'alt' is the gun's second button (RS's AltMode where it has one: fan,
selectfire, burst, shred; the rest this pack's, from BD22 VR / WoS / Doom: slug, one barrel, spin, launcher, homing,
salvo, overcharge, Doom's beta BFG stream, napalm, rev burst)."""

# class: dict(...)
D = dict(sel=5000, ammo='Clip', cap=0, kind='mag', rt=40, snd=('', '', ''), fire='', pellets=1, spread=(0, 0), dmg=(0, 0),
         tics=0, auto=False, acc=0, rps=0, cpp=0, shot='', rail=False, rail_color='', charge=0, charge_snd='', release=0,
         spin=0, saw=False, saw_snd=('', ''), alt='', alt_n=3, alt_t=3, alt_class='', chambered=True, racks=False, loop=('', '', ''), drum=0)

G = {}
def gun(cls, tag, slot, prop, **k):
    g = dict(D); g.update(k); g.update(cls=cls, tag=tag, slot=slot, prop=prop); G[cls] = g

# ---- slot 1: the saws (RS: firesfrom none, ShotSaw, FullAuto, FireTics 4)
SAW = dict(ammo='', kind='none', saw=True, auto=True, tics=4, saw_snd=('rsvp/saw/loop', 'rsvp/saw/hit'), alt='revburst')
gun('RSVP_LongbarChainsaw', 'Longbar Chainsaw', 1, 'LongbarChainsaw', sel=2210, dmg=(3, 22), **SAW)
# FIRE RATES (owner 2026-12-08: "for single shot weapons i can fire IRL six times per second"): every single-shot gun's
# cycle 5 tics or less, so each pull fires (gun.zs keeps a pull made inside the cycle)
# ---- slot 2: the pistols (RS: pistol shot 5 x 1d3, capacity 15, chambered; Blue: burst 3 every 4 tics, firetics 6)
PIS = dict(cap=15, rt=35, racks=True, acc=1, spread=(5.6, 0), alt='doubletap', alt_t=4, tics=4)	# tics 4: as fast as a hand pulls (owner 2026-12-08)
gun('RSVP_Pistolet', 'Black Handgun', 2, 'Pistolet', sel=1910, fire='rsvp/pistolet/fire', snd=('rsvp/pistolet/magout', 'rsvp/pistolet/magin', 'rsvp/pistolet/slideback'), **PIS)
# ---- slot 3: the shotguns (RS: 7 pellets 5.6/0 Doom's; SSG 10 pellets 11.25/7.097, both barrels a pull)
PUMP = dict(ammo='Shell', kind='shell', rt=14, chambered=False, pellets=7, spread=(5.6, 0), tics=37, alt='slug')
gun('RSVP_ShotgunPlus', 'Shotgun', 3, 'PumpDoom', sel=1310, cap=8, fire='rsvp/shotgun/m37_fire', snd=('', 'rsvp/shotgun/doom_load', 'rsvp/shotgun/doom_rack'), **PUMP)
gun('RSVP_SSGPlus', 'Super Shotgun', 3, 'SSG', sel=1350, ammo='Shell', cap=2, kind='break', rt=50, chambered=False, pellets=10, spread=(11.25, 7.097), cpp=2, tics=5,
    fire='rsvp/dbarrel/fire', snd=('rsvp/dbarrel/open', 'rsvp/dbarrel/load', 'rsvp/dbarrel/close'), alt='onebarrel')
gun('RSVP_QuadSuper', 'Quad Super', 3, 'BullpupPump', sel=1360, cap=4, fire='rsvp/shotgun/bullpup_fire', snd=('', 'rsvp/shotgun/bullpup_load', 'rsvp/shotgun/bullpup_rack'),
    **dict(PUMP, pellets=20, spread=(11.25, 7.097), tics=40))
# ---- slot 4: the revolvers (RS: 13-23, 0.6/0.2, firetics 6, alt fan up to 8)
REV = dict(kind='cylinder', rt=55, chambered=False, dmg=(13, 23), spread=(0.6, 0.2), tics=5, fire='rsvp/revolver/fire',
           snd=('rsvp/revolver/open', 'rsvp/revolver/load', 'rsvp/revolver/close'), alt='fan', alt_n=8, alt_t=4)
gun('RSVP_ColaRevolver', 'Cola Revolver', 4, 'Cola', sel=1420, cap=12, **REV)
# ---- slot 5: the rifles (RS: 14-24, 0.3/0.1, single fire, firetics 6, alt single -> burst 3 -> auto)
RIF = dict(cap=20, rt=45, racks=True, dmg=(14, 24), spread=(0.3, 0.1), tics=5, fire='rsvp/rifle/fire',
           snd=('rsvp/rifle/magout', 'rsvp/rifle/magin', 'rsvp/rifle/rackback'), alt='selectfire')
gun('RSVP_M16', 'M16', 5, 'M16', sel=1510, **RIF)
# ---- slot 6: the SMGs (RS: 7-15, 0.9/0.3, auto firetics 3, alt shred = twice the rate)
SMG = dict(rt=40, racks=True, dmg=(7, 15), spread=(0.9, 0.3), auto=True, tics=3, alt='shred',
           snd=('rsvp/rifle/magout', 'rsvp/rifle/magin', 'rsvp/rifle/rackback'))
gun('RSVP_Tec9', 'Tec9', 6, 'Tec9', sel=1610, cap=32, fire='rsvp/pistolet/fire', **SMG)
# ---- slot 7: the chainguns (RS: from the reserve, 5.6/0, auto 4, first two accurate; the chaingun spins up 10)
# the owner (2026-12-08): every one of them reloads. RS's chainguns fed from the reserve; here a box (the chaingun) and the
# mesh's own magazine (the machine gun), changed by hand in VR (tools/lib/rsrrows.py)
CG = dict(kind='mag', rt=50, chambered=False, spread=(5.6, 0), auto=True, tics=4, acc=2, fire='rsvp/chaingun/fire',
          snd=('rsvp/chaingun/magout', 'rsvp/chaingun/magin', ''))
gun('RSVP_ChaingunPlus', 'Chaingun', 7, 'Chaingun', sel=700, cap=100, spin=10, alt='spin', **CG)
gun('RSVP_MachineGun', 'Machine Gun', 7, 'MachineGun', sel=710, cap=50, alt='launcher', alt_class='RSVP_LauncherGrenade', **dict(CG, fire='rsvp/machinegun/fire'))
# ---- slot 8: the launchers (RS: Doom's rocket, auto 20; RL 7, RPG 6; the rotary from the reserve)
gun('RSVP_RPG', 'RPG', 8, 'RPG', sel=2510, drum=7, ammo='RocketAmmo', cap=6, rt=50, chambered=False, shot='Rocket', auto=True, tics=20,
    fire='rsvp/rocket/rpg_fire', snd=('rsvp/rocket/rpg_magout', 'rsvp/rocket/rpg_magin', 'rsvp/rocket/cycle'), alt='homing')
# ---- slot 9: plasma and the rail (RS: Doom's plasma, auto 3, release 20, a 50-cell magazine; rail 464-688, 10 a shot)
PLAS = dict(ammo='Cell', cap=50, rt=45, chambered=False, shot='PlasmaBall', auto=True, tics=3, release=20,
            snd=('rsvp/plasma/magout', 'rsvp/plasma/magin', ''), alt='overcharge', alt_n=5)
gun('RSVP_PlasmaPlus', 'Plasma Rifle', 9, 'PlasmaRifle', sel=100, fire='weapons/plasmaf', **PLAS)
gun('RSVP_Railgun', 'Railgun', 9, 'Railgun', sel=130, ammo='Cell', cap=50, rt=45, chambered=False, rail=True, rail_color='20 60 255', dmg=(464, 688), rps=10, tics=5,
    fire='rsvp/rail/fire', snd=('rsvp/rail/magout', 'rsvp/rail/magin', ''), alt='scope')
gun('RSVP_Bolter', 'Bolter', 9, 'Bolter', sel=140, ammo='Cell', cap=10, rt=40, chambered=False, shot='RSVP_BolterBolt', tics=5,
    fire='rsvp/plasma/fire', snd=('rsvp/plasma/magout', 'rsvp/plasma/magin', ''), alt='burst', alt_n=3, alt_t=5)
# ---- slot 0: the BFGs, the flamers, the Unmaker (RS: BFG 40 of a 160 cell, a 30-tic charge; flamers 11-17, auto 2)
BFG = dict(ammo='Cell', cap=0, kind='none', rt=60, chambered=False, shot='BFGBall', rps=40, charge=30, charge_snd='weapons/bfgf', tics=10, auto=True, release=20,
           snd=('rsvp/bfg/magout', 'rsvp/bfg/magin', 'rsvp/bfg/close'), alt='oldbfg')
gun('RSVP_BFG10K', 'BFG 10000', 0, 'BFGHeavy', sel=2805, **dict(BFG, shot='RSVP_BFGBallHeavy', snd=('rsvp/bfg/heavy_magout', 'rsvp/bfg/heavy_magin', 'rsvp/bfg/close')))
gun('RSVP_BFGRifle', 'BFG Rifle', 0, 'BFGRifle', sel=2810, **dict(BFG, charge_snd='rsvp/bfg/charge', tics=5, auto=False))
FLM = dict(ammo='Cell', cap=100, rt=50, chambered=False, dmg=(11, 17), spread=(1.0, 0.33), auto=True, tics=2,
           loop=('rsvp/flame/start', 'rsvp/flame/loop', 'rsvp/flame/stop'),
           snd=('rsvp/plasma/magout', 'rsvp/plasma/magin', ''), alt='napalm')
gun('RSVP_Flamer', 'Flame Cannon', 0, 'Flamer', sel=3000, shot='RSVP_FlameShot', alt_class='RSVP_NapalmShot', **FLM)
gun('RSVP_Unmaker', 'Unmaker', 0, 'Unmaker', sel=2850, ammo='Cell', cap=100, rt=50, chambered=False, shot='RSVP_UnmakerBolt', auto=True, tics=1,
    loop=('rsvp/unmaker/start', 'rsvp/unmaker/loop', 'rsvp/unmaker/stop'), snd=('rsvp/bfg/magout', 'rsvp/bfg/magin', ''), alt='overcharge', alt_n=3)

# Vanilla's guns in Vanilla+'s slots (its rocket launcher: Vanilla+ has none of its own)
PLUS_SLOTS_EXTRA = {}

# Doom's pickups -> Vanilla+'s guns, in the order handed out (RS weaponset.zs WM_Pickup*.PlusGuns, this pack's names;
# the owner's 18-gun set, 2026-12-08: the Cola, M16, Tec9 and RPG stay -- his 02:13 list was not a cut)
PLUS_PICKUPS = {
    'RSVP_PickupPistol': ['RSVP_Pistolet'],
    'RSVP_PickupShotgun': ['RSVP_ShotgunPlus', 'RSVP_ColaRevolver', 'RSVP_Tec9'],
    'RSVP_PickupSuperShotgun': ['RSVP_SSGPlus', 'RSVP_QuadSuper'],
    'RSVP_PickupChaingun': ['RSVP_ChaingunPlus', 'RSVP_MachineGun', 'RSVP_M16'],
    'RSVP_PickupRocketLauncher': ['RSVP_RPG'],
    'RSVP_PickupPlasmaRifle': ['RSVP_PlasmaPlus', 'RSVP_Bolter', 'RSVP_Flamer', 'RSVP_Railgun'],
    'RSVP_PickupBFG9000': ['RSVP_BFG10K', 'RSVP_BFGRifle', 'RSVP_Unmaker'],
    'RSVP_PickupChainsaw': ['RSVP_LongbarChainsaw'],
}
# the floor look of each (RS TEXTURES.vp_pickups where RS_Main had art, else Doom's nearest pickup sprite)
LOOK = {'RSVP_ShotgunPlus': 'VPSGA0', 'RSVP_QuadSuper': 'VPAGA0', 'RSVP_ChaingunPlus': 'VPMNA0', 'RSVP_MachineGun': 'VPMGA0',
        'RSVP_BFG10K': 'VPBTA0', 'RSVP_BFGRifle': 'VPBFA0', 'RSVP_Flamer': 'VPFTA0',
        'RSVP_Railgun': 'VPRAA0', 'RSVP_Pistolet': 'PISTA0',
        'RSVP_SSGPlus': 'SGN2A0', 'RSVP_RPG': 'LAUNA0', 'RSVP_M16': 'VPRIA0', 'RSVP_Tec9': 'VPSMA0', 'RSVP_ColaRevolver': 'PISTA0', 'RSVP_PlasmaPlus': 'PLASA0',
        'RSVP_Bolter': 'PLASA0', 'RSVP_Unmaker': 'BFUGA0', 'RSVP_LongbarChainsaw': 'CSAWA0'}
# the start of a Vanilla+ game: the pistol (Doom's start), fists, 50 bullets
START = ['RSVP_Pistolet', 'RSVP_Fist']

# the off hand's look of a pair (RS_VR_Weapons WM_PairPickup: the pistol pickup is the black and the blue handgun, the plasma
# rifle's the plasma and the blue plasma; owner 2026-12-08: "blue pistol is offhand version of pistol"): the gun's off-hand
# version (RSQ_Off_<gun>) is drawn as this RS_VR_Weapons prop; numbers are the gun's
OFFLOOK = {'RSVP_Pistolet': 'PistoletBlue', 'RSVP_PlasmaPlus': 'PlasmaRifleBlue'}

# THE SWAPS (owner 2026-12-08 02:14: "options for vanilla+ to allows machinegun to replace chaingun, railgun to replace
# plasma, unmaker to replace bfg, flamethrower to replace chainsaw, what else? flat or %"): a % slider each. A pickup of
# that kind rolls when it appears; on a hit it hands that gun out first (then its own list). (pickup, gun, cvar, menu label)
SWAPS = [
    ('RSVP_PickupChainsaw', 'RSVP_Flamer', 'rsvp_swap_saw_flamer', 'Chainsaw -> Flame Cannon'),
    ('RSVP_PickupShotgun', 'RSVP_ColaRevolver', 'rsvp_swap_sg_cola', 'Shotgun -> Cola Revolver'),
    ('RSVP_PickupShotgun', 'RSVP_Tec9', 'rsvp_swap_sg_tec9', 'Shotgun -> Tec9'),
    ('RSVP_PickupSuperShotgun', 'RSVP_QuadSuper', 'rsvp_swap_ssg_quad', 'Super Shotgun -> Quad Super'),
    ('RSVP_PickupChaingun', 'RSVP_MachineGun', 'rsvp_swap_cg_mg', 'Chaingun -> Machine Gun'),
    ('RSVP_PickupChaingun', 'RSVP_M16', 'rsvp_swap_cg_m16', 'Chaingun -> M16'),
    ('RSVP_PickupPlasmaRifle', 'RSVP_Railgun', 'rsvp_swap_pl_rail', 'Plasma Rifle -> Railgun'),
    ('RSVP_PickupPlasmaRifle', 'RSVP_Bolter', 'rsvp_swap_pl_bolter', 'Plasma Rifle -> Bolter'),
    ('RSVP_PickupPlasmaRifle', 'RSVP_Flamer', 'rsvp_swap_pl_flamer', 'Plasma Rifle -> Flame Cannon'),
    ('RSVP_PickupBFG9000', 'RSVP_Unmaker', 'rsvp_swap_bfg_unmaker', 'BFG -> Unmaker'),
    ('RSVP_PickupBFG9000', 'RSVP_BFGRifle', 'rsvp_swap_bfg_rifle', 'BFG -> BFG Rifle'),
]
