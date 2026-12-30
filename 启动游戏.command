#!/bin/sh
# Finder shortcut. The actual launcher is start.py on both platforms.
cd "$(dirname "$0")" || exit 1
PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
export PATH
python3 start.py "$@"
result=$?
if [ "$result" -ne 0 ] && [ -t 0 ]; then
    printf '没有正常启动。按回车退出。\n'
    read -r reply
fi
exit "$result"
