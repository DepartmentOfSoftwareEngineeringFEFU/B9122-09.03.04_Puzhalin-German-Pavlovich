# utils.sh -- helper functions


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1

var_is_unset ()
{
	eval test "\"\${$1-unset}\"" = "unset"
}


check_prereqs ()
{
	test -d "$COREDIR" || perror_then_exit $ERR_REPO_NOT_REPO

	olddir=$(pwd)

	cd "$COREDIR" || perror_then_exit $ERR_REPO_CORRUPTED 
	
	test -w . || perror_then_exit $ERR_DIR_HAS_NO_WRITE_PERMS "$COREDIR"

	for dirnam in "$OBJS_DIR"
	do
		if ! test -d "$dirnam"; then
			perror_then_exit $ERR_REPO_CORRUPTED
		fi
		if ! test -w "$dirnam"; then
			perror_then_exit $ERR_DIR_HAS_NO_WRITE_PERMS "$dirnam"
		fi
	done

	for filenam in \
		"$INDEX_FILENAME" \
		"$CURCOMMIT_TRACKER_FILENAME" \
		"$SETTINGS_FILENAME"
	do
		if ! test -f "$filenam"; then
			perror_then_exit $ERR_REPO_CORRUPTED
		fi
		if ! test -w "$filenam"; then
			perror_then_exit $ERR_FILE_HAS_NO_WRITE_PERMS "$filenam"
		fi
	done

	cd "$olddir" || exit 1
}


# TEST IT!
get_repo_root ()
{
	: "${COREDIR:?}"
	oldpwd="$PWD"
	while test ! -d "$COREDIR"; do
		test "$PWD" = / && break
		cd ..
	done
	echo "$PWD"
	cd "$oldpwd"
}


# TEST IT!
dir_empty ()
{
	dir="${1:?}"
	test -z "`ls -A "$dir" 2>/dev/null`"
}


# TEST IT!
num_in_range ()
{
	lborder=${1:?}
	rborder=${2:?}
	num=${3:?}
	test $lborder -le $num -a $num -le $rborder
}


# TEST IT!
get_curr_commit_chksum ()
{
	exit;
}


# TEST IT!
get_curr_branch_name ()
{
	cat "$COREDIR/$CURBRANCH_TRACKER_FILENAME"
}


# TEST IT!
update_branch_leaf ()
{
	curr_branch_name=`get_curr_branch_name`
	DEBUG _ "current branch is $curr_branch_name"

	new_leaf="${1:?}"
	DEBUG _ "new_leaf is $new_leaf"

	rm -f "$COREDIR/$BRANCHES_DIR/$curr_branch_name"/*
	touch "$COREDIR/$BRANCHES_DIR/$curr_branch_name/$new_leaf"
}


# TEST IT!
get_local_user_fullname ()
{
	awk '
		BEGIN {
			FS="="
			OFS=FS
		}

		/^$/ {
			next
		}

		/\[local\]/ {
			category="local"
			next
		}

		/\[global\]/ {
			category="global"
			next
		}

		{
			if (category == "local" && $1 == "fullname") {
				print $2
				exit 0
			}
		}
	' "$COREDIR/$SETTINGS_FILENAME"
}


# TEST IT!
get_local_user_email ()
{
	awk '
		BEGIN {
			FS="="
			OFS=FS
		}

		/^$/ {
			next
		}

		/\[local\]/ {
			category="local"
			next
		}

		/\[global\]/ {
			category="global"
			next
		}

		{
			if (category == "local" && $1 == "email") {
				print $2
				exit 0
			}
		}
	' "$COREDIR/$SETTINGS_FILENAME"
}