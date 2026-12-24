#!/usr/bin/env python3
"""THE SKINS, IN A FILE OF THEIR OWN: python3 tools/fits_pack.py <out.pk3>. The outfits' pictures (tools/fits.py) and their names (looks.py: TEXTURES and GLDEFS .rsqavfit). One file for every pack
with the avatar in it, so no weapon is packed again for a skin. Without it the six living outfits still work, and a painted one is his own colours (handler.zs asks)."""
import os, sys, zipfile
AV = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); F = 'models/rsqav/fit'
with zipfile.ZipFile(sys.argv[1], 'w', zipfile.ZIP_DEFLATED) as o:
    for n in ['TEXTURES.rsqavfit', 'GLDEFS.rsqavfit'] + [F + '/' + f for f in sorted(os.listdir(os.path.join(AV, F)))]: o.write(os.path.join(AV, n), n, zipfile.ZIP_STORED if n.endswith('.jpg') else zipfile.ZIP_DEFLATED)
    print(sys.argv[1], len(o.namelist()), 'files')
