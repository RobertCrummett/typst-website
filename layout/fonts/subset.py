# Makes this folder's .woff2 files from the full New Computer Modern fonts
# (https://ctan.org/pkg/newcomputermodern). To keep pages quick, each file has
# only some characters: the common ones in one file, and the rest of the text
# (Greek, Cyrillic, accented Latin) and math characters in *-more.woff2, which
# browsers fetch only for pages that use them. What browsers go by is written to
# font-ranges.typ. Characters in neither file show in the reader's own font.
# Needs fontTools and brotli:
#     python subset.py FOLDER_WITH_THE_OTF_FILES
import os, subprocess, sys, tempfile
from letter_widths import widened

os.chdir(os.path.dirname(os.path.abspath(__file__)))
src = sys.argv[1]

def chars(ranges):
    out = set()
    for r in ranges.split():
        a, _, b = r.partition("-")
        out |= set(range(int(a, 16), int(b or a, 16) + 1))
    return out

TEXT = "20-7E A0-FF 2000-200A 2010-2026 2030-203A 2044 20AC 2190-2193 2212"
TEXT_MORE = "100-17F 386-3CE 400-45F"
MATH = ("20-7E A0-B7 D7 2C6-2DD 391-3C9 2016 2026 2032-2034 2061-2064 20D7 2102 210E 2112 2115 "
        "2119-211A 211D 2124 2190-2194 21A6 21D2 21D4 2200-2213 2217-221E 2223-222E 223C 2248 "
        "2260-2261 2264-2265 226A-226B 2282-2287 2295 2297 22A5 22C5 22EE-22F1 2308-230B "
        "2320-2321 239B-23B9 23DC-23E1 "  # pieces of tall brackets, which browsers look up
        "27E8-27E9 2AEB FE00 1D434-1D467 1D49C 1D4A6 1D53C 1D540 1D6E2-1D71B")
MATH_ALL = ("20-7E A0-FF 2C6-2DD 300-338 370-3FF 2000-206F 20D0-20F0 2100-214F 2190-21FF 2200-22FF "
            "2308-230B 2320-2321 239B-23B9 23DC-23E1 25A0-25FF 27C0-27FF 2A00-2AFF FE00 1D400-1D7FF")

def subset(font, wanted, features, out):
    subprocess.run([sys.executable, "-m", "fontTools.subset", os.path.join(src, font + ".otf"),
                    "--unicodes=" + ",".join("%X" % c for c in sorted(wanted)),
                    "--layout-features=" + features, "--no-hinting", "--desubroutinize",
                    "--flavor=woff2", "--output-file=" + out + ".woff2"], check=True)

text, math = "kern,liga,mark,mkmk,ccmp,locl", "ssty,dtls,flac,ccmp,mark,mkmk,kern"
for f in ["NewCM10-Book", "NewCM10-BookItalic", "NewCM10-Bold", "NewCM10-BoldItalic", "NewCMMono10-Regular"]:
    subset(f, chars(TEXT), text, f)
for f in ["NewCM10-Book", "NewCM10-BookItalic"]:
    subset(f, chars(TEXT_MORE), text, f + "-more")
# The math font also gets wider slanted letters (letter_widths.py). Browsers keep
# fonts for a week, and pages rely on these widths, so if the widths ever change,
# change the name too (here, in fixes.typ and in the README).
with tempfile.TemporaryDirectory() as folder:
    spaced = os.path.join(folder, "spaced")
    widened(os.path.join(src, "NewCMMath-Book.otf"))[0].save(spaced + ".otf")
    subset(spaced, chars(MATH), math, "NewCMMath-Book-spaced")
    subset(spaced, chars(MATH_ALL) - chars(MATH), math, "NewCMMath-Book-spaced-more")

def css(wanted):
    runs = []
    for c in sorted(wanted):
        if runs and c == runs[-1][1] + 1: runs[-1][1] = c
        else: runs.append([c, c])
    return ", ".join("U+%X" % a if a == b else "U+%X-%X" % (a, b) for a, b in runs)

with open("font-ranges.typ", "w", newline="\n") as f:
    f.write("// Written by subset.py; do not edit by hand. The characters in each font file.\n"
            f'#let text-range = "{css(chars(TEXT))}"\n#let text-more-range = "{css(chars(TEXT_MORE))}"\n'
            f'#let math-range = "{css(chars(MATH))}"\n#let math-more-range = "{css(chars(MATH_ALL) - chars(MATH))}"\n')
