#!/bin/sh
# collect-checksums.sh -- print all object checksums to stdout.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1

check_prereqs

: ${COREDIR:?} ${OBJS_DIR:?}

curdir=`pwd`
chksumsfilenam="$curdir/chks$$"

cd "$COREDIR/$OBJS_DIR" || exit 1
for dir in * ; do
	for filein_dir in "$dir"/* ; do
		echo "$filein_dir" | tr -d /
	done
done > "$chksumsfilenam" || exit 1

echo "$chksumsfilenam" || exit 1
cd "$curdir" || exit 1

exit 0
