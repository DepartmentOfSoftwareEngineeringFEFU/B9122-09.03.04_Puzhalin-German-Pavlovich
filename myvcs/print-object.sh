#!/bin/sh
# print-object.sh --- decompress an object and print it to stdout

usage ()
{
	echo "Usage: print-object.sh <object checksum>"
	echo "       print-object.sh -h               "
	echo "       print-object.sh                  "
	echo "                                        "
	echo "-h stands for 'help'                    "
} >&2


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/object.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1


check_prereqs

if ! num_in_range 1 1 $#; then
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

chksum_prefix="$1"

chksum="`get_chksum_from_its_prefix "$chksum_prefix"`"
objdir="`objdirname "$chksum"`"
objfile="`objfilename "$chksum"`"

DEBUG _ chksum_prefix = $chksum_prefix
DEBUG _ chksum = $chksum
DEBUG _ objdir = $objdir
DEBUG _ objfile = $objfile
DEBUG _ object type is \'`objtype "$chksum"`\'

cd "$COREDIR/$OBJS_DIR/$objdir"

mv "$objfile" "$objfile.gz"
tail -n +2 "$objfile.gz" | gunzip -c  # use COMPRESS_CMD instead
mv "$objfile.gz" "$objfile"

exit 0
