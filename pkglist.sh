#!/bin/sh
D="$(cd "$(dirname "$0")" && pwd)"
cat "$D/packages.txt"
[ "${WITH_FIREFOX:-1}" = 1 ] && cat "$D/packages-firefox.txt"
exit 0
