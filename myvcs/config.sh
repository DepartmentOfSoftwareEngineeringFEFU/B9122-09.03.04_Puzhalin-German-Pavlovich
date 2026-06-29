#!/bin/sh
# config.sh -- configure your working environment

usage ()
{
	echo "Usage: myvcs config -L <setting=value>"
	echo "       myvcs config -G <setting=value>"
	echo "       myvcs config                   "
	echo "       myvcs config -h                "
	echo "       myvcs config -s                "
	echo "       myvcs config -l                "
	echo "       myvcs config -g                "
	echo "                                      "
	echo "-G stands for \"set global setting\"  "
	echo "-L stands for \"set local setting\"   "
	echo "-s stands for \"show ALL settings\"   "
	echo "-l stands for \"show local settings\" "
	echo "-g stands for \"show global settings\""
	echo "-h stands for \"help\"                "
} >&2


show_settings ()
{
	awk -v cat="${1:?}" '
		BEGIN{FS="="}

		/^$/{next}

		/^\[local\]$/{category="local"}
		/^\[global\]$/{category="global"}

		{ if (category == cat) print $0 }
	' "$COREDIR/$SETTINGS_FILENAME"
}


show_local_settings ()
{
	show_settings "local"
}


show_global_settings ()
{
	show_settings "global"
}


update_setting ()
{
	category="${1:?}"  # local or global
	key="${2:?}"
	value="${3:?}"

	tmpsettingsfile="settings$$"

	awk -v cat="$category" -v ky="$key" -v vl="$value" '
		BEGIN {
			FS="="
			OFS=FS
		}

		/^$/ {
			print
			next
		}

		/\[local\]/ {
			category="local"
			print
			next
		}

		/\[global\]/ {
			category="global"
			print
			next
		}

		{
			if ($1 == ky && cat == category)
				$2 = vl

			print $1, $2
		}
	' "$COREDIR/$SETTINGS_FILENAME" >$tmpsettingsfile &&
		mv $tmpsettingsfile "$COREDIR/$SETTINGS_FILENAME"
}



SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1

check_prereqs

if ! num_in_range 1 2 $#; then
	usage
	exit $ERR_CMDLINE_NARGS
fi

while getopts G:L:hsgl opt
do
	case $opt in
	G)
		category="global"
		keyvalue=$OPTARG
		;;
	L)
		category="local"
		keyvalue=$OPTARG
		;;
	h)
		usage
		exit 0
		;;
	s)
		show_global_settings
		echo ""
		show_local_settings
		exit 0
		;;
	g)
		show_global_settings
		exit 0
		;;
	l)
		show_local_settings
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
if var_is_unset keyvalue; then
	usage
	exit 0
fi

keyval_patt='^.*=.*$'

if ! echo $keyvalue | grep -q "$keyval_patt"; then
	usage
	exit $ERR_CMDLINE_OPT_ARG_FMT
fi

key=$(echo $keyvalue | cut -d= -f1)
val=$(echo $keyvalue | cut -d= -f2)

if ! grep -q "^$key=" "$COREDIR/$SETTINGS_FILENAME"; then
	perror_then_exit $ERR_SETTINGS_UNKNOWN_KEY $key
fi

tmpsettingsfile="settings$$"

update_setting "$category" "$key" "$val"

exit 0
