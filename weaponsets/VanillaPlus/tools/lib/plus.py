"""Vanilla+'s guns: RS_VR_Weapons' Vanilla+ set (zscript/rs_vr_weapons_plus/loadout_plus.zs slots, its Weapon Sheets
WMSHEET.*, its gun classes' WM_Gun numbers, its Model Cards WMCARD.* for capacities) as data for tools/build.py.

prop: RS_VR_Weapons' MODELDEF block the gun is drawn as (WM_Prop<name>: mesh, skin, Scale, Offset, frame).
Numbers marked RS are RS_VR_Weapons' own; 'alt' is the gun's second button (RS's AltMode where it has one: fan,
selectfire, burst, shred; the rest this pack's, from BD22 VR / WoS / Doom: slug, one barrel, spin, launcher, homing,
salvo, overcharge, Doom's beta BFG stream, napalm, rev burst)."""

# class: dict(...)
D = dict(sel=5000, ammo='Clip', cap=0, kind='mag', rt=40, snd=('', '', ''), fire='', pellets=1, spread=(0, 0), dmg=(0, 0),
         tics=0, auto=False, acc=0, rps=0, cpp=0, shot='', rail=False, rail_color='', charge=0, charge_snd='', release=0,
         spin=0, saw=False, saw_snd=('', ''), alt='', alt_n=3, alt_t=3, alt_class='', chambered=True, racks=False)

G = {}
def gun(cls, tag, slot, prop, **k):
    g = dict(D); g.update(k); g.update(cls=cls, tag=tag, slot=slot, prop=prop); G[cls] = g

# ---- slot 1: the saws (RS: firesfrom none, ShotSaw, FullAuto, FireTics 4)
SAW = dict(ammo='', kind='none', saw=True, auto=True, tics=4, saw_snd=('rsvp/saw/loop', 'rsvp/saw/hit'), alt='revburst')
gun('RSVP_ChainsawPlus', 'Chainsaw', 1, 'Chainsaw', sel=2200, **SAW)
gun('RSVP_HeavyChainsaw', 'Heavy Chainsaw', 1, 'ChainsawHeavy', sel=2205, dmg=(4, 24), **SAW)
gun('RSVP_LongbarChainsaw', 'Longbar Chainsaw', 1, 'LongbarChainsaw', sel=2210, dmg=(3, 22), **SAW)
# ---- slot 2: the pistols (RS: pistol shot 5 x 1d3, capacity 15, chambered; Blue: burst 3 every 4 tics, firetics 6)
PIS = dict(cap=15, rt=35, racks=True, acc=1, spread=(5.6, 0), alt='doubletap', alt_t=4)
gun('RSVP_M4A3', 'Pistol', 2, 'M4A3', sel=1900, fire='rsvp/m4a3/fire', snd=('rsvp/m4a3/magout', 'rsvp/m4a3/magin', 'rsvp/m4a3/slidefwd'), **PIS)
gun('RSVP_Pistolet', 'Black Handgun', 2, 'Pistolet', sel=1910, fire='rsvp/pistolet/fire', snd=('rsvp/pistolet/magout', 'rsvp/pistolet/magin', 'rsvp/pistolet/slideback'), **PIS)
gun('RSVP_PistoletBlue', 'Blue Handgun', 2, 'PistoletBlue', sel=1920, fire='rsvp/pistolet/fire', snd=('rsvp/pistolet/magout', 'rsvp/pistolet/magin', 'rsvp/pistolet/slideback'),
    **dict(PIS, tics=6, alt='burst', alt_n=3, alt_t=4))
# ---- slot 3: the shotguns (RS: 7 pellets 5.6/0 Doom's; SSG 10 pellets 11.25/7.097, both barrels a pull)
PUMP = dict(ammo='Shell', kind='shell', rt=14, chambered=False, pellets=7, spread=(5.6, 0), tics=37, alt='slug')
gun('RSVP_Steelgun', 'Steelgun', 3, 'PumpM37', sel=1300, cap=8, fire='rsvp/shotgun/m37_fire', snd=('', 'rsvp/shotgun/m37_load', 'rsvp/shotgun/m37_rack'), **PUMP)
gun('RSVP_ShotgunPlus', 'Shotgun', 3, 'PumpDoom', sel=1310, cap=8, fire='weapons/shotgf', snd=('', 'rsvp/shotgun/doom_load', 'rsvp/shotgun/doom_rack'), **PUMP)
gun('RSVP_SSGPlus', 'Super Shotgun', 3, 'SSG', sel=1350, ammo='Shell', cap=2, kind='break', rt=50, chambered=False, pellets=10, spread=(11.25, 7.097), cpp=2, tics=20,
    fire='weapons/sshotf', snd=('rsvp/dbarrel/open', 'rsvp/dbarrel/load', 'rsvp/dbarrel/close'), alt='onebarrel')
