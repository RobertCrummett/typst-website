#!/bin/sh
# Build the whole site into _site/ (index.html, one page per post, the math
# font, and whatever is in static/) from the Typst sources. Every posts/*.typ
# is a post and must begin with a `#let meta = (...)` block; drafts/ is never
# built. Netlify runs this on every push and publishes _site/.
# Usage: ./build.sh [output-dir]     (default: _site)
#        NOFIX=name,... ./build.sh  build without those fixes from layout/fixes.typ
#                                    (NOFIX=all for none of them)
#        ./build.sh watch            rebuild _site/ on every save
#        ./build.sh pdf POST         live PDF preview of one post, e.g.
#                                    ./build.sh pdf drafts/my_next_post.typ
if [ "$1" = pdf ]; then
    [ -f "$2" ] || { echo "build.sh: no such post: $2" >&2; exit 1; }
    pdf="${TMPDIR:-/tmp}/$(basename "$2" .typ).pdf"
    echo "build.sh: watching $2 -> $pdf" >&2
    exec typst watch --root "$(dirname "$0")" --open "$2" "$pdf"
fi

cd "$(dirname "$0")" || exit 1

# Switch on the hooks in hooks/ (the pre-push check) in every clone that builds
# locally. Netlify builds a fresh clone and never pushes, so skip it there.
if [ -z "$NETLIFY" ] && [ "$(git config core.hooksPath)" != hooks ]; then
    git config core.hooksPath hooks 2>/dev/null && echo "build.sh: enabled the pre-push check in hooks/" >&2
fi

posts=""
for f in posts/*.typ; do
    id=$(basename "$f" .typ)
    if [ "$id" = index ]; then
        echo "build.sh: posts/index.typ would overwrite the home page; rename it" >&2
        exit 1
    fi
    if ! head -n 1 "$f" | grep -q '^#let meta'; then
        echo "build.sh: $f must begin with a #let meta = (...) block" >&2
        echo "          (unfinished? move it to drafts/)" >&2
        exit 1
    fi
    posts="$posts${posts:+,}$id"
done

out="_site"
[ "$1" = watch ] || out="${1:-_site}"
mkdir -p "$out"
rm -f "$out"/*.html   # so deleted posts disappear
cp -r layout/fonts "$out"/ || exit 1   # the math font (layout/fixes.typ)
# static/ goes to the site root as it is: icons, the web app manifest, ...
if [ -d static ]; then cp -r static/. "$out"/ || exit 1; fi

# The build time, zero-padded UTC, for pages to show as sys.inputs.built
# (Typst itself can read the date but not the time).
built=$(date -u '+%Y-%m-%d %H:%M')

# Typst reports each problem on one line, path:line:col: error: message, with
# the path relative to this folder, so an editor can jump to it (in nvim,
# :make; see the README). Its standing warning that bundle export is
# experimental is left out. The exit status is Typst's.
typst_site() {
    status=$(mktemp)
    { typst "$1" --diagnostic-format short --features html,bundle -f bundle \
        --input posts="$posts" --input nofix="$NOFIX" --input built="$built" site.typ "$out" 2>&1
      echo $? > "$status"; } |
    ROOT=$(pwd)/ WINROOT=$(printf '\\\\?\\%s\\' "$(pwd -W 2>/dev/null | tr / '\\')") awk '
        $0 == "warning: bundle export is experimental" { next }
        {
            if (index($0, ENVIRON["WINROOT"]) == 1) $0 = substr($0, length(ENVIRON["WINROOT"]) + 1)
            else if (index($0, ENVIRON["ROOT"]) == 1) $0 = substr($0, length(ENVIRON["ROOT"]) + 1)
            print; fflush()
        }'
    code=$(cat "$status"); rm -f "$status"
    return "$code"
}

if [ "$1" = watch ]; then
    typst_site watch
else
    typst_site compile
fi
