#!/bin/sh
# traverse-tree.sh -- traverse the tree and print its content.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/object.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1

check_prereqs

chksum_prefix="${1:?}"
chksum="$(get_chksum_from_its_prefix "$chksum_prefix")"

objtype="$(objtype "$chksum")"
if test "$objtype" != "tree"; then
    perror_then_exit $ERR_CHKSUM_OBJ_TYPE_EXPECTATION "$objtype" tree
fi

traverse_tree() {
    local tree_hash="$1"
    local current_prefix="$2"
    
    "$SCRIPT_DIR/print-object.sh" "$tree_hash" | while read type obj_hash name; do
        if test "$type" = "blob"; then
            echo "$obj_hash" "${current_prefix:+$current_prefix/}$name"
        elif test "$type" = "tree"; then
            traverse_tree "$obj_hash" "${current_prefix:+$current_prefix/}$name"
        fi
    done
}

traverse_tree "$chksum" ""

exit 0