# index.sh --- functions for working with index


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/object.sh" || exit 1


index_get_files ()
{
	awk -v RS= '{
		for (i = 1; i <= NF; i++) {
			if ($i ~ /^name=/) {
				name = substr($i, 6)
				print name
				break
			}
		}
	}' "$COREDIR/$INDEX_FILENAME"
}


index_get_checksum ()
{
	filename="${1:?}"
	
	awk -v RS= -v target="$filename" '
		{
			found = 0
			checksum = ""
			for (i = 1; i <= NF; i++) {
				if ($i ~ /^name=/ && substr($i, 6) == target) {
					found = 1
				}
				if ($i ~ /^checksum=/ && found) {
					checksum = substr($i, 10)
					print checksum
					exit
				}
			}
		}
	' "$COREDIR/$INDEX_FILENAME"
}


index_calc_checksum ()
{
	filename="${1:?}"
	
	if test ! -f "$filename"; then
		return
	fi
	
	sha1sum "$filename" | awk '{ print $1 }'
}


index_file_is_tracked ()
{
	filename="${1:?}"
	
	awk -v RS= -v target="$filename" '
		{
			for (i = 1; i <= NF; i++) {
				if ($i ~ /^name=/ && substr($i, 6) == target) {
					found = 1
					exit
				}
			}
		}
		END {
			if (found) exit 0
			else exit 1
		}
	' "$COREDIR/$INDEX_FILENAME"
	
	return $?
}


index_add_file ()
{
	filename="${1:?}"

	if test ! -e "$filename"; then
		perror_then_cont $ERR_FS_OBJ_NOT_EXIST "$filename"
		return
	fi

	if test -d "$filename"; then
		if dir_empty "$filename"; then
			DEBUG _ \'$filename\' is an empty directory. Skip.
			return
		fi
		DEBUG _ \'$filename\' is a directory. Going deeper.
		exposed_dir="$filename"
		for file in "${exposed_dir%/}"/*; do
			DEBUG _ adding file \'$file\' to index
			index_add_file "$file"
		done
		return
	elif test ! -f "$filename"; then
		perror_then_cont $ERR_FILE_FMT_UNSUPPORTED "$filename"
		return
	fi

	checksum=`sha1sum "$filename" | awk '{ print $1 }'`
	objdir=`echo $checksum | cut -b1,2`
	objfile=`echo $checksum | cut -b3-`

	if test ! -d "$COREDIR/$OBJS_DIR/$objdir"; then
		if ! mkdir "$COREDIR/$OBJS_DIR/$objdir"; then
			perror_then_cont $ERR_MKDIR_FAILED "$objdir"
		fi
	fi

	{
		echo "blob"
		$COMPRESS_CMD "$filename"
	} > "$COREDIR/$OBJS_DIR/$objdir/$objfile"

	indexfile="$COREDIR/$INDEX_FILENAME"

	if grep -q "name=$filename" "$indexfile" 2>/dev/null; then
		awk -v RS= -v ORS="\n\n" -v f="$filename" -v chk="$checksum" '
			{
				found = 0
				regexp = "^name=" f
				
				for (i = 1; i <= NF; i++) {
					if ($i ~ regexp) {
						found = 1
					}
				}
				
				if (found) {
					print "name=" f
					print "checksum=" chk
				} else {
					print
				}
		}' "$indexfile" >"$indexfile.tmp" && mv "$indexfile.tmp" "$indexfile"
	else
		echo "name=$filename" >> "$indexfile"
		echo "checksum=$checksum" >> "$indexfile" 
		echo "" >> "$indexfile"
	fi
}


index_delete_file ()
{
	filename="${1:?}"
	
	if ! index_file_is_tracked "$filename"; then
		perror_then_cont $ERR_INDEX_FILE_NOT_FOUND "$filename"
		return 1
	fi
	
	indexfile="$COREDIR/$INDEX_FILENAME"

	awk -v RS= -v ORS="\n\n" -v target="$filename" '
		{
			found = 0
			for (i = 1; i <= NF; i++) {
				if ($i ~ /^name=/ && substr($i, 6) == target) {
					found = 1
					break
				}
			}
			if (!found) {
				print
			}
		}
	' "$indexfile" >"$indexfile.tmp" && mv "$indexfile.tmp" "$indexfile"
	
	DEBUG _ "Removed '$filename' from index"
	
	return 0
}


index_sync_with_commit ()
{
	chksum="${1:?}"
	
	objtype="$(objtype "$chksum")"
	if test "$objtype" != "commit"; then
		perror_then_exit $ERR_CHKSUM_OBJ_TYPE_EXPECTATION "$objtype" "commit"
	fi
	
	root_tree="$(get_root_from_commit "$chksum")"
	
	tree_list="/tmp/tree_list_$$"
	(
		unset DEBUG
		"$SCRIPT_DIR/traverse-tree.sh" "$root_tree"
	) >"$tree_list" 2>/dev/null
	
	if test $? -ne 0; then
		rm -f "$tree_list"
		perror_then_exit $ERR_EXTRN_SCRIPT_FAILED "$SCRIPT_DIR/traverse-tree.sh"
		return 1
	fi
	
	: >"$COREDIR/$INDEX_FILENAME"
	
	while read -r chksum_file relatpath; do
		if test -n "$relatpath"; then
			echo "name=$relatpath" >> "$COREDIR/$INDEX_FILENAME"
			echo "checksum=$chksum_file" >> "$COREDIR/$INDEX_FILENAME"
			echo "" >> "$COREDIR/$INDEX_FILENAME"
		fi
	done <"$tree_list"
	
	rm -f "$tree_list"
	
	DEBUG _ "Index synchronized with commit $commit_hash"

	return 0
}