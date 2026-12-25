#let meta = (
  title: "Rotated Coordinate Reference Systems",
  date: "07-17-26",
  summary: "How to create rotated coordinate reference systems in PROJ or WKT formats.",
)

#import "../layout/page.typ": hr, references

Prospect scale surveys are laid out relative to geology, not geography. Most
survey grids end up rotated with respect to true north. Processing is easier in
a survey-aligned frame. However, documentation is sometimes cryptic and the
problems associated with working in oblique reference frames can appear opaque.

This post details what I know about rotated coordinate reference systems (CRS),
and how to work with them effectively. The standard CRS is the Hotine Oblique
Mercator projection (#link("https://epsg.io/9815-method")[EPSG 9815, "variant
B"]). It is a conformal projection with two angles: one that rotates the
projection and one that rotates the grid. This post explains the two angles,
shows how to create the CRS with standard tools (PROJ), and lists the traps I
have fallen for.

#hr

= A Tale of Two Angles

Hotine first projects the ellipsoid onto a cylinder that touches the earth
along a great-circle-like _initial line_. The initial line passes through the
projection center $(phi_c, lambda_c)$ with azimuth $alpha_c$. Scale is true
along this line. The projection first produces skew coordinates $(u, v)$, with
$u$ along the initial line and $v$ positive 90° clockwise from it. These are
then _rectified_ into eastings and northings by a plane rotation through
$gamma_c$ @iogp:

$
E &= v cos gamma_c + u sin gamma_c + E_c \
N &= u cos gamma_c - v sin gamma_c + N_c
$

So $alpha_c$ and $gamma_c$ do totally different jobs. `+alpha` ($alpha_c$,
azimuth of initial line) is a projection choice. It sets where the scale is
true, so it controls distortion. On the other hand, `+gamma` ($gamma_c$, the
angle from rectified to skew grid) is a grid choice. It rotates the final $(E,
N)$ axes in the plane and has no effect on distortion.

Let $gamma_c = 0$ gives $N = u$, and grid north lies along the initial line.
Let $gamma_c = alpha_c$, and grid north rotates back to true north at the
projection center @iogp. Default behavior in PROJ is to let an omitted `+gamma`
argument be equal to the specified `+alpha` argument @omerc.

In general, grid north at the center of the projection has azimuth $theta$,

$ theta = alpha_c - gamma_c. $

In practice, choose $theta$ to be the survey grid orientation, and $alpha_c$ to
minimize distortion.

= Selecting $alpha$

For prospect scale work the choice hardly matters. With `+k=1` and the center
on the survey, the point scale factor 50 km off the initial line is about
$1 + d^2 slash 2R^2 approx 1.00003$, or 30 ppm. That is 3 mm across a 100 m
cell, _in the worst case_.

$alpha_c$ starts to matter when the survey is long and narrow, such as a
regional strip or a corridor several hundred kilometers long. In that case run
the initial line down the long axis. Hotine's construction itself starts to
break down several hundred kilometres from the center along the initial line
@iogp. Beyond that, use a different projection or several blocks.

Setting $alpha_c = 0$ makes the initial line a meridian, the projection is
equivalent to a transverse Mercator. So `+alpha=0 +gamma=-theta` is effectively
"transverse Mercator centered on the survey, rotated by $theta$". Easy to
explain to colleagues.

= Traps

Keep $alpha$ in $[-90°, 90°]$. The formulas use $gamma_0 = arcsin(sin alpha_c
slash D)$ @iogp. Because arcsin only returns values in $[-90°, 90°]$, an
azimuth outside that range is folded back into it. In my tests, `+alpha=120`
gave exactly the same projection as `+alpha=60`, with true scale along the 60°
line rather than the 120° line. PROJ gave no warning. A line has two azimuths,
so use the equivalent value $alpha - 180°$: here, `+alpha=-60`.

You might try to imitate UTM by placing the center at the zone's origin
(latitude 0, central meridian, `+alpha=0`, `+k=0.9996`) and then rotating.
Because Hotine passes through an intermediate sphere fitted at the center, this
only matches UTM near the equator. Specify `+lat_0` and `+lonc` in the middle
of the grid.

`+no_rot` means "no rectification", not "no rotation" @omerc. It
returns the raw $(u, v)$ skew coordinates. You only need it if you know that
you need it.

`+no_off` switches to variant A @omerc. In variant A the false easting and
northing are given at the natural origin, where the initial line crosses the
equator of the intermediate sphere. That point can be thousands of kilometers
away. Variant B, the default, puts $(E_c, N_c)$ at the projection center.
I think variant B is usually more useful for local CRS work.

`+k=1` makes distances true at the center. A UTM grid is not true scale. If the
rotated coordinates must match an existing UTM dataset in scale, set `+k` to
UTM's point scale factor at the center. The scale facotr for an existing
CRS can be read from `proj -V` (see below).

#hr

= Example: PROJ Definition

I use PROJ command-line tools (`cs2cs`, `projinfo`, `proj`, `geod`) and GDAL.

Here is a hypothetical grid in UTM zone 11N,
#link("https://epsg.io/32611")[EPSG:32611]), centerd at 563,550 E, 4,483,525 N.
It is a hypothetical airborne survey, with flight traverses oriented at at 120°
and 30° with respect to true north. 

=== 1. Compute the Center of the New CRS

```sh
echo "563550.68 4483524.87" | cs2cs -d 6 EPSG:32611 EPSG:4326
# 40.500000  -116.250000   (lat lon!)
```

=== 2. Writing the PROJ String

I choose $theta = 30°$, to align with the flight lines, and we will use the
transverse Mercator form of the oblique Mercator (that means $alpha_c = 0$, so
$gamma_c = -30°$). This leads to

```sh
OMERC="+proj=omerc +lat_0=40.5 +lonc=-116.25 +alpha=0 +gamma=-30 +k=1 +x_0=500000 +y_0=1000000 +datum=WGS84 +units=m +no_defs +type=crs"
```

I choose to use a false origin at the center that keeps every coordinate
positive and cannot be mistaken for UTM, specified by `x_0` and `y_0`.

=== 3. Sanity Check

Use `geod` to step 20 kilometers from the center along the flight-line and
tie-line azimuths, then project those points. A flight-line step should change
only $x$, and a tie-line step only $y$.

```sh
printf "40.5 -116.25 120 20000\n40.5 -116.25 30 20000\n" \
  | geod +ellps=WGS84 -f %.8f | awk '{print $2, $1}'     \
  | cs2cs -d 2 +proj=longlat +datum=WGS84 +to $OMERC
# 520000.02  999999.99    <- along flight lines: x only
# 499999.99  1020000.01   <- along tie lines:    y only
```

I swap the order of longitude and latitude with `awk`. `$OMERC` is left
unquoted on purpose: with `+to`, each `+` parameter has to be a separate
argument.

`proj -V` reports the scale factor and convergence at any point:

```sh
echo "-116.0 40.7" | proj -V $OMERC
# ...
# Meridian scale (h) : 1.00000549
# Convergence : 30d9'46.891" [ 30.16302521 ]
```

=== 4. Export WKT

Most GIS software today accepts WKT CRS definitions. Ask `projinfo` for WKT2
for QGIS and GDAL, and for ESRI WKT1 if you need a shapefile `.prj` that ArcGIS
reads:

```sh
projinfo -q -o WKT2_2019 "$OMERC" > survey.wkt
projinfo -q -o WKT1_ESRI "$OMERC" > survey.prj
```

The WKT2 output names the method and both angles explicitly:

```text
METHOD["Hotine Oblique Mercator (variant B)", ID["EPSG",9815]],
PARAMETER["Latitude of projection center",40.5, ...],
PARAMETER["Longitude of projection center",-116.25, ...],
PARAMETER["Azimuth of initial line",0, ...],
PARAMETER["Angle from Rectified to Skew Grid",-30, ...],
PARAMETER["Scale factor on initial line",1, ...],
PARAMETER["Easting at projection center",500000, ...],
PARAMETER["Northing at projection center",1000000, ...]
```

ESRI calls the same thing `Rectified_Skew_Orthomorphic_Center` and calls
$gamma_c$ `XY_Plane_Rotation`:

```text
PROJECTION["Rectified_Skew_Orthomorphic_Center"],
PARAMETER["False_Easting",500000.0],PARAMETER["False_Northing",1000000.0],
PARAMETER["Scale_Factor",1.0],PARAMETER["Azimuth",0.0],
PARAMETER["Longitude_Of_Center",-116.25],PARAMETER["Latitude_Of_Center",40.5],
PARAMETER["XY_Plane_Rotation",-30.0]
```

=== 5. Project Real Data

```sh
# point / line data (x y z), from UTM
cs2cs -d 2 EPSG:32611 "$(cat survey.wkt)" < lines_utm.xyz > lines_rot.xyz

# vectors
ogr2ogr -t_srs survey.wkt outline_rot.shp outline_utm.shp

# rasters
gdalwarp -t_srs survey.wkt -tr 100 100 -r bilinear tmi_utm.tif tmi_rot.tif
```

`cs2cs` accepts a WKT string but not a file name, hence the `"$(cat
survey.wkt)"` @cs2cs.

== 6. Register in QGIS

This comment is likely to depreciate quickly as QGIS updates. This comment
is for QGIS 3 and early QGIS 4. 

Open _Settings › Custom Projections_, choose WKT as the format, paste the
contents of `survey.wkt`, and click _Validate_. QGIS recommends storing
custom definitions as WKT rather than PROJ strings @qgis. The CRS is saved
in your QGIS user database, not in the project, so send the `.wkt` file
along with the data when you share it. Restart QGIS to use the new CRS.

#hr

= Miscellaneous Remarks

Magnetic declination is measured from true north. Reduction to the pole and
other inclination/declination-dependent filters need the declination relative
to grid north,

$ D_"grid" = D_"true" - c, $

where $c$ is the convergence (the azimuth of grid north) reported by `proj -V`.
In a grid rotated by $theta$, $c approx theta$ at the center, so a true
declination of $+11°$ becomes a grid declination of $11° - 30° = -19°$.
Inclination does not change. UTM has convergence too, so the same correction
applies.

Survey reports often give flight-line directions in UTM grid azimuth, not true
azimuth. At 0.49° convergence, a line at 120° grid is at about 120.5° true. Over
a 20 kilometers line the difference is about 170 m sideways. Beware!

Running `gdalwarp` on an existing UTM grid interpolates it a second time and
smooths short wavelengths. Where you can, transform the located line data (step
5) and grid it directly in the rotated CRS. Maybe that is too obvious to write on
a post like this, but whatever. I have done this wrong before.

#hr

#references(```bib
@techreport{iogp,
  author = {{IOGP}},
  title = {Geomatics Guidance Note 7, part 2: Coordinate Conversions and Transformations including Formulas},
  note = {Publication 373-7-2, §3.2.4 Oblique Mercator},
  url = {https://www.iogp.org/bookstore/product/coordinate-conversions-and-transformation-including-formulas/},
}
@online{omerc,
  author = {{PROJ documentation}},
  title = {Oblique Mercator},
  url = {https://proj.org/en/stable/operations/projections/omerc.html},
}
@online{cs2cs,
  author = {{PROJ documentation}},
  title = {cs2cs},
  url = {https://proj.org/en/stable/apps/cs2cs.html},
}
@online{qgis,
  author = {{QGIS documentation}},
  title = {Working with Projections},
  url = {https://docs.qgis.org/latest/en/docs/user_manual/working_with_projections/working_with_projections.html},
}
```)
