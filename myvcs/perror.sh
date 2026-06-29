# perror.sh --- 

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1

nxt_err_retcode=42
init_err_retcode ()
{
	eval "$1=$nxt_err_retcode"
	nxt_err_retcode=$(( nxt_err_retcode + 1 ))
}


init_err_retcode ERR_REPO_INIT_FAILED
init_err_retcode ERR_REPO_NOT_REPO
init_err_retcode ERR_REPO_CORRUPTED

init_err_retcode ERR_DIR_EXIST
init_err_retcode ERR_DIR_HAS_NO_WRITE_PERMS

init_err_retcode ERR_FILE_HAS_NO_WRITE_PERMS
init_err_retcode ERR_FILE_NOT_EXIST
init_err_retcode ERR_FILE_FMT_UNSUPPORTED

init_err_retcode ERR_CMDLINE_NARGS
init_err_retcode ERR_CMDLINE_OPT_ARG_FMT
init_err_retcode ERR_CMDLINE_OPT_UNKNOWN

init_err_retcode ERR_SETTINGS_UNKNOWN_KEY

init_err_retcode ERR_CHKSUM_LOOKUP
init_err_retcode ERR_CHKSUM_OBJ_TYPE_EXPECTATION

init_err_retcode ERR_MKDIR_FAILED

init_err_retcode ERR_EXTRN_SCRIPT_FAILED

init_err_retcode ERR_FS_OBJ_NOT_EXIST

init_err_retcode ERR_USER_METADATA_EMPTY

init_err_retcode ERR_INDEX_FILE_NOT_FOUND


match_errcode_to_msg ()
{
	errcode=${1:?match_error_code_to_message: error code is not provided.}
	arg1="${2:-UNSET_OR_NULL}"
	arg2="${3:-UNSET_OR_NULL}"
	case $errcode in
	$ERR_DIR_EXIST)
		if test "$arg1" = "$COREDIR"; then
			printf "%s" "Repository already exists."
		else
			printf "%s" "Directory '$arg1' already exists."
		fi
		;;
	$ERR_REPO_INIT_FAILED)
		printf "%s" "Failed to initialize repository."
		;;
	$ERR_REPO_NOT_REPO)
		printf "%s" "Current directory is not a valid repository."
		;;
	$ERR_REPO_CORRUPTED)
		printf "%s" "Current directory is not a valid repository."
		;;
	$ERR_DIR_HAS_NO_WRITE_PERMS)
		printf "%s" "Directory '$arg1' has no write permission."
		;;
	$ERR_FILE_HAS_NO_WRITE_PERMS)
		printf "%s" "File '$arg1' has no write permission."
		;;
	$ERR_MKDIR_FAILED)
		printf "%s" "mkdir failed to create '$arg1' directory."
		;;
	$ERR_EXTRN_SCRIPT_FAILED)
		printf "%s" "External script '$arg1' exited with a nonzero exit status."
		;;
	$ERR_CMDLINE_NARGS)
		printf "%s" "Incorrect number of command line args: '$arg1' expected, got '$arg2'."
		;;
	$ERR_CMDLINE_OPT_ARG_FMT)
		printf "%s" "Invalid fmt of the command line option argument. '$arg1' fmt was expected."
		;;
	$ERR_CMDLINE_OPT_UNKNOWN)
		printf "%s" "Unknown command-line option '$arg1' is provided."
		;;
	$ERR_SETTINGS_UNKNOWN_KEY)
		printf "%s" "Unknown settings key '$arg1'."
		;;
	$ERR_FILE_NOT_EXIST)
		if test "$arg1" = "$COREDIR/$INDEX_FILENAME"; then
			printf "%s" "There is no index and that's pretty strange!"
		else
			printf "%s" "Nonexistent file '$arg1'."
		fi
		;;
	$ERR_FILE_FMT_UNSUPPORTED)
		printf "%s" "File '$arg1' has unsupported format."
		;;
	$ERR_CHKSUM_LOOKUP)
		printf "%s" "The object's checksum is not unique or was not found."
		;;
	$ERR_CHKSUM_OBJ_TYPE_EXPECTATION)
		printf "%s" "Given checksum refers to object type '$arg1', but the expected type is '$arg2'."
		;;
	$ERR_FS_OBJ_NOT_EXIST)
		printf "%s" "Filesystem object ($arg1) does not exist."
		;;
	$ERR_USER_METADATA_EMPTY)
		printf "%s" "Write down your fullname and email (see 'myvcs config' command)"
		;;
	$ERR_INDEX_FILE_NOT_FOUND)
		printf "%s" "File \"$arg1\" is not in the index."
		;;
	*)
		printf "%s" "Unknown error code."
		;;
	esac
}

perror_then_cont ()
{
	errcode=${1:?perror_then_cont: error code is not provided.}
	arg1=${2:-UNSET_OR_NULL}
	arg2=${3:-UNSET_OR_NULL}

	errmsg=`match_errcode_to_msg $errcode "$arg1" "$arg2"`
	echo >&2 "$errmsg"
}

perror_then_exit ()
{
	errcode=${1:?perror_then_exit: error code is not provided.}
	perror_then_cont "$@"
	echo >&2 "Exit."
	exit $errcode
}