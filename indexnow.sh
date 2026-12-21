#!/bin/sh
# Tell search engines that addresses on the site are gone, so they drop them
# from their results within days instead of whenever they next happen to look.
# This uses IndexNow, which Bing (whose results DuckDuckGo and Yahoo also
# show), Yandex, Naver, Seznam and Yep take part in; Google does not.
#
# hooks/pre-push runs this by itself, in the background, when a push removes
# or renames a post; it writes to .git/indexnow.log. By hand:
#     ./indexnow.sh /old_post_name.html /old_post_name
#
# It first waits, up to 15 minutes, for every address to answer 404 Not Found,
# that is, for Netlify to have published the push; an address that still
# answers by then is left out. static/indexnow.txt, published with the site,
# holds the key that shows the engines the notice comes from whoever runs the
# site; a new site makes its own (any 32 hex digits, see the README).
cd "$(dirname "$0")" || exit 1
[ $# -gt 0 ] || { echo "usage: ./indexnow.sh /address ..." >&2; exit 1; }

site=$(sed -n 's|^#let site-url = "\(https://[^/"]*\)/*".*|\1|p' config.typ)
key=$(cat static/indexnow.txt 2>/dev/null | tr -d '\r\n')
if [ -z "$site" ] || [ -z "$key" ]; then
    echo "indexnow: found no site-url in config.typ or no key in static/indexnow.txt" >&2
    exit 1
fi

deadline=$(( $(date +%s) + 900 ))
urls=""
for path in "$@"; do
    url="$site/${path#/}"
    while code=$(curl -s -o /dev/null -w '%{http_code}' "$url")
          [ "$code" != 404 ] && [ "$(date +%s)" -lt "$deadline" ]; do
        sleep 20
    done
    if [ "$code" = 404 ]; then
        urls="$urls${urls:+,}\"$url\""
    else
        echo "indexnow: $url still answers $code, so it was left out" >&2
    fi
done
[ -n "$urls" ] || exit 1

status=$(curl -s -o /dev/null -w '%{http_code}' \
    -H 'Content-Type: application/json; charset=utf-8' \
    --data "{\"host\":\"${site#https://}\",\"key\":\"$key\",\"keyLocation\":\"$site/indexnow.txt\",\"urlList\":[$urls]}" \
    https://api.indexnow.org/indexnow)
case $status in
    200|202) echo "indexnow: told search engines that these are gone: $urls" ;;
    *) echo "indexnow: the engines refused the notice (HTTP $status) for: $urls" >&2
       exit 1 ;;
esac
