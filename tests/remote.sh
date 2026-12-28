#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
tern plugin test . tests/remote.txt --out "$out"

# A saved style can still miss its row. Check the computed background and
# that the custom icon's deck is visible with the native pane icon hidden.
check_row() {
    jq -e --arg row "$2" --arg color "$3" '
        def matches($suffix): .elements[] | select(.path | test($row + $suffix + "$"));
        any(matches(""); .visible and .backgroundColor == $color) and
        any(matches(">span[.]tn-dk[.][^>]+"); .visible) and
        any(matches(">span[.]tn-dk[.][^>]+>span[.]tn-dk-c[.][^>]+"); .visible == false)
    ' "$1" >/dev/null || { echo "Unexpected tab appearance for $2 in $1" >&2; exit 1; }
}

for theme in '' '-dark'; do
    sidebar="$out/remote/sidebar$theme.layout.json"
    check_row "$sidebar" '#sidebar>.*>button[.]nav-row' 'rgb(36, 88, 82)'
    check_row "$sidebar" '#sidebar>.*>button[.]nav-row[.]on' 'rgb(172, 37, 99)'
    check_row "$out/remote/strip$theme.layout.json" '#tabbar>.*>button[.]tt[.]kit-tab[.]on' 'rgb(172, 37, 99)'
done