gun('RSVP_QuadSuper', 'Quad Super', 3, 'BullpupPump', sel=1360, cap=4, fire='rsvp/shotgun/bullpup_fire', snd=('', 'rsvp/shotgun/bullpup_load', 'rsvp/shotgun/bullpup_rack'),
    **dict(PUMP, pellets=20, spread=(11.25, 7.097), tics=40))
gun('RSVP_AssaultShotgun', 'Assault Shotgun', 3, 'AssaultShotgun', sel=1320, ammo='Shell', cap=14, rt=45, racks=True, pellets=7, spread=(5.6, 0), auto=True, tics=28,
    fire='weapons/shotgf', snd=('rsvp/rifle/magout', 'rsvp/rifle/magin', 'rsvp/rifle/rackback'), alt='slug')
# ---- slot 4: the revolvers (RS: 13-23, 0.6/0.2, firetics 6, alt fan up to 8)
REV = dict(kind='cylinder', rt=55, chambered=False, dmg=(13, 23), spread=(0.6, 0.2), tics=6, fire='rsvp/revolver/fire',
           snd=('rsvp/revolver/open', 'rsvp/revolver/load', 'rsvp/revolver/close'), alt='fan', alt_n=8, alt_t=4)
gun('RSVP_Moonlight', 'Moonlight', 4, 'Moonlight', sel=1400, cap=6, **REV)
gun('RSVP_Sunset', 'Sunset', 4, 'Sunset', sel=1410, cap=6, **REV)
gun('RSVP_ColaRevolver', 'Cola Revolver', 4, 'Cola', sel=1420, cap=12, **REV)
# ---- slot 5: the rifles (RS: 14-24, 0.3/0.1, single fire, firetics 6, alt single -> burst 3 -> auto)
RIF = dict(cap=20, rt=45, racks=True, dmg=(14, 24), spread=(0.3, 0.1), tics=6, fire='rsvp/rifle/fire',
           snd=('rsvp/rifle/magout', 'rsvp/rifle/magin', 'rsvp/rifle/rackback'), alt='selectfire')
gun('RSVP_Rifle', 'Rifle', 5, 'Rifle', sel=1500, **RIF)
gun('RSVP_M16', 'M16', 5, 'M16', sel=1510, **RIF)
# ---- slot 6: the SMGs (RS: 7-15, 0.9/0.3, auto firetics 3, alt shred = twice the rate)
SMG = dict(rt=40, racks=True, dmg=(7, 15), spread=(0.9, 0.3), auto=True, tics=3, alt='shred',
           snd=('rsvp/rifle/magout', 'rsvp/rifle/magin', 'rsvp/rifle/rackback'))
gun('RSVP_SMG', 'SMG', 6, 'SMG', sel=1600, cap=35, fire='rsvp/m4a3/fire', **SMG)
gun('RSVP_Tec9', 'Tec9', 6, 'Tec9', sel=1610, cap=32, fire='rsvp/pistolet/fire', **SMG)
# ---- slot 7: the chainguns (RS: from the reserve, 5.6/0, auto 4, first two accurate; the chaingun spins up 10)
CG = dict(kind='none', spread=(5.6, 0), auto=True, tics=4, acc=2, fire='rsvp/chaingun/fire')
gun('RSVP_ChaingunPlus', 'Chaingun', 7, 'Chaingun', sel=700, spin=10, alt='spin', **CG)
gun('RSVP_MachineGun', 'Machine Gun', 7, 'MachineGun', sel=710, alt='launcher', alt_class='RSVP_LauncherGrenade', **dict(CG, fire='rsvp/machinegun/fire'))
gun('RSVP_RotaryGun', 'Rotary Gun', 7, 'RotaryGun', sel=720, spin=10, alt='spin', **CG)
# ---- slot 8: the launchers (RS: Doom's rocket, auto 20; RL 7, RPG 6; the rotary from the reserve)
gun('RSVP_LauncherPlus', 'Rocket Launcher', 8, 'RocketLauncher', sel=2500, ammo='RocketAmmo', cap=7, rt=50, chambered=False, shot='Rocket', auto=True, tics=20,
    fire='weapons/rocklf', snd=('rsvp/rocket/magout', 'rsvp/rocket/magin', 'rsvp/rocket/cycle'), alt='homing')
