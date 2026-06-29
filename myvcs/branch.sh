#!/bin/sh
# branch.sh --- manipulate branches


usage ()
{
	echo "Usage: myvcs branch                 "
	echo "       myvcs branch -h              "
	echo "       myvcs branch -c <branch-name>"
	echo "       myvcs branch -d <branch-name>"
	echo "       myvcs branch -s <branch-name>"
	echo "       myvcs branch -l              "
	echo "                                    "
	echo "-h stands for \"help\"              "
	echo "-c stands for \"create\"            "
	echo "-d stands for \"delete\"            "
	echo "-s stands for \"switch\"            "
	echo "-l stands for \"list\"              "
} >&2






SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1

check_prereqs



list_branches ()
{
	DEBUG _ "current directory is `pwd`"

	where_are_branches="$COREDIR/$BRANCHES_DIR"

	cur_branch="$(cat "$COREDIR/$CURBRANCH_TRACKER_FILENAME")"
	DEBUG _ "cur_branch = $cur_branch"

	ls -1A "$where_are_branches" >"$where_are_branches/branches_list"

	while read b; do
		if test "$b" = "branches_list"; then
			continue
		fi

		if test "$b" = "$cur_branch"; then
			echo "$b *"
		else
			echo "$b"
		fi
	done <"$where_are_branches/branches_list"
}

create_branch ()
{
	branch_name="${1:?}"

	path_to_branch="$COREDIR/$BRANCHES_DIR/$branch_name"
	
	if test -d "$path_to_branch"; then
		echo "Error: Branch '$branch_name' already exists" >&2
		return 1
	fi
	
	mkdir "$path_to_branch"

	branch_commit=`cat "$COREDIR/$CURCOMMIT_TRACKER_FILENAME" 2>/dev/null`
	if test -n "$branch_commit" && test "$branch_commit" != "-"; then
		touch "$path_to_branch/$branch_commit"
	fi
	
	echo "Branch '$branch_name' created"
	return 0
}

delete_branch ()
{
	branch_name="${1:?}"

	path_to_branch="$COREDIR/$BRANCHES_DIR/$branch_name"
	
	if test ! -d "$path_to_branch"; then
		echo "Error: Branch '$branch_name' does not exist" >&2
		return 1
	fi
	
	cur_branch="$(cat "$COREDIR/$CURBRANCH_TRACKER_FILENAME")"
	if test "$branch_name" = "$cur_branch"; then
		echo "Error: Cannot delete current branch '$branch_name'" >&2
		return 1
	fi
	
	rm -rf "$path_to_branch"
	echo "Branch '$branch_name' deleted"
	return 0
}

switch_to_branch ()
{
    branch_name="${1:?}"

    path_to_branch="$COREDIR/$BRANCHES_DIR/$branch_name"
    
    if test ! -d "$path_to_branch"; then
        echo "Error: Branch '$branch_name' does not exist" >&2
        return 1
    fi
    
    # Получаем последний коммит ветки
    branch_leaf=$(ls "$path_to_branch" 2>/dev/null | sort | tail -1)
    
    if test -z "$branch_leaf"; then
        echo "Error: Branch '$branch_name' has no commits" >&2
        return 1
    fi
    
    echo "Switching to branch '$branch_name' at commit $branch_leaf"
    
    # Обновляем текущую ветку ДО ревинда
    echo "$branch_name" > "$COREDIR/$CURBRANCH_TRACKER_FILENAME"
    
    # Переключаемся на коммит (rewind обновит лист ветки)
    if ! "$SCRIPT_DIR/rewind.sh" "$branch_leaf"; then
        echo "Error: Failed to rewind to commit $branch_leaf" >&2
        return 1
    fi
    
    echo "Successfully switched to branch '$branch_name'"
    return 0
}


if ! num_in_range 1 2 $#; then
	usage
	exit $ERR_CMDLINE_NARGS
fi

while getopts hlc:d:s: opt
do
	case $opt in
	h)
		usage
		;;
	l)
		list_branches
		;;
	c)
		branch_name=$OPTARG
		create_branch "$branch_name"
		;;
	d)
		branch_name=$OPTARG
		delete_branch "$branch_name"
		;;
	s)
		branch_name=$OPTARG
		switch_to_branch "$branch_name"
		;;
	\?)
		echo ""
		echo ""
		usage
		exit $ERR_CMDLINE_OPT_UNKNOWN
		;;
	esac
done

exit 0