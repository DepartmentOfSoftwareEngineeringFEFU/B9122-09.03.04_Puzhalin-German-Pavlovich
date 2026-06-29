#!/bin/sh
# export-commits.sh --- export all commits to JSON format

usage ()
{
    echo "Usage: myvcs export [--format=json]"
    echo "       myvcs export -h              "
    echo "                                    "
    echo "-h stands for \"help\"              "
    echo "--format=json   Output in JSON format (default)"
} >&2


SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1
. "$SCRIPT_DIR/object.sh" || exit 1
. "$SCRIPT_DIR/debug.sh" || exit 1
. "$SCRIPT_DIR/perror.sh" || exit 1

check_prereqs

if ! num_in_range 0 1 $#; then
    usage
    exit $ERR_CMDLINE_NARGS
fi

format="json"

while test $# -gt 0; do
    case "$1" in
        -h)
            usage
            exit 0
            ;;
        --format=json)
            format="json"
            ;;
        --format=*)
            echo "Unknown format: ${1#--format=}" >&2
            usage
            exit 1
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage
            exit 1
            ;;
    esac
    shift
done

repo_root="$(get_repo_root)" || exit 1
cd "$repo_root" || exit 1

# trim - убираем пробелы в начале и конце строки
trim()
{
    echo "$1" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
}

# json_escape - экранируем кавычки и обратные слеши
json_escape()
{
    echo "$1" | sed 's/\\/\\\\/g' | sed 's/"/\\"/g'
}

# Получить всех родителей коммита
get_commit_parents ()
{
    chksum="${1:?}"
    "$SCRIPT_DIR/print-object.sh" "$chksum" 2>/dev/null | sed -n '/^parent:/p' | awk '{ print $2 }'
}

# Получить информацию о коммите
get_commit_info ()
{
    chksum="${1:?}"
    
    message_raw="$("$SCRIPT_DIR/print-object.sh" "$chksum" 2>/dev/null | sed -n '/^message:/p' | sed 's/^message: //')"
    root="$("$SCRIPT_DIR/print-object.sh" "$chksum" 2>/dev/null | sed -n '/^root:/p' | awk '{ print $2 }')"
    author_raw="$("$SCRIPT_DIR/print-object.sh" "$chksum" 2>/dev/null | sed -n '/^author:/p' | sed 's/^author: //')"
    email_raw="$("$SCRIPT_DIR/print-object.sh" "$chksum" 2>/dev/null | sed -n '/^email:/p' | sed 's/^email: //')"
    date_raw="$("$SCRIPT_DIR/print-object.sh" "$chksum" 2>/dev/null | sed -n '/^date:/p' | sed 's/^date: //')"
    parents=$(get_commit_parents "$chksum")
    
    # Тримминг
    message=$(trim "$message_raw")
    author=$(trim "$author_raw")
    email=$(trim "$email_raw")
    date=$(trim "$date_raw")
    
    # Преобразуем дату в Unix timestamp
    timestamp=$(date -d "$date" +%s 2>/dev/null || echo "0")
    
    # Собираем родителей в массив
    parent_list=""
    for p in $parents; do
        p_trimmed=$(trim "$p")
        if test -n "$parent_list"; then
            parent_list="$parent_list, \"$p_trimmed\""
        else
            parent_list="\"$p_trimmed\""
        fi
    done
    
    # Экранируем для JSON
    msg_escaped=$(json_escape "$message")
    author_escaped=$(json_escape "$author")
    
    echo "    {"
    echo "      \"hash\": \"$chksum\","
    echo "      \"message\": \"$msg_escaped\","
    echo "      \"root\": \"$root\","
    echo "      \"author\": \"$author_escaped\","
    echo "      \"email\": \"$email\","
    echo "      \"date\": \"$date\","
    echo "      \"timestamp\": $timestamp,"
    echo "      \"parents\": [${parent_list}]"
    echo "    }"
}

# Собрать все коммиты
collect_all_commits ()
{
    find "$COREDIR/$OBJS_DIR" -type f 2>/dev/null | while read objfile; do
        objpath="${objfile#$COREDIR/$OBJS_DIR/}"
        chksum="$(echo "$objpath" | tr -d '/')"
        
        objtype="$(objtype "$chksum" 2>/dev/null)"
        if test "$objtype" = "commit"; then
            echo "$chksum"
        fi
    done | sort -u
}

all_commits=$(collect_all_commits)

if test -z "$all_commits"; then
    echo "[]"
    exit 0
fi

# JSON вывод
echo "["
first=1
for commit in $all_commits; do
    if test "$first" -eq 1; then
        first=0
    else
        echo ","
    fi
    get_commit_info "$commit"
done
echo ""
echo "]"

exit 0