gun('RSVP_RPG', 'RPG', 8, 'RPG', sel=2510, ammo='RocketAmmo', cap=6, rt=50, chambered=False, shot='Rocket', auto=True, tics=20,
    fire='rsvp/rocket/rpg_fire', snd=('rsvp/rocket/rpg_magout', 'rsvp/rocket/rpg_magin', 'rsvp/rocket/cycle'), alt='homing')
gun('RSVP_RotaryLauncher', 'Rotary Launcher', 8, 'RotaryLauncher', sel=2520, ammo='RocketAmmo', kind='none', shot='Rocket', tics=20,
    fire='rsvp/rocket/fire', alt='salvo', alt_n=3)
# ---- slot 9: plasma and the rail (RS: Doom's plasma, auto 3, release 20, a 50-cell magazine; rail 464-688, 10 a shot)
PLAS = dict(ammo='Cell', cap=50, rt=45, chambered=False, shot='PlasmaBall', auto=True, tics=3, release=20,
            snd=('rsvp/plasma/magout', 'rsvp/plasma/magin', ''), alt='overcharge', alt_n=5)
gun('RSVP_PlasmaPlus', 'Plasma Rifle', 9, 'PlasmaRifle', sel=100, fire='weapons/plasmaf', **PLAS)
gun('RSVP_PlasmaRifleBlue', 'Blue Plasma Rifle', 9, 'PlasmaRifleBlue', sel=110, fire='weapons/plasmaf', **PLAS)
gun('RSVP_PlasmaCarbine', 'Plasma Carbine', 9, 'PlasmaCarbine', sel=120, fire='weapons/plasmaf', **dict(PLAS, shot='PlasmaBall1', alt='burst', alt_n=3, alt_t=3))
gun('RSVP_Railgun', 'Railgun', 9, 'Railgun', sel=130, ammo='Cell', cap=50, rt=45, chambered=False, rail=True, rail_color='20 60 255', dmg=(464, 688), rps=10, tics=18,
    fire='rsvp/rail/fire', snd=('rsvp/rail/magout', 'rsvp/rail/magin', ''), alt='railcharge')
gun('RSVP_Bolter', 'Bolter', 9, 'Bolter', sel=140, ammo='Cell', cap=10, rt=40, chambered=False, shot='RSVP_BolterBolt', tics=18,
    fire='rsvp/plasma/fire', snd=('rsvp/plasma/magout', 'rsvp/plasma/magin', ''), alt='burst', alt_n=3, alt_t=5)
# ---- slot 0: the BFGs, the flamers, the Unmaker (RS: BFG 40 of a 160 cell, a 30-tic charge; flamers 11-17, auto 2)
BFG = dict(ammo='Cell', cap=160, rt=60, chambered=False, shot='BFGBall', rps=40, charge=30, charge_snd='weapons/bfgf', tics=10, auto=True, release=20,
           snd=('rsvp/bfg/magout', 'rsvp/bfg/magin', 'rsvp/bfg/close'), alt='oldbfg')
gun('RSVP_BFGPlus', 'BFG 9000', 0, 'BFG', sel=2800, **BFG)
gun('RSVP_BFG10K', 'BFG 10000', 0, 'BFGHeavy', sel=2805, **dict(BFG, shot='RSVP_BFGBallHeavy', snd=('rsvp/bfg/heavy_magout', 'rsvp/bfg/heavy_magin', 'rsvp/bfg/close')))
gun('RSVP_BFGRifle', 'BFG Rifle', 0, 'BFGRifle', sel=2810, **dict(BFG, charge_snd='rsvp/bfg/charge', tics=30, auto=False))
FLM = dict(ammo='Cell', cap=100, rt=50, chambered=False, dmg=(11, 17), spread=(1.0, 0.33), auto=True, tics=2, fire='rsvp/flame/fire',
           snd=('rsvp/plasma/magout', 'rsvp/plasma/magin', ''), alt='napalm')
gun('RSVP_Flamer', 'Flame Cannon', 0, 'Flamer', sel=3000, shot='RSVP_FlameShot', alt_class='RSVP_NapalmShot', **FLM)
gun('RSVP_Flamethrower', 'Flamethrower', 0, 'Flamethrower', sel=3010, shot='RSVP_NapalmShot', alt_class='RSVP_FlameShot', **FLM)
gun('RSVP_Unmaker', 'Unmaker', 0, 'Unmaker', sel=2850, ammo='Cell', cap=100, rt=50, chambered=False, shot='RSVP_UnmakerBolt', auto=True, tics=1,
    fire='rsvp/unmaker/loop', snd=('rsvp/bfg/magout', 'rsvp/bfg/magin', ''), alt='overcharge', alt_n=3)

