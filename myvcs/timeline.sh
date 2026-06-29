#!/bin/sh
# timeline.sh --- simple commit log with merge info

usage ()
{
    echo "Usage: myvcs timeline   "
    echo "       myvcs timeline -h"
    echo "                        "
    echo "-h stands for \"help\"  "
} >&2



SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/object.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1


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

repo_root="$(get_repo_root)" || exit 1
DEBUG _ "repo_root is $repo_root"
cd "$repo_root" || exit 1

curr_commit="$(cat "$COREDIR/$CURCOMMIT_TRACKER_FILENAME")"
if test -z "$curr_commit"; then
    exit 0
fi

commit="$curr_commit"
count=1

while test -n "$commit" && test "$commit" != "-"
do 
    message="$("$SCRIPT_DIR/print-object.sh" "$commit" | "$SCRIPT_DIR/process-commit-obj.awk" -v f=message)"
    author="$("$SCRIPT_DIR/print-object.sh" "$commit" | "$SCRIPT_DIR/process-commit-obj.awk" -v f=author)"
    date="$("$SCRIPT_DIR/print-object.sh" "$commit" | "$SCRIPT_DIR/process-commit-obj.awk" -v f=date)"
    email="$("$SCRIPT_DIR/print-object.sh" "$commit" | "$SCRIPT_DIR/process-commit-obj.awk" -v f=email)"
    
    # Получаем всех родителей
    parents="$("$SCRIPT_DIR/print-object.sh" "$commit" | sed -n '/^parent:/p' | awk '{ print $2 }')"
    
    echo "commit $commit"
    printf "%-8s %s <%s>\n" "Author:" "$author" "$email"
    printf "%-8s %s\n" "Date:" "$date"
    
    # Показываем, что это merge-коммит (если более одного родителя)
    parent_count=$(echo "$parents" | wc -l)
    if test "$parent_count" -gt 1; then
        echo "Merge: $(echo "$parents" | tr '\n' ' ')"
    fi
    
    echo ""
    printf "\t%s\n" "$message"
    DEBUG _ "Parents: $parents"

    # Берём первого родителя для продолжения обхода
    first_parent=$(echo "$parents" | head -1)
    if test -z "$first_parent" || test "$first_parent" = "-"; then
        DEBUG _ "No parent found, breaking"
        break
    else
        echo ""
    fi
    
    commit="$first_parent"
    count=$((count + 1))
done

exit 0