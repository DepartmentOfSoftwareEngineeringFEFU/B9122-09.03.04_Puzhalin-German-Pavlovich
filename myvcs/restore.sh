#!/bin/sh
# restore.sh --- restore file(s) from index

usage ()
{
    echo "Usage: myvcs restore <file> [file...]"
    echo "       myvcs restore -h              "
    echo "                                     "
    echo "-h stands for \"help\"               "
} >&2


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/index.sh" || exit 1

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

check_prereqs

for f; do
    index_delete_file "$f"
done

exit 0