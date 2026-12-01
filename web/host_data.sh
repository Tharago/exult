#!/bin/sh
# Build Exult's own data files (data/*.flx, *.vga and their headers) with a native expack.
# Needs a native C++17 compiler (HOST_CXX, default c++). Run from the top of the source tree.
set -e
HOST_CXX=${HOST_CXX:-c++}
OUT=web/host
mkdir -p $OUT
VERSION=$(sed -n 's/^VERSION:=//p' Makefile.common)
INC="-I. -Iheaders -Ifiles -Ifiles/zip -Iconf -Idata -Itools"
SRCS="tools/expack.cc files/crc.cc files/Flat.cc files/Flex.cc files/IFF.cc files/listfiles.cc files/msgfile.cc
files/Table.cc files/U7file.cc files/U7fileman.cc files/U7obj.cc files/utils.cc files/sha1/sha1.cpp"
OBJS=""
for s in $SRCS; do
	o=$OUT/$(echo "$s" | tr / _ | sed 's/\.cc$/.o/; s/\.cpp$/.o/')
	$HOST_CXX -std=c++17 -O1 $INC -DHAVE_SYS_TYPES_H=1 -DHAVE_SYS_TIME_H=1 -DHAVE_SNPRINTF \
		-DVERSION="\"$VERSION\"" -DEXULT_DATADIR="\"data\"" -c "$s" -o "$o"
	OBJS="$OBJS $o"
done
$HOST_CXX -o $OUT/expack $OBJS
for i in data/fonts/original.in data/fonts/serif.in data/shortcutbar.in data/flx.in \
         data/bg/introsfx_mt.in data/bg/introsfx_sb.in data/bg/bg_paperdol.in data/bg/bg_mr_faces.in \
         data/bg/flx.in data/si/flx.in; do
	$OUT/expack -i "$i"
done
echo "data files built"
