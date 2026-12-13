# quest_touch.py: the Quest Touch controller drawing, one source for every picture of it:
#   design/readme_art/make_controls_quest2.py   screens/keys_controllers.png (the front page)
#   tools/howtoplay/gen_howtoplay.py            Controls/graphics/RSQCTPAD.png (How To Play's CONTROLS tab, in-game)
# draw_controller(g, S, YO, cx, s): one controller on the ImageDraw g of a canvas drawn S times its size, its centre
# column at cx, YO pixels down; s=+1 the left controller (its inner side, where the face buttons are, to +x), s=-1 the
# right one (the same shapes mirrored). Returns its points (unscaled, without YO):
#   TRIG_OUT STICK_OUT UP_IN LO_IN GRIP_IN  where the front page's lines end (the edge of each part)
#   up lo                                    the upper (Y / B) and lower (X / A) face buttons' centres
#   stick trig grip menu                     the stick's centre, the trigger's and the grip's dashed boxes' centres, the menu button
BODY=(46,46,54); BODY2=(60,60,70); EDGE=(178,178,192); BTN=(88,88,100); DASH=(110,205,110)


def draw_controller(g, S, YO, cx, s):
    P = lambda x, y: (x * S, (y + YO) * S)

    def ell(cx, cy, rx, ry, fill=None, outline=None, w=0):
        g.ellipse([(cx - rx) * S, (cy - ry + YO) * S, (cx + rx) * S, (cy + ry + YO) * S], fill=fill, outline=outline, width=int(w * S))

    def dashbox(x0, y0, x1, y1):
        x0, x1 = min(x0, x1), max(x0, x1)
        for a, c in [((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))]:
            Ln = ((c[0] - a[0]) ** 2 + (c[1] - a[1]) ** 2) ** .5; k = max(2, int(Ln // 12))
            for i in range(0, k, 2):
                t0, t1 = i / k, min(1, (i + 1) / k)
                g.line([P(a[0] + (c[0] - a[0]) * t0, a[1] + (c[1] - a[1]) * t0), P(a[0] + (c[0] - a[0]) * t1, a[1] + (c[1] - a[1]) * t1)], fill=DASH, width=4 * S)

    X = lambda dx: cx + s * dx
    # tracking ring (forward, over the thumb)
    ell(X(-8), 150, 150, 96, outline=EDGE, w=26); ell(X(-8), 150, 150, 96, outline=BODY2, w=20)
    # handle
    hp = [(X(-88), 330), (X(80), 330), (X(66), 500), (X(48), 585), (X(-28), 600), (X(-62), 560), (X(-98), 420)]
    g.polygon([P(*p) for p in hp], fill=BODY, outline=EDGE, width=3 * S)
    ell(X(10), 588, 40, 22, fill=BODY, outline=None)
    # face
    ell(cx, 300, 142, 100, fill=BODY2, outline=EDGE, w=3)
    # trigger (front, under the index finger) and grip (inner side, under the middle finger)
    dashbox(X(-38), 196, X(58), 230); dashbox(X(74), 420, X(108), 535)
    # stick, buttons, menu
    st = (X(-52), 288); ell(*st, 46, 46, fill=(36, 36, 42), outline=EDGE, w=3); ell(*st, 29, 29, fill=BTN, outline=EDGE, w=2)
    up = (X(62), 258); lo = (X(44), 322)
    ell(*up, 23, 23, fill=BTN, outline=EDGE, w=2); ell(*lo, 23, 23, fill=BTN, outline=EDGE, w=2)
    ell(X(2), 372, 9, 9, fill=BTN, outline=EDGE, w=2)
    return dict(TRIG_OUT=(X(-38), 213), STICK_OUT=(X(-98), 288), UP_IN=(X(85), 258), LO_IN=(X(67), 322), GRIP_IN=(X(108), 478),
                up=up, lo=lo, stick=st, trig=(X(10), 213), grip=(X(91), 478), menu=(X(2), 372))


# the left controller's extent around its centre column (s=+1), unscaled, as drawn at S=3 (measured): the ring's left edge to the grip box's right,
# the ring's top to the handle's foot
EXTENT = dict(left=-160, right=144, top=52, bottom=612)
