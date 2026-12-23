#!/usr/bin/env python3
"""TOOL ONLY. The sounds of bowling and ski ball (ArcadeSystems/sounds/rsqas/room/lane_*.ogg, ski_*.ogg), made with tools/arcade/room_sounds.py's tools and out of the
same CC0 recordings (Kenney, rubberduck, Ben Burnes: listed at its top). The knock of a pin, the roll and the crash are made here.
    lanes_sounds.py <A's folder> <B's folder> [name ...]"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import numpy as np
import room_sounds as Q
from room_sounds import *  # noqa: F401,F403
from room_sounds import R, T, sound, rec, onset, lp, hp, bp, ping, mix, room, peak, unit, noise, slow, sat, fade, ringnoise, ringed, onring, ringroom, clack
Q.MADE.clear()
g = lambda: Q.rng                                                  # (main gives each sound its own)


def knock(hard, p=1.0):                                          # maple under a hard skin, on another: hollow, dry, high
    s = .34; f = p * g().uniform(.985, 1.015); x = ping(s, [(873 * f, .085, .55), (1318 * f, .13, 1.0), (1985 * f, .075, .55), (2890 * f, .05, .42 * hard), (4260 * f, .028, .36 * hard), (402 * f, .07, .35)])
    w = peak(onset(rec('KIMP', 'impactWood_%s_00%d' % ('heavy' if hard > .8 else 'medium' if hard > .4 else 'light', g().integers(5)), pitch=1.35 * p))); c = hp(noise(s), 1800) * np.exp(-T(s) * 900)
    return sat(lp(mix(s, (0, .8, peak(x)), (0, .55 + .2 * hard, w), (0, .25 * hard, peak(c))), 2600 + 6500 * hard), 1 + hard)
def thump(f, d, s=.5): t = T(s); return np.sin(2 * np.pi * np.cumsum(f * (1 + .7 * np.exp(-t * 38))) / R) * np.exp(-t / d)


@sound(-20, True, 5)
def lane_roll():        # fourteen pounds on maple, a strip at a time: a rumble that has the length of the lane in it. Its pitch goes with its speed
    s = 3.0; t = T(s); w = 2 * np.pi
    low = unit(ringnoise(s, 45, 190, -4)) * slow(s, 9, .8, 1.1); mid = unit(ringnoise(s, 260, 900, -6)) * slow(s, 15, .55, 1.05)
    turn = 5 / 1.0; wob = 1 + .22 * np.sin(w * turn * t) + .10 * np.sin(w * 2 * turn * t + 1)                        # it is not quite round, and has three holes in it
    seams = onring(s, *[(k * s / 27 + g().uniform(-.01, .01), g().uniform(.25, .7), fade(lp(ping(.05, [(210, .04, 1), (640, .02, .5)]), 1400), .001, .02)) for k in range(27)])
    y = (low + .33 * mid) * wob + .30 * unit(seams); return ringroom(y, .35, 1.6, 700)
@sound(-4)
def lane_drop():        # set down on the boards from too high up
    return room(mix(.7, (0, 1, thump(62, .11)), (0, .5, thump(118, .05)), (0, .55, peak(lp(onset(rec('KIMP', 'impactPlank_medium_002', pitch=.62)), 2400))), (.13, .22, thump(70, .06, .3)), (.21, .1, thump(74, .05, .3))), .22, 1.0, 1400, .4)
@sound(-9)
def lane_pin1(): return room(knock(.2, .98), .2, 1.0, 2200, .35)
@sound(-6)
def lane_pin2(): return room(knock(.6, 1.0), .2, 1.0, 2600, .4)
@sound(-4)
def lane_pin3(): return room(mix(.5, (0, 1, knock(1.0, 1.03)), (.028, .35, knock(.5, .93))), .22, 1.1, 3000, .45)
@sound(-3)
def lane_crash():       # into the pocket: the ball, and ten of them at once, and what they do to each other and the boards after it
    p = [(0, .9, thump(74, .09)), (0, .9, knock(1.0, .96)), (.012, .8, knock(1.0, 1.05))]
    for k in range(30): a = .02 + abs(g().normal(0, .20)); p.append((a, .75 * np.exp(-a * 3.0) * g().uniform(.4, 1), knock(g().uniform(.4, 1), g().uniform(.86, 1.12))))
    p += [(.42 + .13 * k, .16 * .8 ** k, knock(.2, g().uniform(.8, .95))) for k in range(6)]
    return room(sat(mix(1.7, *p), 1.5), .28, 1.3, 2600, .7)
@sound(-7)
def lane_gutter():      # over the edge, and along the trough
    roll = unit(bp(noise(1.0), 120, 420)) * np.interp(T(1.0), [0, .08, .5, 1], [0, 1, .5, 0]); return room(mix(1.25, (0, 1, thump(88, .07)), (0, .6, peak(lp(onset(rec('KIMP', 'impactWood_heavy_003', pitch=.6)), 1700))), (.10, .35, thump(96, .05, .3)), (.05, .28, peak(roll))), .22, 1.0, 1300, .4)
@sound(-7)
def lane_pit():         # against the curtain, and down on the mat
    return room(mix(.8, (0, .8, peak(lp(onset(rec('KIMP', 'impactSoft_heavy_001', pitch=.7)), 1200))), (.05, .7, thump(56, .1)), (.2, .3, thump(64, .07, .3))), .3, 1.2, 900, .5)
@sound(-12)
def lane_bar():         # a motor, a chain, the bar on its stop
    s = 1.5; t = T(s); m = np.sign(np.sin(2 * np.pi * 73 * t + 2 * np.sin(2 * np.pi * 3 * t))) * .4 + bp(noise(s), 300, 1400) * .5; m = lp(m, 900) * np.interp(t, [0, .06, 1.2, 1.32, 1.5], [0, 1, .85, 0, 0])
    links = [(.06 + k * .06, g().uniform(.08, .16), peak(onset(rec('KIMP', 'impactMetal_light_00%d' % (k % 5), pitch=.7)))) for k in range(18)]
    return room(lp(mix(1.7, (0, .5, clack(1, .5)), (0, .45, peak(m)), *links, (1.24, .9, clack(3, .45)), (1.24, .5, thump(84, .06, .3))), 3400), .25, 1.1, 1500, .4)
@sound(-12)
def lane_set():         # the pins put down on the boards again
    return room(mix(.6, *[(abs(g().normal(0, .016)) + .02, g().uniform(.3, .7), knock(.25, g().uniform(.72, .82))) for _ in range(9)], (.0, .5, thump(92, .05, .3))), .25, 1.1, 1700, .4)
@sound(-10)
def lane_return():      # up out of the tunnel, over the lip, along the rubber, against the others
    s = 2.3; roll = unit(ringnoise(s, 60, 420, -4)) * np.interp(T(s), [0, .5, .9, 1.0, 1.9, 2.0], [.1, .55, 1, .7, .45, 0]); return room(lp(mix(2.5, (0, .8, peak(roll)), (.92, .7, thump(78, .07)), (.92, .3, clack(2, .5)), (1.96, .55, clack(4, .6)), (1.96, .4, thump(120, .04, .2))), 2600), .22, 1.0, 1200, .35)
@sound(-22, True, 5)
def ski_roll():         # a small wooden ball on a wooden ramp
    s = 2.0; grit = onring(s, *[(k * s / 34 + g().uniform(-.012, .012), g().uniform(.2, .7), fade(ping(.03, [(520, .025, 1), (1240, .012, .5)]), .001, .012)) for k in range(34)])
    return ringroom(unit(ringnoise(s, 150, 640, -4)) + .30 * unit(ringnoise(s, 900, 2600, -4)) + .32 * unit(grit), .22, .9, 1500) * (1 + .15 * np.sin(2 * np.pi * 8 * T(s)))
def tock(p, hard=.6): return mix(.3, (0, .8, peak(ping(.25, [(610 * p, .06, 1), (980 * p, .05, .6), (1720 * p, .03, .35 * hard)]))), (0, .6, peak(onset(rec('KIMP', 'impactWood_light_00%d' % g().integers(5), pitch=.9 * p)))))
@sound(-9)
def ski_ramp(): return room(mix(.4, (0, .8, tock(.62)), (0, .5, thump(130, .05, .3))), .15, .8, 1800, .25)
@sound(-9)
def ski_knock(): return room(tock(1.05, .8), .15, .8, 2400, .25)
@sound(-8)
def ski_drop():         # off the ring, through the hole, down the chute
    return room(mix(1.1, (0, .5, tock(1.2)), (.05, .8, tock(.72)), (.16, .4, tock(.62)), (.22, .35, peak(bp(noise(.6), 180, 900) * np.interp(T(.6), [0, .1, .6], [0, 1, 0]))), (.27, .22, tock(.66)), (.44, .20, tock(.58)), (.70, .35, tock(.52))), .2, .8, 1700, .3)
@sound(-8)
def ski_balls():        # the gate lifts and nine of them come down
    s = 1.9; p = [(0, .5, clack(3, .55)), (.03, .35, peak(onset(rec('KIMP', 'impactMetal_medium_001', pitch=.7))))] + [(.18 + k * .115 + g().uniform(-.02, .02), g().uniform(.45, .8), tock(g().uniform(.82, 1.05))) for k in range(9)] + [(.3 + k * .118, .25, tock(g().uniform(1.0, 1.2))) for k in range(9)]
    roll = unit(ringnoise(1.4, 160, 800, -4)) * np.interp(T(1.4), [0, .2, 1.1, 1.4], [0, 1, .8, 0]); return room(mix(s, (.15, .35, peak(roll)), *p), .18, .8, 2000, .3)
@sound(-13)
def ski_button(): return room(mix(.3, (0, .8, peak(onset(rec('SMOL', 'Click Button 1')))[:int(.12 * R)]), (0, .35, clack(1, .7))), .12, .6, 2600, .2)


if __name__ == '__main__': Q.main()