# Doom's pickups -> Vanilla+'s guns, in the order handed out (RS weaponset.zs WM_Pickup*.PlusGuns, this pack's names)
PLUS_PICKUPS = {
    'RSVP_PickupPistol': ['RSVP_M4A3', 'RSVP_Pistolet', 'RSVP_PistoletBlue'],
    'RSVP_PickupShotgun': ['RSVP_Steelgun', 'RSVP_ShotgunPlus', 'RSVP_Moonlight', 'RSVP_Sunset', 'RSVP_ColaRevolver', 'RSVP_SMG', 'RSVP_Tec9'],
    'RSVP_PickupSuperShotgun': ['RSVP_SSGPlus', 'RSVP_QuadSuper', 'RSVP_AssaultShotgun'],
    'RSVP_PickupChaingun': ['RSVP_ChaingunPlus', 'RSVP_MachineGun', 'RSVP_Rifle', 'RSVP_M16', 'RSVP_RotaryGun'],
    'RSVP_PickupRocketLauncher': ['RSVP_LauncherPlus', 'RSVP_RPG', 'RSVP_RotaryLauncher'],
    'RSVP_PickupPlasmaRifle': ['RSVP_PlasmaPlus', 'RSVP_PlasmaRifleBlue', 'RSVP_PlasmaCarbine', 'RSVP_Bolter', 'RSVP_Flamer', 'RSVP_Flamethrower', 'RSVP_Railgun'],
    'RSVP_PickupBFG9000': ['RSVP_BFGPlus', 'RSVP_BFG10K', 'RSVP_BFGRifle', 'RSVP_Unmaker'],
    'RSVP_PickupChainsaw': ['RSVP_ChainsawPlus', 'RSVP_HeavyChainsaw', 'RSVP_LongbarChainsaw'],
}
# the floor look of each (RS TEXTURES.vp_pickups where RS_Main had art, else Doom's nearest pickup sprite)
LOOK = {'RSVP_Steelgun': 'VPSGA0', 'RSVP_ShotgunPlus': 'VPSGA0', 'RSVP_QuadSuper': 'VPAGA0', 'RSVP_AssaultShotgun': 'VPAGA0',
        'RSVP_ChaingunPlus': 'VPMNA0', 'RSVP_MachineGun': 'VPMGA0', 'RSVP_RotaryGun': 'VPMNA0', 'RSVP_BFGPlus': 'VPBFA0', 'RSVP_BFG10K': 'VPBTA0',
        'RSVP_BFGRifle': 'VPBFA0', 'RSVP_Rifle': 'VPRIA0', 'RSVP_M16': 'VPRIA0', 'RSVP_SMG': 'VPSMA0', 'RSVP_Tec9': 'VPSMA0',
        'RSVP_Flamer': 'VPFTA0', 'RSVP_Flamethrower': 'VPFTA0', 'RSVP_Railgun': 'VPRAA0', 'RSVP_M4A3': 'PISTA0', 'RSVP_Pistolet': 'PISTA0',
        'RSVP_PistoletBlue': 'PISTA0', 'RSVP_Moonlight': 'PISTA0', 'RSVP_Sunset': 'PISTA0', 'RSVP_ColaRevolver': 'PISTA0', 'RSVP_SSGPlus': 'SGN2A0',
        'RSVP_LauncherPlus': 'LAUNA0', 'RSVP_RPG': 'LAUNA0', 'RSVP_RotaryLauncher': 'LAUNA0', 'RSVP_PlasmaPlus': 'PLASA0', 'RSVP_PlasmaRifleBlue': 'PLASA0',
        'RSVP_PlasmaCarbine': 'PLASA0', 'RSVP_Bolter': 'PLASA0', 'RSVP_Unmaker': 'BFUGA0', 'RSVP_ChainsawPlus': 'CSAWA0', 'RSVP_HeavyChainsaw': 'CSAWA0',
        'RSVP_LongbarChainsaw': 'CSAWA0'}
# the start of a Vanilla+ game: the pistol (Doom's start), fists, 50 bullets
START = ['RSVP_M4A3', 'RSVP_Fist']
