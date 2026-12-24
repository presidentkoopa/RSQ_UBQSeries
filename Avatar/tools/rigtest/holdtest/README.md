# holdtest: a TEST-ONLY pack for the hand-hold service (RSQAV_RSQ_HandHold). It never ships.
Load it after a pack with the avatar. At tic ht_from it puts a marker where the asked hand's controller is, ht_dist (6) units further on the way he faces, turned as the controller is, and asks
"hold" for it every tic until ht_to; then it stops asking. Every 10 tics it prints a line `HT ...`: what the service answered, where the marker,
the controller and the body's hand piece are.
    ht_role 0 the gun hand, 1 the other     ht_pose a pose name     ht_mark 1 a marker, 0 only the pose     ht_far 1: the marker 200 units off     ht_dist units
Pack it: `cd Avatar/tools/rigtest/holdtest && zip -r /tmp/holdtest.pk3 zscript.txt CVARINFO.txt zscript`
