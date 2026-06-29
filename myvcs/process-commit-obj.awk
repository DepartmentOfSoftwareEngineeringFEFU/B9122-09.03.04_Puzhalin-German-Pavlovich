#!/usr/bin/awk -f
# process-commit-obj.awk

BEGIN {
    FS=": "
}

{
    field = $1
    value = $2

    gsub(/^[ \t]+|[ \t]+$/, "", value)

    if (f == field)
        print value
}