#import "theme.typ": hr

#hr

// build.sh passes the build time as "YYYY-MM-DD HH:MM"; a post compiled on
// its own (the PDF preview) shows just today's date.
#let now = sys.inputs.at("built", default: datetime.today().display())
#text(fill: red)[Regenerated #now UTC]
