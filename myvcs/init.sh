#!/bin/sh
# init.sh --- initialize an empty repository

usage ()
{
	echo "Usage: myvcs init     "
	echo "       myvcs init -h  "
	echo "                      "
	echo "-h stands for \"help\""
} >&2


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1


if ! num_in_range 0 1 $#; then
	usage
	exit $ERR_CMDLINE_NARGS
fi

while getopts h opt
do
	case $opt in
	h)
		usage
		exit 0
		;;
	\?)
		echo ""
		echo ""
		usage
		exit $ERR_CMDLINE_OPT_UNKNOWN
		;;
	esac	
done



if test ! -w "."; then
	perror_then_exit $ERR_DIR_HAS_NO_WRITE_PERMS "."
fi
	
if mkdir "$COREDIR" 2>/dev/null; then
	echo "Repository has been created."
elif test -d "$COREDIR"; then
	perror_then_exit $ERR_DIR_EXIST "$COREDIR"
else
	perror_then_exit $ERR_MKDIR_FAILED 
fi

curdir="`pwd`"
cd "$COREDIR" && {
	mkdir "$OBJS_DIR"
	mkdir -p "$BRANCHES_DIR/$MAIN_BRANCH_NAME"
	touch "$INDEX_FILENAME"
	touch "$CURCOMMIT_TRACKER_FILENAME"
	touch "$CURTREE_ROOT_FILENAME"
	touch "$CURBRANCH_TRACKER_FILENAME"
	touch "$SETTINGS_FILENAME"
}
cd "$curdir"

echo "$MAIN_BRANCH_NAME" > "$COREDIR/$CURBRANCH_TRACKER_FILENAME"

cat - >"$COREDIR/$SETTINGS_FILENAME" <<EOF
[global]
editor=
email=
fullname=

[local]
editor=
email=
fullname=
EOF

exit 0
