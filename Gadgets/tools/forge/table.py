"""HOW EACH IS HELD: k times the forged size, R the way it is turned, at where its middle goes (the right hand's controller, cm: x ahead, y left, z up), most: how far each finger may close."""
from holds import *
G = np.array([-.6, .9, -4.2])                                   # the middle of the fist
PINCH = (1.7, 1.7, 1.9, 2.3, 2.4); RIM = (3, 2.2, 2.2, 2.3, 2.4)
TABLE = dict(
    stick=dict(k=.86, R=LEAN @ FWD, at=G + LEAN @ np.array([.3, 0, 1.2])),
    scanner=dict(k=.80, R=LEAN @ BACK, at=G + LEAN @ np.array([0, 0, 6.6])),
    beacon=dict(k=.70, R=LEAN @ FWD, at=G + LEAN @ np.array([0, 0, -.8]) + (.7, 1.1, 0)),
    decoy=dict(k=.85, R=SAME, at=(4.5, 8.0, -1.6), most=RIM),
    pad=dict(k=.80, R=UP, at=(4.8, 8.6, -1.6), most=RIM),
    burner=dict(k=.80, R=UP, at=(4.8, 8.0, -1.6), most=RIM),
    mine_charge=dict(k=.90, R=BACK, at=(1.5, 6.2, -2.5), most=RIM),
    mine_arms=dict(k=.80, R=BACK, at=(1.5, 6.4, -2.5), most=RIM),
    mine_trip=dict(k=.80, R=NOSE, at=(-1.6, 5.4, -2.5), drop=('mine_beam',), most=RIM),
    mine_ball=dict(k=.85, R=SAME, at=G + (1.2, 2.6, 0)),
    shield=dict(k=.80, R=SAME, at=G + (.9, 1.8, 6.0)),
    alarm=dict(k=.80, R=BACK, at=(1.0, 6.0, -2.0), most=RIM),
    handset=dict(k=.80, R=BACK, at=(0, 8.0, -1.0)),
    stinger=dict(k=1.15, R=SAME, at=(5.2, 2.7, -1.4), most=PINCH),
    car=dict(k=.75, R=NOSE, at=(1.0, 5.5, -3.0)),
    # folded, by its legs; the head stands over the fist
    sentry_cannon=dict(k=.62, R=SAME, legs=1), sentry_gatling=dict(k=.55, R=SAME, legs=1), sentry_light=dict(k=.62, R=SAME, legs=1),
    head_gun=dict(old='held_gun', at=(1.0, 9.2, 1.5)), head_missile=dict(old='held_sentry_missile', at=(1.5, 7.6, 3.0)), head_flame=dict(old='held_sentry_flame', at=(1.0, 7.6, 3.0)), head_shock=dict(old='held_sentry_shock', at=(1.0, 7.4, 3.0)),
    empty=dict(none=1))
