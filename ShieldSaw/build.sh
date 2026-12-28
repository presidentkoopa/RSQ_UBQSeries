#!/bin/sh
# repack the pk3 (the loose folder is not what a launcher loads). README.md ships: it carries the credits.
rm -f ../pk3/RS_ENGINESAW.pk3 && zip -q -r ../pk3/RS_ENGINESAW.pk3 . -x '.git/*' 'docs/*' 'tools/*' '*.sh' '.gitignore' 'HANDOFF.md'
