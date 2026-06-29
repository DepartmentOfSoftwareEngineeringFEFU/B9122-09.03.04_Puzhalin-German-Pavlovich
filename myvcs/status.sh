#!/bin/sh
# status.sh --- show working directory status

usage ()
{
    echo "Usage: myvcs status   "
    echo "       myvcs status -h"
    echo "                      "
    echo "-h stands for \"help\""
} >&2


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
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

curr_branch="$(get_curr_branch_name)"
echo "On branch $curr_branch"

curr_commit=$(cat "$COREDIR/$CURCOMMIT_TRACKER_FILENAME" 2>/dev/null)
if test -z "$curr_commit"; then
	echo "No commits yet"
else
	echo "On commit $curr_commit"
fi

echo ""


# STATUS ANALYSIS

worktree_files=""
find_worktree_files ()
{
	find . -type f -not -path "./$COREDIR/*" -not -path "./$COREDIR" | sed 's|^\./||' | sort
}

index_files=$(index_get_files)

changed_files="/tmp/status_changed_$$"
untracked_files="/tmp/status_untracked_$$"
missing_files="/tmp/status_missing_$$"
indexed_files="/tmp/status_indexed_$$"

: >"$changed_files"
: >"$untracked_files"
: >"$missing_files"
: >"$indexed_files"

for file in $(find_worktree_files); do
	if index_file_is_tracked "$file"; then
		index_checksum=$(index_get_checksum "$file")
		work_checksum=$(index_calc_checksum "$file")
		
		if test -n "$index_checksum" && test "$index_checksum" != "$work_checksum"; then
			echo "$file" >> "$changed_files"
		fi
	else
		echo "$file" >> "$untracked_files"
	fi
done

for file in $index_files; do
	if test -f "$file"; then
		index_checksum=$(index_get_checksum "$file")
		work_checksum=$(index_calc_checksum "$file")
		
		if test -n "$index_checksum" && test "$index_checksum" != "$work_checksum"; then
			continue
		else
			echo "$file" >> "$indexed_files"
		fi
	else
		echo "$file" >> "$missing_files"
	fi
done

# STATUS ANALYSIS ENDS HERE



# CONCLUSION

if test -s "$changed_files"; then
	echo "Changes to be committed:"
	echo "  (use \"myvcs add <file>...\" to update what will be committed)"
	while read -r file; do
		echo "	modified:   $file"
	done < "$changed_files"
	echo ""
fi

if test -s "$missing_files"; then
	echo "Changes not staged for commit:"
	echo "  (use \"myvcs restore <file>...\" to remove from index)"
	while read -r file; do
		echo "	deleted:    $file"
	done < "$missing_files"
	echo ""
fi

if test -s "$indexed_files"; then
	echo "Tracked files (unchanged):"
	while read -r file; do
		echo "	$file"
	done < "$indexed_files"
	echo ""
fi

if test -s "$untracked_files"; then
	echo "Untracked files:"
	echo "  (use \"myvcs add <file>...\" to include in what will be committed)"
	while read -r file; do
		echo "	$file"
	done < "$untracked_files"
	echo ""
fi

if test ! -s "$changed_files" &&
		test ! -s "$untracked_files" &&
		test ! -s "$missing_files"
then
	echo "nothing to commit, working tree clean"
fi

# CONCLUSION ENDS HERE


rm -f "$changed_files" "$untracked_files" "$missing_files" "$indexed_files"

exit 0