// The home page, top to bottom: bio, links, the list of posts, and when the
// site was built. site.typ makes it into index.html, handing it the posts,
// newest first.
#import "layout/page.typ": hr, posted

#let home(posts) = [
= Bio

My name is [Robert] Nate Crummett.

I am a geophysics PhD candidate, trained by Dr.~Mengli~Zhang and Dr.~Yaoguo~Li
at the Colorado School of Mines. I am fascinated by computers, mathematical
physics, and mineral exploration. My goal is to produce simple, effective
solutions to complicated engineering problems in the mineral exploration
landscape.

#hr

= Links

Email#sym.space.en#link("mailto:robertcrummett@robertcrummett.com")

/*
Got a tricky job? Shoot me an email, and we can talk on the line if you are
serious. I do not consider most inversions terribly tricky... Throw up the
bat signal when you need a better tide correction or something.
*/

Social#sym.space.en#link("https://www.linkedin.com/in/robert-crummett")

CGEM#sym.space.en#link("https://cgem.mines.edu/")

#hr

= Thoughts

// Every post but those marked `listed: false`, each a link to its page.
#for p in posts.filter(p => p.at("listed", default: true)) {
  html.elem("p")[
    *#link(label(p.id))[#p.title]*#sym.space.quad #posted(p.date)#html.elem("br")
    #p.summary
  ]
}

#hr

// build.sh passes the build time as "YYYY-MM-DD HH:MM"; built without it
// (typst compile site.typ by hand), the page shows just today's date.
#let now = sys.inputs.at("built", default: datetime.today().display())
#text(fill: red)[Regenerated #now UTC]
]
