# How Rip is packed, checked and tested on this PC

What is played and what counts as a pass: `notes/TEST_PLAN.md`. Nothing here starts a game without `--go`, and that only on the owner's word.

| File | What it does |
|---|---|
| `pack.py` | Makes Rip, his Hideous Destructor guns and the test packs in `D:/DOOMWORK/lanes/companion_check/guns3` |
| `check.py <name> <packs>` | Compiles the scripts and quits, no game. `ENG=next` the new RS Engine, `ENG=q173` QuestZDoom 17.3 (that one writes no log: PASS or FAIL is all it says) |
| `check_hd.sh`, `check_tests_hd.sh` | The same with Hideous Destructor as the owner plays it, and with the test pack |
| `stage1.py hall --go`, `stage1.py more --go` | The two halves of stage 1. `one=7` plays one scene |

The engine copies are `companion_check/next` and `companion_check/q173`. The hidden desktop is `D:/DOOMWORK/RS_Engine_build/hid.py`.
