# Slanted math letters lean out of their own width: the top of an italic Y
# reaches over whatever follows it. Fonts list the room each letter needs on its
# right (the MATH table's italic correction). Typst's PDFs add it after every
# letter, but browsers don't, so Y] and Y' collided. Here it is made part of the
# letters' widths. Used by subset.py and math-font-data.py.
from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.ttLib import TTFont

# Italic, script, sans italic (and so on) letters and italic Greek. Not plain
# upright letters: they also spell words like "log", which must stay tight.
LETTERS = [*range(0x1D400, 0x1D7CC), *range(0x2100, 0x2150)]

def widened(path):
    # The font with those letters widened, and by how much for each glyph.
    font = TTFont(path)
    cmap, glyphs, hmtx = font.getBestCmap(), font.getGlyphSet(), font["hmtx"]
    names = {cmap[c] for c in LETTERS if c in cmap}
    # Their forms for sub- and superscripts too.
    gsub = font["GSUB"].table
    for i in {i for r in gsub.FeatureList.FeatureRecord if r.FeatureTag == "ssty" for i in r.Feature.LookupListIndex}:
        for table in gsub.LookupList.Lookup[i].SubTable:
            table = getattr(table, "ExtSubTable", table)
            forms = getattr(table, "alternates", None) or {a: [b] for a, b in table.mapping.items()}
            for name in names & set(forms): names |= set(forms[name])
    corrections, added = font["MATH"].table.MathGlyphInfo.MathItalicsCorrectionInfo, {}
    cff = font["CFF "].cff
    strings = cff[cff.fontNames[0]].CharStrings
    for name, value in zip(corrections.Coverage.glyphs, corrections.ItalicsCorrection):
        if name not in names or not value.Value: continue
        added[name] = value.Value
        width, bearing = hmtx[name]
        # The outline records the width as well.
        private = strings[name].private
        pen = T2CharStringPen(width + value.Value - private.nominalWidthX, glyphs)
        glyphs[name].draw(pen)
        strings[name] = pen.getCharString(private, strings[name].globalSubrs)
        hmtx[name] = (width + value.Value, bearing)
        value.Value = 0  # it's in the width now
    return font, added
