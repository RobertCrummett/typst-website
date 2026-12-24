// A post's reference list, written in the post itself as BibLaTeX, so there are
// no .bib files:
//
//   Some claim @key, or a closer look @key[§2].
//   #references(```bib
//   @online{key,
//     author = {{PROJ documentation}},
//     title = {cs2cs},
//     url = {https://proj.org/en/stable/apps/cs2cs.html},
//   }
//   ```)
//
// Double braces keep an organization's name whole. Entries appear only if
// cited, in the order cited. Anything the style has no place for (a report
// number, a section) goes in `note`.

// A paper takes journal, volume, number (the issue), pages, year and doi:
//
//   @article{key,
//     author = {Doe, Jane and Roe, Richard},
//     title = {A Title},
//     journal = {Geophysics},
//     volume = {85}, number = {3}, pages = {1--10}, year = {2020},
//     doi = {10.1190/example},
//   }

// A book takes edition (a number), publisher, address (the city) and year.

// How citations and entries look (CSL): [1], then author, title, journal
// volume(issue), pages, edition, publisher, city, year, note, link (the DOI if
// there is one).
#let style = ```xml
<?xml version="1.0" encoding="utf-8"?>
<style xmlns="http://purl.org/net/xbiblio/csl" class="in-text" version="1.0">
  <info><title>Site</title><id>site</id><updated>2026-01-01T00:00:00Z</updated></info>
  <citation collapse="citation-number">
    <sort><key variable="citation-number"/></sort>
    <layout prefix="[" suffix="]" delimiter=", ">
      <group delimiter=", "><text variable="citation-number"/><text variable="locator"/></group>
    </layout>
  </citation>
  <bibliography second-field-align="flush">
    <layout>
      <text variable="citation-number" prefix="[" suffix="]"/>
      <group delimiter=" ">
        <group delimiter=", " suffix=".">
          <names variable="author"><name and="text" initialize-with=". "/></names>
          <text variable="title" font-style="italic"/>
          <group delimiter=" ">
            <text variable="container-title"/>
            <group><text variable="volume"/><text variable="issue" prefix="(" suffix=")"/></group>
          </group>
          <text variable="page"/>
          <choose>
            <if is-numeric="edition"><group delimiter=" "><number variable="edition" form="ordinal"/><text value="ed."/></group></if>
            <else><text variable="edition"/></else>
          </choose>
          <text variable="publisher"/>
          <text variable="publisher-place"/>
          <date variable="issued"><date-part name="year"/></date>
          <text variable="note"/>
        </group>
        <choose>
          <if variable="DOI"><text variable="DOI" prefix="https://doi.org/"/></if>
          <else><text variable="URL"/></else>
        </choose>
      </group>
    </layout>
  </bibliography>
</style>
```.text
// The list, under its own heading. Links show only the name of the site they go
// to. `group: none` starts every post's numbers at [1]; all posts are compiled
// together, so they would otherwise carry on from one post to the next.
#let references(bib) = {
  show link: it => {
    if type(it.dest) == str and it.body == [#it.dest] {
      link(it.dest, it.dest.split("/").at(2).trim("www.", at: start))
    } else { it }
  }
  bibliography(bytes(bib.text), title: "References", style: bytes(style), group: none)
}
