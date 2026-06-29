# debug.sh --- debugging functions

DEBUG ()
{
	if ! var_is_unset DEBUG; then
		scriptname=$1 # `basename "$0"`
		shift
		if test "$scriptname" = _; then
			echo >&2 "DEBUG: $*" 
		else
			echo >&2 "DEBUG: $scriptname: $*" 
		fi
	fi
}

FMT_DEBUG ()
{
	scriptname=$1
	fmt="${2:?}"
	shift
	debug_str="`printf "$fmt" "$@"`"
	DEBUG _ "$debug_str"
}