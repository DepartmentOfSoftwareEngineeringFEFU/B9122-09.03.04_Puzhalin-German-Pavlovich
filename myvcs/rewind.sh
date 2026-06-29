#!/bin/sh
# rewind.sh -- rewind time back to the past and back.

usage ()
{
        echo "Usage: myvcs rewind <commit checksum>"
        echo "       myvcs rewind -h               "
        echo "       myvcs rewind                  "
        echo "                                     "
        echo "-h stands for \"help\"               "
}

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/object.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/index.sh" || exit 1

check_prereqs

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

if test $# -ne 1; then
        usage
        exit 0
fi

chksum_prefix="$1"
DEBUG _ "chksum_prefix = $chksum_prefix"

chksum="$(get_chksum_from_its_prefix "$chksum_prefix")" || exit $?
DEBUG _ "chksum = $chksum"

objtype="$(objtype "$chksum")"
DEBUG _ "object type is '$objtype'"

if test "$objtype" != "commit"; then
        perror_then_exit $ERR_CHKSUM_OBJ_TYPE_EXPECTATION "$objtype" "commit"
fi

DEBUG _ "The provided hash IS the commit hash."

newroot="$(
        unset DEBUG
        "$SCRIPT_DIR/print-object.sh" "$chksum" | sed -n '/^root:/p' | awk '{ print $2 }'
)"

DEBUG _ "Working directory will be updated according to tree: $newroot"

repo_root="$(get_repo_root)"
cd "$repo_root" || exit 1

DEBUG _ "repo_root = '$repo_root'"

tree_list="/tmp/tree_list_$$"
(
        unset DEBUG
        "$SCRIPT_DIR/traverse-tree.sh" "$newroot"
) > "$tree_list" 2>/dev/null

if test $? -ne 0; then
        rm -f "$tree_list"
        perror_then_exit $ERR_EXTRN_SCRIPT_FAILED "$SCRIPT_DIR/traverse-tree.sh"
fi

DEBUG _ "New tree content (START)"
if ! var_is_unset DEBUG; then
        cat "$tree_list" >&2
fi
DEBUG _ "New tree content (END)"

DEBUG _ "Cleaning working directory (preserving .myvcs)"
find . -maxdepth 1 -not -name ".myvcs" -not -name "." -not -name ".." -exec rm -rf {} + 2>/dev/null

DEBUG _ "Restoring files from commit"

while read -r chksum_file relatpath; do
        if test -z "$relatpath"; then
                continue
        fi

        dirpath="$(dirname "$relatpath")"
        if test -n "$dirpath" && test "$dirpath" != "."; then
                mkdir -p "$dirpath" || perror_then_exit $ERR_MKDIR_FAILED "$dirpath"
        fi

        DEBUG _ "Restoring '$relatpath' from object $chksum_file"
        (
                unset DEBUG
                "$SCRIPT_DIR/print-object.sh" "$chksum_file" > "$relatpath"
        )
        if test $? -ne 0; then
                rm -f "$tree_list"
                perror_then_exit $ERR_EXTRN_SCRIPT_FAILED "$SCRIPT_DIR/print-object.sh"
        fi

done < "$tree_list"


DEBUG _ "Syncing index with commit $chksum"
index_sync_with_commit "$chksum"

rm -f "$tree_list"


echo "$chksum" > "$repo_root/$COREDIR/$CURCOMMIT_TRACKER_FILENAME" 2>/dev/null
update_branch_leaf "$chksum"

DEBUG _ "Successfully rewound to commit $chksum"

exit 0