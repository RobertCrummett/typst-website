// The entry point: build.sh compiles this file, and it makes every page of
// the site. What is on the home page is in home.typ; what every page looks
// like (its <head>, title and closing line) is in layout/page.typ.
#import "layout/page.typ": page, posted, site-name
#import "home.typ": home

// Posts, newest first. build.sh passes the id of every posts/*.typ, and each
// of those begins with a `#let meta = (...)` block that we read here.
//   meta fields: title, date ("M-D-YY"), summary,
//                listed: false  -> publish the page but leave it off the index.
// Unfinished posts live in drafts/, which is never built.
#let ids = sys.inputs.at("posts", default: "").split(",").filter(id => id != "")

// "11-6-26" -> (26, 11, 6), so posts sort by year, then month, then day.
#let date-key(date) = {
  let (m, d, y) = date.split("-").map(int)
  (y, m, d)
}

#let posts = (ids
  .map(id => {
    import "posts/" + id + ".typ": meta
    (id: id, ..meta)
  })
  .sorted(key: p => date-key(p.date))
  .rev())

// The home page, index.html.
#page("index.html", site-name, heading: site-name,
  description: "Robert Nate Crummett is a geophysics PhD candidate at the Colorado School of Mines. Notes on math, computing, and mineral exploration.",
  home(posts))

// One page per post, next to the home page: posts/convex_functions.typ becomes
// convex_functions.html. Titled after the post, described by its summary, and
// closed with a byline and a link back to the home page.
#for p in posts [
  #page(p.id + ".html", p.title + " — " + site-name,
    description: p.at("summary", default: none), heading: p.title,
    footer: [#site-name#if "date" in p [ · #posted(p.date)] · #link("index.html")[Home]])[
    #include("posts/" + p.id + ".typ")
  ] #label(p.id)
]
