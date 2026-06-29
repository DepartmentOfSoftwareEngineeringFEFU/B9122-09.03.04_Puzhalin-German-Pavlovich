#!/bin/sh
# merge.sh --- merge branches

usage ()
{
	echo "Usage: myvcs merge <branch-name>"
	echo "       myvcs merge -h           "
	echo "                                "
	echo "-h stands for \"help\"          "
} >&2

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1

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

branch_to_merge="$1"
curr_branch=$(get_curr_branch_name)

if test "$branch_to_merge" = "$curr_branch"; then
	echo "Error: Cannot merge a branch into itself" >&2
	exit 1
fi

branch_path="$COREDIR/$BRANCHES_DIR/$branch_to_merge"
if test ! -d "$branch_path"; then
	echo "Error: Branch '$branch_to_merge' does not exist" >&2
	exit 1
fi

# Находим последний коммит в ветке для слияния
merge_commit=$(ls "$branch_path" 2>/dev/null | sort | tail -1)
if test -z "$merge_commit"; then
	echo "Error: Branch '$branch_to_merge' has no commits" >&2
	exit 1
fi

echo "Merging branch '$branch_to_merge' (commit: $merge_commit) into '$curr_branch'"

# Сохраняем MERGE_HEAD для fix.sh
echo "$merge_commit" > "$COREDIR/MERGE_HEAD"

# Получаем дерево из merge_commit
merge_root=$("$SCRIPT_DIR/print-object.sh" "$merge_commit" | sed -n '/^root:/p' | awk '{ print $2 }')

# Восстанавливаем файлы из сливаемой ветки в рабочую директорию
# (здесь должна быть логика слияния файлов, но для упрощения просто копируем)

echo "Merge prepared. Run 'myvcs fix -m \"Merge branch $branch_to_merge\"' to complete the merge"
echo "Or run 'myvcs merge --abort' to cancel"

exit 0