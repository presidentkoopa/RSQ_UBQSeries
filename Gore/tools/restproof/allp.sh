#!/bin/bash
# all.sh <tag> [extra files]: every game, one map each
tag=$1; shift
X=("$@")
P=${P:-./play.sh}
IWAD=$PWD/games/cv.ipk3 $P $tag.cv MAP01 "${X[@]}"
$P $tag.vent MAP23 games/vent.pk3 "${X[@]}"
$P $tag.ward MAP15 games/ward.pk3 "${X[@]}"
$P $tag.gs1 MAP15 games/gs1.pk3 "${X[@]}"
$P $tag.gs2 MAP17 games/gs2.pk3 "${X[@]}"
$P $tag.ae MAP01 games/ae.pk3 games/aemap.wad games/aevr.pk3 games/ae2014.pk3 "${X[@]}"
$P $tag.ash1 MAP51 games/ash1.pk3 games/ash1fd.pk3 games/ashlight.pk3 "${X[@]}"
$P $tag.ash2 MAP25 games/ash2.pk3 games/ashlight.pk3 "${X[@]}"
$P $tag.ash3 MAP08 games/ash3.pk3 games/ashlight.pk3 "${X[@]}"
$P $tag.ld MAP15 games/ld.pk3 "${X[@]}"
