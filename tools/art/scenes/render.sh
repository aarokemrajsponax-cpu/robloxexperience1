#!/usr/bin/env bash
# Draws the game's icon or one of its thumbnails again, from the game's own models (Blender, no Studio needed).
#
#   bash tools/art/scenes/render.sh icon|getaway|bonk|split|boss|stampede|badges [quick]
#
# getaway   the raccoon off with a cocoon, everybody after him      bonk   a frying pan, a face
# split     level 1, level 100                                      boss   one small person and Vespera
# stampede  pets, all coming this way
# badges  the eleven badges, one after another (or only the ones named after `quick` or "")
# hero|chase|reach|hatch: the first four thumbnails, no longer used
# quick  small and rough, to try something out
#
# Needs lune, node with playwright, and a Python 3.11 with bpy (Blender 4.5), numpy, scipy and pillow:
#   PY=/path/to/python LUNE=/path/to/lune bash tools/art/scenes/render.sh hero
# What it makes is in tools/art/out (not kept in git); the finished ones are in tools/art/publish.
set -euo pipefail
what=${1:?icon, getaway, bonk, split, boss, stampede or badges}; quick=${2:-}
cd "$(dirname "$0")"
root=$(cd ../../.. && pwd); PY=${PY:-python3}; LUNE=${LUNE:-lune}
mkdir -p ../out ../json ../faces
if [ ! -f ../json/kit.txt ]; then
	(cd "$root" && "$LUNE" run tests/look.luau kit tools/art/json/kit.json 2> tools/art/json/kit.txt)
	(cd "$root" && "$LUNE" run tests/look.luau arena tools/art/json/arena.json && "$LUNE" run tests/look.luau observatory tools/art/json/observatory.json)
fi
[ ../faces/sheet.png -nt faces.js ] || node faces.js ../faces
n=new
if [ "$what" = icon ]; then
	if [ -n "$quick" ]; then "$PY" icon.py $n 512 512 8; else "$PY" icon.py $n 1024 1024 96; fi
	"$PY" puticon.py icon_$n.exr icon.png 512
	echo "tools/art/out/icon.png"; exit
fi
if [ "$what" = badges ]; then
	(cd "$root" && "$LUNE" run tests/look.luau queen tools/art/json/queen.json)
	for b in ${3:-welcome pet arena vespera buzzer shiny pets star secret justice fire}; do
		if [ -n "$quick" ]; then "$PY" badge.py $b 512 8; else "$PY" badge.py $b 1024 64; fi
		"$PY" putbadge.py $b 512; echo "tools/art/out/badge_$b.png"
	done
	exit
fi
case $what in getaway|bonk|split|boss|stampede)
	if [ ! -f ../json/thumbs.txt ]; then
		(cd "$root" && "$LUNE" run tests/look.luau thumbs tools/art/json/thumbs.json 2> tools/art/json/thumbs.txt)
		for a in oasis queen; do (cd "$root" && "$LUNE" run tests/look.luau $a tools/art/json/$a.json); done
	fi
	if [ -n "$quick" ]; then big="960 540 6"; else big="2560 1440 48"; fi
	if [ "$what" = split ]; then SIDE=left "$PY" split.py $n $big; SIDE=right "$PY" split.py $n $big; fi
	"$PY" "$what.py" $n $big
	# (Drawn bigger than it's wanted, for clean edges.)
	"$PY" -c "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').resize((1920, 1080), Image.LANCZOS).save(sys.argv[2])" ../out/${what}_$n.png ../out/$what.png
	echo "tools/art/out/$what.png"; exit ;;
esac
if [ -n "$quick" ]; then big="960 540 6"; back="640 360 6"; put="960 540"; else big="2560 1440 64"; back="1920 1080 40"; put="1920 1080"; fi
"$PY" "$what.py" $n $big
case $what in
	hero) "$PY" front.py $n $put '[[0.97,0.10,2.4,0.26],[0.93,0.95,2.8,0.24],[0.012,0.33,3.2,0.24],[0.30,0.985,3.0,0.2]]'
		"$PY" scape.py $n $back; "$PY" put.py hero_$n.exr scape_$n.exr hero.png $put hero front_$n.exr ;;
	chase) "$PY" night.py $n $back; "$PY" put.py chase_$n.exr scape_$n.exr chase.png $put chase ;;
	reach) "$PY" above.py $n $back; "$PY" put.py reach_$n.exr scape_$n.exr reach.png $put reach ;;
	hatch) "$PY" scape.py $n $back; "$PY" put.py hatch_$n.exr scape_$n.exr hatch.png $put hatch ;;
esac
echo "tools/art/out/$what.png"
