#!/bin/sh
# add.sh --- add file(s) to index

usage ()
{
    echo "Usage: myvcs add <file> [file...]"
	echo "       myvcs add -h              "
	echo "                                 "
    echo "-h stands for \"help\"           "
} >&2


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/index.sh" || exit 1

check_prereqs

# FIX: Replace 1000 with something better (second arg must mean "unlimited")
if ! num_in_range 1 1000 $#; then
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

for f
do
    DEBUG _ adding \'$f\' to index
    if test -d "$f" && dir_empty "$f"; then
        DEBUG _ \'$f\' is an empty directory. Skip.
        continue
    fi
    index_add_file "$f"
done

exit 0