// Everything about this particular site that the framework needs to know.
// theme.typ, site.typ and indexnow.sh read it; nothing else in the framework
// names this site. See "Your own site from this one" in the README.

// Who and where the site is: page titles, bylines and canonical addresses.
#let site-name = "Robert Nate Crummett"
#let site-url = "https://robertcrummett.com/"

// The home page's snippet in search results, and the heading over its list
// of posts. Above the list goes index.typ, below it footer.typ.
#let home-description = "Robert Nate Crummett is a geophysics PhD candidate at the Colorado School of Mines. Notes on math, computing, and mineral exploration."
#let posts-heading = "Thoughts"

// Files in static/ that every page links from its <head>: icons for browser
// tabs and home screens, and the web app manifest. Paths from the site root.
#let head-links = (
  (rel: "apple-touch-icon", sizes: "180x180", href: "icons/apple-touch-icon.png"),
  (rel: "icon", type: "image/png", sizes: "32x32", href: "icons/favicon-32x32.png"),
  (rel: "icon", type: "image/png", sizes: "16x16", href: "icons/favicon-16x16.png"),
  (rel: "manifest", href: "site.webmanifest"),
)
