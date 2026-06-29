# object.sh -- functions for working with objects

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1

: ${COREDIR:?} ${OBJS_DIR:?}


objdirname ()
{
	echo "${1:?}" | cut -b1,2
}


objfilename ()
{
	echo "${1:?}" | cut -b3-
}


objtype ()
{
	chksum="${1:?}"
	objfile="`objfilename "$chksum"`"
	objdir="`objdirname "$chksum"`"
	head -n1 "$COREDIR/$OBJS_DIR/$objdir/$objfile"
}


chksum_unique ()
{
	chksum_prefix="${1:?}"
	chksumsfilename="${2:?}"
	nmatches=`grep -c "^$chksum_prefix" "$chksumsfilename"`
	echo $nmatches
	test $nmatches -eq 1
}


get_chksum_from_its_prefix ()
{
	chksum_prefix="${1:?}"
	chksumsfilename="`$SCRIPT_DIR/collect-checksums.sh`"
	if test $? -ne 0; then
		rm -f "$chksumsfilename"
		perror_then_exit $ERR_EXTRN_SCRIPT_FAILED "./collect-checksums.sh"
	fi

	nmatches=`chksum_unique "$chksum_prefix" "$chksumsfilename"`
	chksum_unique_success=$?

	DEBUG _ $nmatches matches were found with "'$chksum_prefix'" prefix

	if test $chksum_unique_success -ne 0; then
		perror_then_exit $ERR_CHKSUM_LOOKUP
	fi

	chksum=`grep "^$chksum_prefix" "$chksumsfilename"`
	rm "$chksumsfilename"
	echo $chksum
}

get_root_from_commit ()
{
	chksum="${1:?}"
	objtype="$(objtype "$chksum")"
	root="$(
		unset DEBUG
		"$SCRIPT_DIR/print-object.sh" "$chksum" | sed -n '/^root:/p' | awk '{ print $2 }'
	)"
	echo "$root"
}
