"""TOOL ONLY. RIP'S WING of the training hall: eight rooms for RSQ Companion (owner 2026-12-24 18:51: "we need a dedicated training room for the companion ... it needs to cover all of his features").
The boards, the second boards (what he does by himself), the rooms. gen_classroom.py calls it; the lessons are Controls/zscript/rsqct/room_rip.zs."""
# THE ORDERS BY THE NAMES THEY HAVE ON THE WHEEL (Wheel/zscript/wheel/wr_q_items.zs; renamed 2026-12-29, and three of them wait for you to point and pull the trigger), AND NO STEP THAT
# ASKS FOR THE MAIN GRIP: on QuestZDoom 17.3 with RSQoopaControls it is the modifier and no mod hears it. 2026-12-31
BOARD = {
    24: ("ORDERS", "GREEN", "THE WHEEL: HOLD RIGHT GRIP, CLICK THE RIGHT STICK",
         ["PRESS A ON HIM: HE STAYS. PRESS A AGAIN: HE COMES", "EMPTY HAND ON HIS SHOULDER: HE WAITS UNTIL YOU TAKE IT OFF",
          "HIS WHEEL: OPEN THE WHEEL, POINT AT THE MIDDLE, PULL THE MAIN TRIGGER. PICK GO WHERE I POINT, THEN POINT AT THE FLOOR, PULL THE TRIGGER",
          "PICK SIC 'EM. POINT AT THE MONSTER, PULL THE TRIGGER: HE KILLS IT", "PICK HOLD FIRE: HE STOPS SHOOTING. PICK FIRE AT WILL: HE SHOOTS", "PHOTO: BOTH EMPTY HANDS UP OVER YOUR EYES, SQUEEZE THE OFF GRIP"]),
    25: ("HIS GUNS", "PURPLE", "HE CARRIES WHAT YOU CARRY",
         ["HOLD A GUN AND PICK BOOM BROTHERS ON HIS WHEEL: HE USES WHAT YOU USE", "PULL THE GUN OFF THE FLOOR TO YOUR HAND AND HOLD IT AT HIS CHEST: HE HAS THAT ONE TOO",
          "WATCH THE NUMBERS OVER HIS GUN GO FROM GREEN TO RED, THEN WATCH HIM RELOAD", "HIS LASER IS ON THE ONE HE SHOOTS NEXT: YOU KILL THE OTHER ONE",
          "PRESS A ON HIM TWICE, FAST: HIS GUNS, THEIR LEVELS AND UPGRADES. RESPEC LETS YOU PICK AGAIN"]),
    26: ("TEAMWORK", "BLUE", "HE FIGHTS WITH YOU, NOT FOR YOU",
         ["TWO BUZZES IN ONE HAND: A MONSTER BEHIND YOU ON THAT SIDE. TURN AND SHOOT", "STAND BACK, PICK FRAG OUT, POINT AT THE CROWD, PULL THE TRIGGER",
          "HE GRABS ONE BY THE NECK FOR YOU: SHOOT IT", "HE PUNCHES ONE INTO THE AIR FOR YOU: SHOOT IT", "SHOOT THIS ONE. HE LEAVES YOU THE LAST SHOT",
          "HIGH FIVE: HE COMES OVER WITH HIS HAND UP. TOUCH IT"]),
    27: ("HIS TOYS", "YELLOW", "WHAT YOU HAVE LOADED, HE USES. WATCH",
         ["THE SHIELDSAW: HE THROWS IT, IT COMES BACK. THEN HE HITS WITH IT", "A GRENADE", "THE GRAPPLE: HE FLIES IN AND KICKS", "THE WHIP, THEN THE SABER", "THE UPPERCUT", "THE SPRING MINE"]),
    28: ("YOUR BACKUP", "CYAN", "HE LOOKS AFTER YOU. YOU LOOK AFTER HIM",
         ["YOU ARE BADLY HURT: HE THROWS YOU A STIMPACK", "YOUR GUN IS EMPTY: HE THROWS YOU AMMO", "HE IS DOWN: KILL THE MONSTER THAT DID IT AND HE GETS UP, HOWEVER FAR AWAY YOU ARE",
          "YOU ARE DOWN: STAY THERE. HE RUNS TO YOU AND GETS YOU UP"]),
    29: ("VERSUS", "RED", "HE IS ALSO THE BEST ENEMY YOU HAVE. NOBODY GETS HURT IN THIS ROOM",
         ["PICK DUEL ON HIS WHEEL. THREE SECONDS, THEN FIGHT", "SABERS: HOLD YOURS AND PICK DUEL. PUT YOUR BLADE IN THE WAY OF HIS. THREE TOUCHES WIN",
          "PICK HUNT ME. HE COMES DOWN YOUR TRAIL, OR GOES AROUND AND CUTS YOU OFF. HIDE, STAY LOW, KEEP QUIET, SHOOT FIRST"]),
    30: ("WHO HE IS", "WHITE", "THE BUTTONS ON YOUR LEFT CHANGE HIM. WHAT YOU PICK STAYS PICKED",
         ["OUTFIT: 30 OF THEM", "CHARACTER: ROOKIE, VETERAN, MANIAC, GUARDIAN OR HIMSELF", "SQUAD: RIP, OR TWO, OR THREE OF THEM", "LIGHTS OUT: THE LAMP ON HIS HELMET SHINES WHERE HE LOOKS",
          "LOOK AT YOUR OFF WRIST LIKE A WATCH: YOU SEE WHAT HE SEES", "STAND STILL A WHILE: HE SITS DOWN. WALK AWAY AND HE COMES"]),
    31: ("SQUAD TACTICS", "BROWN", "THE FLOOR BUILDS WHAT YOU NEED. WATCH IT",
         ["STAY ON THE MARK AND SHOOT: HE GOES AROUND THE SIDE", "NOW YOU GO AROUND: HE KEEPS THEM BUSY", "THREE MARINES: ONE LEFT, ONE RIGHT, ONE WITH YOU", "A BIG ONE: ALL OF YOU SHOOT IT",
          "MARINE DOWN: ANOTHER GETS HIM UP", "STAND STILL AT THE DOORWAY. THEY NOD: GO IN", "THE WALLS DROP: A REAL FIGHT. USE THE COVER"]),
}
FACTS = {   # what he does by himself: no step can ask it of him
    24: ("HE KEEPS UP", ["HE OPENS DOORS, RIDES LIFTS AND TAKES TELEPORTERS AFTER YOU", "HE NEVER PRESSES A SWITCH AND NEVER WAKES A MONSTER", "YOU WALK THROUGH HIM. YOUR SHOTS GO THROUGH HIM", "HE SHAKES HIS HEAD: HE CAN'T GET THERE",
                         "OFF HAND: FIST UP = STAY. PULL IT TO YOUR CHEST = COME. POINT = GO"]),
    25: ("HE STOCKS UP", ["PICK UP A GUN AND HE HAS ONE TOO", "PICK UP AMMO AND HE GETS HIS SHARE", "YOUR ATTACHMENTS ARE ON HIS GUNS", "HE PICKS THE GUN THAT FITS THE FIGHT", "HIS GUNS AND HIS FISTS EARN XP. YOU CHOOSE THE UPGRADES", "BEAM: AN UPGRADE ONLY HIS GUNS CAN HAVE"]),
    26: ("HE THINKS", ["EASY FIGHT: HE LEAVES YOU THE KILLS. HARD FIGHT: HE HOLDS NOTHING BACK", "HE STAYS OUT OF YOUR LINE OF FIRE", "WHILE YOU RELOAD HE COVERS YOU", "AT A DOOR HE TAKES THE OTHER HALF OF THE ROOM",
                       "HAND UP, LASER BACK THE WAY YOU CAME: HE SAYS FALL BACK"]),
    27: ("GOOD TO KNOW", ["WHIP, UPPERCUT AND MINE: TURN ON EVERY TOY IN HIS MENU", "HIS SABER COMES OUT WHEN YOURS IS OUT", "SHIELD AND SABER ALSO STOP SHOTS AT HIM", "HE GRAPPLES AFTER YOU WHERE HE CAN'T CLIMB", "HE DIVES FROM A ROCKET AND TIME SLOWS"]),
    28: ("HE NEVER DIES", ["BOTH HANDS BUZZ THREE TIMES: HE IS DOWN", "OR WALK TO HIM AND PRESS A", "20 SECONDS TO HELP HIM, LESS EACH TIME", "BOTH DOWN? KILL WHAT GOT HIM AND HE COMES FOR YOU",
                           "LEAVE HIM DOWN TOO OFTEN AND HE TURNS ON YOU. BEAT HIM AND HELP HIM UP TO MAKE PEACE"]),
    29: ("PLAY FAIR", ["AGAINST ME: HE HUNTS YOU, ROUND AFTER ROUND", "PICK THE SAME ORDER AGAIN TO CALL IT OFF", "HE ONLY KNOWS WHAT HE SEES AND HEARS", "HE ONLY GUESSES WHERE YOU GO. TURN OFF AND HE WAITS IN THE WRONG PLACE", "HE LEARNS THE SWING YOU REPEAT", "BLADES LOCKED? PUSH, OR PULL AWAY"]),
    30: ("HE HAS A LIFE", ["HE LEARNS HOW YOU FIGHT", "LOST? HE LOOKS AT A DOOR YOU HAVE NOT OPENED, THEN AT YOU", "MAP CLEAR: HE SALUTES", "BREAK ROOM: PICK UP A PADDLE OR A POOL CUE AND HE PLAYS YOU", "HE DANCES, DRINKS AND STROKES THE PETS THERE. HIS GUNS LIE ON THE BENCH", "TELL HIM TO STAY THERE AND HE SITS THE NEXT MAP OUT"]),
    31: ("ALL BY THEMSELVES", ["SQUAD SIZE IS IN HIS MENU: 1, 2 OR 3", "ONE MOVES WHILE THE OTHERS SHOOT", "FALLING BACK: THEY RUN PAST YOU ONE BY ONE AND TURN AROUND", "EMPTY WHILE ANOTHER RELOADS: HE DRAWS HIS SIDEARM",
                               "A BOSS IS ON YOU: HE KEEPS THE SMALL ONES OFF YOU"]),
}
#      room, colour, next, half width, length, chart
ROOMS = ((24, "GREEN", "PURPLE", 256, 560), (25, "PURPLE", "BLUE", 256, 576), (26, "BLUE", "BROWN", 384, 768), (31, "BROWN", "YELLOW", 640, 1280), (27, "YELLOW", "CYAN", 384, 736), (28, "CYAN", "RED", 256, 576), (29, "RED", "WHITE", 480, 896), (30, "WHITE", "BLUE", 288, 560))
def build(g, n):
    y = g.wing(n); BUT = ("OUTFIT", "CHARACTER", "SQUAD", "LIGHTS")
    for k, col, nxt, w, l in ROOMS:
        y0 = y; tag = 100 + k
        y = g.room(k, y0, l, col, nxt, g.WALL, x0=-w, x1=w, chart=False, mid=(w, l // 2))
        yf = y0 + l - 150                                                            # what he does by himself, on the east wall
        if k == 31: g.R(w, y0 + 120, w + 2, y0 + 560, floor=30, ceil=250, light=255, wall="RQKR%02d" % k, side=g.WALL, wscale=1024 / 440.)
        else: g.R(w, yf - 116, w + 2, yf + 116, floor=36, ceil=152, light=255, wall="RQKR%02d" % k, side=g.WALL, wscale=1024 / 232.)
        ym = y0 + (l // 2 if k not in (26, 27, 29, 31) else 128 if k == 31 else 330); g.pad(0, ym, "", half=56, tag=tag); g.T(0, ym, tid=100 * k + 1)
        far = y0 + (l - 130 if k != 31 else 672); X = min(w - 110, 200)
        for i, (px, py) in enumerate(((0, far), (-X, y0 + 120), (X - 10, y0 + 190), (-X, far)) if k != 31 else ((0, far), (-200, y0 + 800), (200, y0 + 864), (0, y0 + 992))): g.T(px, py, tid=100 * k + 3 + i)
        if k == 25: g.pad(-X, y0 + 120, "", half=32, tag=tag)
        if k == 31:                                                                  # THE FLOOR IS 19 BY 15 PLATFORMS, each a sector 64 square on the map's 64 grid: room_rip.zs ArShape raises them into what a step needs
            for c in range(19):
                for r in range(15): g.R(-608 + 64 * c, y0 + 192 + 64 * r, -544 + 64 * c, y0 + 256 + 64 * r, ftex=g.neo("F"), tag=tag, wall=g.WALL, side=g.neo("K"))
            g.used.add(g.neo("Q")); g.T(0, y0 + 544, tid=100 * k + 7); g.T(-608, y0 + 192, tid=100 * k + 8)      # (the doorway of its fifth shape; the floor's south-west corner)
            for px, py in ((-400, 420), (400, 420), (-400, 900), (400, 900), (0, 660)): g.light(px, y0 + py, 150, 0xFF8020, 330)
            g.R(-w - 2, y0 + 120, -w, y0 + 560, floor=30, ceil=250, light=255, wall="RQB%02d00" % k, side=g.WALL, wscale=1024 / 440., lid=900 + k)
        if k == 29:
            for px, py in ((-230, 200), (230, 200), (130, 520), (-300, 470), (300, 470), (-340, 700), (150, 680)): g.R(px - 28, y0 + py - 28, px + 28, y0 + py + 28, floor=168, ceil=g.CEIL, ftex="RQYBLK", tag=tag, side=g.WALL, post=True)      # (none before the two boards: one stood at -150, 680, and one at 76 hid half of it from the door)
        if k == 30:
            for i, b in enumerate(BUT):
                yb = y0 + 100 + 60 * i
                g.R(-w - 2, yb - 11, -w, yb + 11, floor=34, ceil=56, light=255, wall="0WRNGA01", side=g.WALL); g.R(-w - 2, yb - 9, -w, yb + 9, floor=36, ceil=54, light=255, wall="OSWTCHB1", side=g.WALL, wscale=1.78, lid=1100 + i)
                g.hang(b, "WHITE", -w + 3, yb, 66, 8, 54, angle=0)
    g.wing_end(n, y, 0)
def dress(g, at):
    at(25, "Avatar", "RSQTR_VH_SuperShotgun", 176, 290, 110, z=150, spin=1); at(26, "Avatar", "RSQAV_HandR", 270, 420, 80, z=150, spin=1); at(26, "Avatar", "RSQAV_HandL", -270, 420, 80, z=150, spin=-1)
    at(27, "ShieldSaw", "SSQ_Disc", -270, 560, 80, z=225, spin=7); at(27, "Grenade", "RSQGN_Thrown", -90, 640, 44, z=225, spin=2); at(27, "Whip", "RSQWP_WhipHandle", 90, 640, 60, z=150, spin=1); at(27, "QuestSaber", "UBQS_WorldSaber", 270, 560, 90, z=225, spin=2, pitch=30)
    at(28, "Score", "RSQ_ScoreLifeBeam", 170, 300, 180, add=True)
    at(29, "QuestSaber", "UBQS_WorldSaber", -90, 380, 100, z=150, spin=2, pitch=30); at(29, "Avatar", "RSQTR_VH_Pistol", 90, 380, 70, z=150, spin=-1)
def facts(g, d):
    """the second boards: one picture each"""
    import os
    from PIL import Image
    for k, (name, rows) in FACTS.items():
        rgb = g.TIER[BOARD[k][1]][1]; c = ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255); im = Image.new("RGB", (1024, 512), c); im.paste((10, 10, 12), (8, 8, 1016, 504))
        def wrap(t, th):
            out, cur = [], ""
            for w in t.split(" "):
                u = (cur + " " + w).strip(); r = g.glyph_row(u)
                if cur and r.size[0] * th / r.size[1] > 900: out.append(cur); cur = w
                else: cur = u
            return out + [cur]
        for th in (36, 32, 28, 24, 20):
            if 112 + sum(len(wrap(t, th)) * (th + 6) + 14 for t in rows) <= 500: break
        def put(t, x, y, h, col):
            r = g.tinted(g.glyph_row(t), col); r = r.resize((max(1, int(r.size[0] * h / r.size[1])), h), Image.NEAREST); im.paste(r, (x if x >= 0 else (1024 - r.size[0]) // 2, y), r)
        put(name, -1, 26, 62, c); y = 112
        for t in rows:
            im.paste(c, (40, y + th // 2 - 5, 50, y + th // 2 + 5))
            for ln in wrap(t, th): put(ln, 70, y, th, (240, 240, 240)); y += th + 6
            y += 14
        im.convert("P", palette=Image.ADAPTIVE, colors=16).save(os.path.join(d, "RQKR%02d.png" % k))
