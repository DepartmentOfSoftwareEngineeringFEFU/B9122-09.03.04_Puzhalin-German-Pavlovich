# tests-utils.sh --- helper functions for working with tests

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common.sh" || exit 1

# Set these two variables in your test file.
msg_prefix=
logfile=

logfile_descr_num=4

ECHO ()
{
	printf >&$logfile_descr_num "%-20s %-8s %s\n" "$msg_prefix:" "$@"
}

RM ()
{
	DEBUG _ going to RM \$@ \($@\)
	for path; do
		case "$path" in
		""|/|/*)
			ECHO "ERROR: Refusing to rm dangerous path: '$path'" || false
			;;
		*)
			rm -rf "$path"
			;;
		esac
	done
}

testnum=0
inc_testnum ()
{
	testnum=$(( testnum + 1 ))
}

test_passed ()
{
	inc_testnum
	ECHO "test $testnum" "PASSED"
}

test_failed ()
{
	inc_testnum
	ECHO "test $testnum" "FAILED"
}

check_retcode ()
{
	if test "${1:?}" -eq "${2:?}"; then
		test_passed
	else
		test_failed
	fi
}
