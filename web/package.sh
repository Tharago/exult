#!/bin/sh
# Package Exult's data and YOUR OWN game files for the page (Emscripten file_packager).
# No game data is part of this repository; bring your own copy of Ultima VII.
#
#   web/package.sh --bg /path/to/blackgate/STATIC [--si /path/to/serpentisle/STATIC]
#                  [--audio exult_audio.zip] [--mod-bg Keyring.zip] [--mod-si Sifixes.zip]
#
# --bg/--si:    the game's STATIC folder (Black Gate with Forge of Virtue, Serpent Isle with Silver Seed)
# --audio:      Exult's optional audio pack (digital SFX and music), from the Exult download page
# --mod-*:      optional Exult mods as zip (unpacked to <game>/mods)
# Output: web/out/*.data and *.js, web/out/packages.js (list for the page), web/out/exult.html
set -e
[ -n "$EMSDK" ] || { echo "activate emsdk first (source emsdk_env.sh)" >&2; exit 1; }
FP="python3 $EMSDK/upstream/emscripten/tools/file_packager.py"
OUT=web/out; ST=web/stage
rm -rf $ST; mkdir -p $OUT $ST
PKGS=""
add() { PKGS="$PKGS '$1',"; }
pack() {    # name, source dir, target path
	$FP "$OUT/$1.data" --preload "$2@$3" --js-output="$OUT/$1.js" --no-node > /dev/null
	add "$1"
}
mkdir -p $ST/data
for f in exult.flx exult_bg.flx exult_si.flx fonts_original.vga fonts_serif.vga shortcutbar.vga midisfx.flx; do
	cp "data/$f" $ST/data/
done
pack exult-data $ST/data /exult/data
while [ $# -gt 0 ]; do
	case "$1" in
	--bg) mkdir -p $ST/bg; cp -r "$2" $ST/bg/static; pack bg $ST/bg /u7/blackgate ;;
	--si) mkdir -p $ST/si; cp -r "$2" $ST/si/static; pack si $ST/si /u7/serpentisle ;;
	--audio)
		mkdir -p $ST/audio; (cd $ST/audio && unzip -q "$(cd "$OLDPWD" && realpath "$2")")
		for g in bg si; do
			mkdir -p $ST/sfx_$g; cp $ST/audio/sqsfx$g.flx $ST/sfx_$g/
			$FP "$OUT/sfx-$g.data" --preload "$ST/sfx_$g/sqsfx$g.flx@/exult/data/sqsfx$g.flx" --js-output="$OUT/sfx-$g.js" --no-node > /dev/null
			add "sfx-$g"
		done
		pack music $ST/audio/music /exult/data/music ;;
	--mod-bg) mkdir -p $ST/mod_bg; (cd $ST/mod_bg && unzip -q "$(cd "$OLDPWD" && realpath "$2")"); pack mod-bg $ST/mod_bg /u7/blackgate/mods ;;
	--mod-si) mkdir -p $ST/mod_si; (cd $ST/mod_si && unzip -q "$(cd "$OLDPWD" && realpath "$2")"); pack mod-si $ST/mod_si /u7/serpentisle/mods ;;
	*) echo "unknown option $1" >&2; exit 1 ;;
	esac
	shift 2
done
echo "window.EXULT_PACKAGES = [$PKGS];" > $OUT/packages.js
cp web/exult.html $OUT/
rm -rf $ST
ls -la $OUT
