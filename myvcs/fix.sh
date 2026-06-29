#!/bin/sh
# fix.sh --- save the changes to the working directory
#+in the objects database

usage ()
{
	echo "Usage: myvcs fix -h          "
	echo "       myvcs fix             "
	echo "       myvcs fix -m <message>"
	echo "                             "
	echo "-h stands for \"help\"       "
	echo "-m stands for \"message\"    "
} >&2



SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/index.sh" || exit 1

check_prereqs

if ! num_in_range 0 2 $#; then
	usage
	exit $ERR_CMDLINE_NARGS
fi

while getopts m:h opt
do
	case $opt in
	m)
		msgarg=$OPTARG
		;;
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

check_prereqs_for_fix ()
{
	fullname="`get_local_user_fullname`"
	DEBUG _ "fullname = '$fullname'"

	email="`get_local_user_email`"
	DEBUG _ "email = '$email'"

	if test -z "$fullname" -o -z "$email"; then
		perror_then_exit $ERR_USER_METADATA_EMPTY
	fi

	true
}
check_prereqs_for_fix



editmsgfile="$COREDIR/$COMMIT_EDITMSG_FILENAME"

touch "$editmsgfile"

echo_with_prefix ()
{
	prefix="    "  # 4 spaces.
	for arg; do
		echo "$prefix$arg"
	done
}

if var_is_unset msgarg
then
	files_to_commit=`grep '^name=' "$COREDIR/$INDEX_FILENAME" | sed 's/^name=//'`
	{
		echo ''
		echo Changes to be commited:
		echo_with_prefix $files_to_commit
	} > "$editmsgfile" || exit 1

	nvi "$editmsgfile"
fi

(unset DEBUG; "$SCRIPT_DIR/build-tree.sh")
commitfile="$COREDIR/commit$$"

touch "$commitfile" || exit 1

# Проверяем, есть ли файл MERGE_HEAD (признак merge-коммита)
merge_head_file="$COREDIR/MERGE_HEAD"
has_merge_parent=false

if test -f "$merge_head_file" && test -s "$merge_head_file"; then
    has_merge_parent=true
    merge_parent=$(cat "$merge_head_file" 2>/dev/null | head -1)
fi

DEBUG _ creating a commit file
{
    if var_is_unset msgarg; then
		msg="`head -n1 "$editmsgfile"`"
    else
		msg="`echo "$msgarg"`"
    fi
	printf "%-10s %s\n" "message:" "$msg"

	root="`cat "$COREDIR/$CURTREE_ROOT_FILENAME"`"
	printf "%-10s %s\n" "root:" "$root"

    # Записываем родителей
    # Сначала текущий HEAD (если есть)
    if test -s "$COREDIR/$CURCOMMIT_TRACKER_FILENAME"; then
        current_head=`head -n1 "$COREDIR/$CURCOMMIT_TRACKER_FILENAME"`
        if test -n "$current_head" && test "$current_head" != "-"; then
            printf "%-10s %s\n" "parent:" "$current_head"
        fi
    fi
    
    # Если есть MERGE_HEAD, добавляем второго родителя
    if test "$has_merge_parent" = true && test -n "$merge_parent"; then
        printf "%-10s %s\n" "parent:" "$merge_parent"
        # Удаляем MERGE_HEAD после создания merge-коммита
        rm -f "$merge_head_file"
    fi

	author="`get_local_user_fullname`"
	printf "%-10s %s\n" "author:" "$author"

	email="`get_local_user_email`"
	printf "%-10s %s\n" "email:" "$email"

	date="`date -R`"
	printf "%-10s %s\n" "date:" "$date"
} > "$commitfile"

rm "$editmsgfile" || exit 1

chksum=`sha1sum "$commitfile" | awk '{ print $1 }'`
objdir=`echo $chksum | cut -b1,2`
objfile=`echo $chksum | cut -b3-`

mkdir "$COREDIR/$OBJS_DIR/$objdir"

{
	echo commit
	$COMPRESS_CMD "$commitfile"
} > "$COREDIR/$OBJS_DIR/$objdir/$objfile" || exit 1

rm "$commitfile" || exit 1

echo "$objdir$objfile" > "$COREDIR/$CURCOMMIT_TRACKER_FILENAME"

update_branch_leaf "$objdir$objfile"

index_sync_with_commit "$objdir$objfile"
DEBUG _ "Commit created, index synchronized"

echo "$objdir$objfile"

exit 0