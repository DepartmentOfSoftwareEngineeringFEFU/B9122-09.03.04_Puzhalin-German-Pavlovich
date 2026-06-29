#!/bin/sh
# upload-commits.sh --- upload commits to server

usage ()
{
    echo "Usage: myvcs upload-commits <research-id> [--server=http://localhost:8000]"
    echo "                                                                           "
    echo "Uploads all commits to the server for the specified research"
} >&2

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common-vars.sh" || exit 1
. "$SCRIPT_DIR/utils.sh" || exit 1

check_prereqs

if test $# -lt 1; then
    usage
    exit 1
fi

research_id="$1"
server="${SERVER:-http://localhost:8000}"

# Экспортируем коммиты
commits_json="$("$SCRIPT_DIR/export-commits.sh")"

if test -z "$commits_json" || test "$commits_json" = "[]"; then
    echo "No commits to upload"
    exit 0
fi

# Получаем текущего пользователя
username="$(get_local_user_fullname)"
email="$(get_local_user_email)"

# Тримминг
username=$(echo "$username" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
email=$(echo "$email" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

if test -z "$username" || test -z "$email"; then
    echo "Error: User metadata not set. Run 'myvcs config -l fullname=\"Your Name\"' first"
    exit 1
fi

# Экранируем для JSON
username_escaped=$(echo "$username" | sed 's/"/\\"/g')
email_escaped=$(echo "$email" | sed 's/"/\\"/g')

# Загружаем на сервер
echo "Uploading commits to server..."
response=$(curl -s -X POST \
    -H "Content-Type: application/json" \
    -d "{
        \"research_id\": $research_id,
        \"commits\": $commits_json,
        \"author\": \"$username_escaped\",
        \"email\": \"$email_escaped\"
    }" \
    "$server/researches/$research_id/commits" 2>/dev/null)

if test $? -eq 0; then
    echo "Upload successful: $response"
else
    echo "Error: Failed to upload commits" >&2
    exit 1
fi