// Page chrome and shared helpers. Plain HTML with mostly browser-default styling:
// an <h1> page title, <h2>/<h3> for = and == headings (Typst's default in
// HTML export), <hr> rules, the site's own fonts, and a few lines of CSS.
// Workarounds for how browsers draw the math live apart, in fixes.typ (next to
// this file).
#import "fixes.typ"
#import "syntax.typ"
#import "references.typ": references  // for posts to import from here
#import "fonts/font-ranges.typ": text-range, text-more-range

// Who and where the site is: used in page titles, bylines and canonical URLs.
#let site-name = "Robert Nate Crummett"
#let site-url = "https://robertcrummett.com/"

// "Posted 10-2-26", with the date repeated in the yyyy-mm-dd form that search
// engines and other programs read. Post dates are written m-d-yy.
#let posted(date) = {
  let (m, d, y) = date.split("-").map(s => if s.len() < 2 { "0" + s } else { s })
  [Posted #html.elem("time", attrs: (datetime: "20" + y + "-" + m + "-" + d))[#date]]
}

// Horizontal rule, for use in posts: #hr. A <hr> on the site, and a plain line
// when a post is compiled on its own to PDF for previewing.
#let hr = context if target() == "html" { html.elem("hr") } else { line(length: 100%) }

// The site brings its text and code fonts, New Computer Modern, so every
// browser draws the same letters, and they match the math (see math-font in
// fixes.typ). Pages must not wait for them:
// - The files are small, and a browser fetches only those a page uses.
//   fonts/subset.py makes them and explains the -more file.
// - font-display: swap shows the text at once in a font the reader already
//   has. The Fallback fonts are those, scaled to New Computer Modern's widths,
//   so the page hardly moves when the real font arrives.
#let text-css(prefix) = {
  let face(family, file, extra) = "@font-face { font-family: \"" + family + "\"; src: url(\"" + prefix + "fonts/" + file + ".woff2\") format(\"woff2\"); " + extra + "font-display: swap; }\n"
  let fallback(family, fonts, scale, extra: "") = "@font-face { font-family: \"" + family + "\"; src: " + fonts.map(f => "local(\"" + f + "\")").join(", ") + "; " + extra + "size-adjust: " + str(scale) + "%; }\n"
  // Without both ranges, Firefox and Safari fetch the -more files needlessly.
  face("New Computer Modern", "NewCM10-Book-more", "unicode-range: " + text-more-range + "; ")
  face("New Computer Modern", "NewCM10-BookItalic-more", "font-style: italic; unicode-range: " + text-more-range + "; ")
  face("New Computer Modern", "NewCM10-Book", "unicode-range: " + text-range + "; ")
  face("New Computer Modern", "NewCM10-BookItalic", "font-style: italic; unicode-range: " + text-range + "; ")
  face("New Computer Modern", "NewCM10-Bold", "font-weight: bold; ")
  face("New Computer Modern", "NewCM10-BoldItalic", "font-weight: bold; font-style: italic; ")
  face("New Computer Modern Mono", "NewCMMono10-Regular", "")
  fallback("Text Fallback", ("Times New Roman", "Times", "Liberation Serif"), 110.3)
  fallback("Text Fallback", ("Times New Roman Bold", "Times Bold", "Liberation Serif Bold"), 118.2, extra: "font-weight: bold; ")
  fallback("Code Fallback 1", ("Consolas",), 95.5)
  fallback("Code Fallback 2", ("Menlo Regular", "Menlo", "DejaVu Sans Mono", "Courier New"), 87.3)
  "body { font-family: \"New Computer Modern\", \"Text Fallback\", serif; line-height: 1.3; }\n"
  // Browsers shrink fonts named only "monospace"; sizes are set here instead.
  "code, pre { font-family: \"New Computer Modern Mono\", \"Code Fallback 1\", \"Code Fallback 2\", monospace; font-size: 1em; }\n"
  "pre { font-size: 0.875em; }"
}

// A full page. `prefix` is the relative path back to the site root.
// `title` is the browser-tab and search-result headline, `description` the
// snippet shown under it, `heading` the <h1>, and `footer` a closing line
// set below a rule.
#let page(path, title, prefix: "", description: none, heading: none, footer: none, body) = document(path, title: [#title])[
  #html.elem("html", attrs: (lang: "en"))[
    #html.elem("head")[
      #html.elem("meta", attrs: (charset: "utf-8"))
      #html.elem("title")[#title]
      #html.elem("meta", attrs: (name: "viewport", content: "width=device-width, initial-scale=1.0"))
      #if description != none { html.elem("meta", attrs: (name: "description", content: description)) }
      // Each page answers at several addresses (with or without www and
      // .html); this names the one search engines should index.
      #html.elem("link", attrs: (rel: "canonical", href: site-url + (if path == "index.html" { "" } else { path })))
      #html.elem("link", attrs: (rel: "apple-touch-icon", sizes: "180x180", href: prefix + "icons/apple-touch-icon.png"))
      #html.elem("link", attrs: (rel: "icon", type: "image/png", sizes: "32x32", href: prefix + "icons/favicon-32x32.png"))
      #html.elem("link", attrs: (rel: "icon", type: "image/png", sizes: "16x16", href: prefix + "icons/favicon-16x16.png"))
      #html.elem("link", attrs: (rel: "manifest", href: prefix + "site.webmanifest"))
      // Long code lines and wide display equations scroll inside their block
      // instead of widening the whole page on a phone. A scrolling box clips
      // whatever pokes out of it, and fractions and sums reach a few pixels
      // past the equation's box, so give them room without moving the
      // equation.
      #html.elem("style", "pre, div.equation { overflow-x: auto; }\ndiv.equation { padding: 0.5em 0; margin: -0.5em 0; }\n[role=doc-bibliography] ul { padding-left: 0; }")
      #html.elem("style", text-css(prefix))
      #let fix-css = fixes.css(prefix)
      #if fix-css != "" { html.elem("style", fix-css) }
    ]
    #html.elem("body")[
      #show: fixes.apply
      #show: syntax.apply
      // Safari sizes <math> to its content and ignores overflow on it, so
      // each display equation gets a <div> to scroll in.
      #show math.equation.where(block: true): it => html.elem("div", attrs: (class: "equation"), it)
      #if heading != none [#html.elem("h1")[#heading]]
      #body
      #if footer != none [#html.elem("footer")[#hr #html.elem("p")[#footer]]]
    ]
  ]
]
