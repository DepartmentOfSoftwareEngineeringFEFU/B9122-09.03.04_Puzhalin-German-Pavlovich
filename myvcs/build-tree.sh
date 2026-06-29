#!/bin/sh
# build-tree.sh --- build tree object

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1

check_prereqs

repo_root="$(get_repo_root)" || exit 1
cd "$repo_root" || exit 1

DEBUG _ "Working in repository: $repo_root"

index_file="$COREDIR/$INDEX_FILENAME"
tree_map="$COREDIR/$TREE_MAP_FILENAME"
all_paths=`mktemp`
grep '^name=' "$index_file" | cut -d= -f2 | sort -u > "$all_paths"

: > "$tree_map"

build_tree () {
	prefix="$1"
	DEBUG _ prefix = \'$prefix\'
	tree_content=`mktemp`
	tmpdirs=`mktemp`

	while read fullpath
	do
		DEBUG _ fullpath = \'$fullpath\'
		if test -z "$prefix"; then
			DEBUG _ prefix = \'$prefix\' \(in root directory\)
			if echo "$fullpath" | grep -q '/'; then
				dirname=`echo "$fullpath" | cut -d/ -f1`
				DEBUG _ dirname = $dirname
				echo "$dirname" >> "$tmpdirs"
			else
				hash=`get_blob_hash "$fullpath"`
				DEBUG _ hash of blob \($fullpath\) = $hash
				echo "blob $hash $fullpath" >> "$tree_content"
			fi
		else
			DEBUG _ prefix = \'$prefix\' \(in subdir\)
			if echo "$fullpath" | grep -q "^$prefix/"; then
				relative=`echo "$fullpath" | sed "s|^$prefix/||"`
				DEBUG _ relative = \'$relative\'
				if echo "$relative" | grep -q '/'; then
					subdir=`echo "$relative" | cut -d/ -f1`
					DEBUG _ subdir in \$relative = \'$subdir\'
					echo "$subdir" >> "$tmpdirs"
				else
					hash=`get_blob_hash "$fullpath"`
					echo "blob $hash $relative" >> "$tree_content"
					DEBUG _ hash of blob \($fullpath\) = $hash
				fi
			fi
		fi
	done < "$all_paths" 

	sort -u "$tmpdirs" -o "$tmpdirs"

	while read subdir; do
		DEBUG _ processing subdirs
		new_prefix="${prefix:+$prefix/}$subdir"
		DEBUG _ new_prefix = \'$new_prefix\'
		DEBUG _ calling build_tree with \'$new_prefix\' prefix
		subtree_hash=`build_tree "$new_prefix"`
		echo "tree $subtree_hash $subdir" >> "$tree_content"
	done < "$tmpdirs"

	sort -o "$tree_content" "$tree_content"
	
	if test ! -s "$tree_content"; then
		rm -f "$tree_content" "$tmpdirs"
		return
	fi

	tree_hash=`save_tree_object "$tree_content"`

	echo "$prefix $tree_hash" >> "$tree_map"

	rm -f "$tree_content" "$tmpdirs"
	echo "$tree_hash"
}
# The build_tree function ends here.


get_blob_hash ()
{
	filepath="$1"
	awk -v fpath="$filepath" '
		BEGIN {
			RS = ""
			FS = "\n"
		}

		{
			for (i = 1; i <= NF; i++) {
				if ($i == "name=" fpath) {
					for (j = 1; j <= NF; j++) {
						if ($j ~ /^checksum=/) {
							print substr($j, 10)
							exit
						}
					}
				}
			}
		}

	' "$index_file"
}

save_tree_object ()
{
	content_file="$1"
	tree_hash=`sha1sum "$content_file" | awk '{print $1}'`
	objdir=`echo "$tree_hash" | cut -b1,2`
	objfile=`echo "$tree_hash" | cut -b3-`

	mkdir "$COREDIR/$OBJS_DIR/$objdir"
	{
		echo tree
		$COMPRESS_CMD "$content_file"
	} > "$COREDIR/$OBJS_DIR/$objdir/$objfile"

	echo "$tree_hash"
}

DEBUG _ calling build_tree
root_hash=`build_tree ""`
DEBUG _ root_hash = "$root_hash"

if test -n "$root_hash"; then
	echo "$root_hash" > "$COREDIR/$CURTREE_ROOT_FILENAME"
else
	echo "No files to commit."
fi

exit 0
