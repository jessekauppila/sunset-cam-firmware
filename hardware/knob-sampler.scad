// Knob sampler for the window mount's locking pin.
//
// The pin is pulled out of one hole and dropped into another, so the knob is
// judged by how it feels to pinch and pull, which a picture cannot show. This
// prints eight small knobs to handle side by side, and a gauge bar to find
// which hole size suits a Technic pin or a #10 bolt on this printer.
//
//   knobs   Four grip styles (diamond, straight, fluted, lobed), each with
//           straight sides and with a waist to pull against. Each has a
//           letter under it: A-D straight sides, E-H waisted.
//   suns    Two knobs shaped like the site's sun icon, where the rays are the
//           grip. I has a domed face with the icon's features as grooves,
//           shown by shadow, and its pin goes into a blind hole from below.
//           J keeps the open bolt pocket, so the bolt's head is the face.
//   gauge   A bar with seven holes, 4.6 to 5.2 mm. The holes run sideways, the
//           way the mount's pin holes print, and the bar is as thick as the
//           mount's roof. The number above each hole is its size in tenths.
//
// Each knob takes a #10 socket-head cap screw from the top: the thread cuts
// its own way through the bore and the head sits down inside the knob.
//
// Render:
//   openscad -o sampler.stl -D 'part="plate"' knob-sampler.scad
//   openscad -o knob.stl    -D 'part="knob"' -D 'style="fluted"' -D 'waist=true' knob-sampler.scad
//   openscad -o sun.stl     -D 'part="sun"' -D 'sun_face="smirk"' knob-sampler.scad
//   openscad -o gauge.stl   -D 'part="gauge"' knob-sampler.scad
// Everything prints as drawn, flat on the bed, without supports.
//
// Surface finish is a slicer setting, not part of the model. To compare
// finishes, print the plate again with 0.08 mm layers, or with fuzzy skin on
// the outer walls.

/* [What to show] */
part = "plate";          // [plate, knob, sun, sun_bolt, gauge]
style = "fluted";        // [diamond, straight, fluted, lobed]  (part = knob)
waist = true;            // part = knob: narrow in the middle to pull against

/* [Knob] */
knob_d = 16;             // across the widest part (about 3x a Technic pin)
knob_h = 9.5;
waist_in = 1.6;          // how much narrower the waist is, on the radius
foot_in = 0.8;           // waisted knobs: the foot is this much narrower than the rim
edge_round = 1.6;        // rounding of the top edge
foot_chamfer = 0.8;      // chamfer on the bed edge (a fillet there would need supports)

/* [Grip] */
ridges = 24;             // straight knurl: ridges around (about 2 mm apart)
ridge_depth = 0.7;
diamonds = 20;           // diamond knurl: points around (coarse, so they print)
diamond_depth = 0.9;
diamond_twist = 45;      // degrees each helix turns over the knob's height
flutes = 10;
flute_depth = 1.2;
lobes = 5;
lobe_depth = 2.0;

/* [Bolt: #10 socket-head cap screw] */
tap_d = 4.4;             // bore the #10 thread cuts into (thread is 4.8 across)
head_d = 8.6;            // pocket for the head (head is 7.9 across)
head_depth = 5.0;        // head is 4.8 tall, so it sits just below the top

/* [Sun knob] */
sun_d = 20;              // across the longest rays
sun_face = "icon";       // [icon, smirk, none]  icon: the site's own solemn face
smirk_tilt = 14;         // smirk: degrees the mouth is tipped, lifting one corner
dome_h = 2.2;            // how far the round face rises above the rays
groove = 0.6;            // depth of the face lines
tip_round = 0.5;         // rounding of the ray tips, for the fingers
pin_socket_d = 4.6;      // blind hole underneath for the pin (set from the gauge)
pin_socket_h = 7.5;      // reaches up into the dome

/* [Gauge] */
gauge_sizes = [4.6, 4.7, 4.8, 4.9, 5.0, 5.1, 5.2];
gauge_pitch = 9;
gauge_t = 10;            // hole length: the mount's roof thickness
gauge_h = 11;

/* [Layout] */
pitch = 24;              // knob spacing on the plate
label_size = 3;

$fn = 96;
eps = 0.01;
styles = ["diamond", "straight", "fluted", "lobed"];
R = knob_d / 2;

assert(R - waist_in - head_d / 2 >= 1.6, "the wall around the bolt head is too thin at the waist");
assert(knob_h - head_depth >= 3, "too little plastic under the bolt head");

// ---- side profile: [height, radius] from the bed up ----
function smooth(t) = (1 - cos(180 * t)) / 2;          // eases 0 -> 1
function side_r(z, w) =
    let (zt = knob_h - edge_round,
         r_foot = w ? R - foot_in : R,
         z_waist = 0.38 * zt,
         body = !w ? R
              : z < z_waist ? r_foot - (waist_in - foot_in) * smooth(z / z_waist)
              : R - waist_in * (1 - smooth((z - z_waist) / (0.8 * zt - z_waist))),
         body_c = (w && z >= 0.8 * zt) ? R : body)
    z < foot_chamfer ? body_c - (foot_chamfer - z)
    : z <= zt ? body_c
    : R - edge_round + sqrt(max(0, pow(edge_round, 2) - pow(z - zt, 2)));

// ---- grip: how far the surface sits below the full radius, 0..1, at angle a
// (degrees) and height z. Every style is a smooth wave, so nothing is sharp
// under the fingers and the whole knob is one clean skin.
function wave(n, a) = 0.5 - 0.5 * cos(n * a);          // 0 on a crest, 1 in a valley
function flute(a) = let (period = 360 / flutes, half = period * 0.36,
                         off = abs(((a % period) + period) % period - period / 2))
    off < half ? pow(cos(90 * off / half), 2) : 0;
function grip(s, a, z) =
    s == "straight" ? ridge_depth * wave(ridges, a)
    : s == "diamond" ? diamond_depth * max(wave(diamonds, a + diamond_twist * z / knob_h),
                                           wave(diamonds, a - diamond_twist * z / knob_h))
    : s == "fluted" ? flute_depth * flute(a)
    : lobe_depth * wave(lobes, a);

around = 360;            // points around the knob
layers = 76;             // layers up the knob

module knob_body(s, w) {
    pts = [for (j = [0:layers]) let (z = knob_h * j / layers, rz = max(side_r(z, w), R - edge_round))
               for (i = [0:around - 1]) let (a = 360 * i / around, r = rz - grip(s, a, z) * rz / R)
                   [r * cos(a), r * sin(a), z],
           [0, 0, 0], [0, 0, knob_h]];
    c0 = (layers + 1) * around; c1 = c0 + 1;
    function at(j, i) = j * around + i % around;
    faces = [for (j = [0:layers - 1]) for (i = [0:around - 1]) each
                 [[at(j, i), at(j + 1, i), at(j + 1, i + 1)], [at(j, i), at(j + 1, i + 1), at(j, i + 1)]],
             for (i = [0:around - 1]) [c0, at(0, i), at(0, i + 1)],
             for (i = [0:around - 1]) [c1, at(layers, i + 1), at(layers, i)]];
    polyhedron(pts, faces, convexity = 6);
}

module bolt_cut() {
    translate([0, 0, -1]) cylinder(d = tap_d, h = knob_h + 2, $fn = 32);
    translate([0, 0, knob_h - head_depth]) cylinder(d = head_d, h = head_depth + 1, $fn = 48);
    // ease the pocket's rim
    translate([0, 0, knob_h - 0.6]) cylinder(d1 = head_d, d2 = head_d + 1.4, h = 0.7, $fn = 48);
}

// Letter cut into the underside (it reads correctly looking at the bottom).
module letter_cut(t) {
    translate([0, (tap_d / 2 + R - 1.6) / 2, -eps]) linear_extrude(0.4) mirror([1, 0])
        text(t, size = label_size, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
}

module knob(s, w, t = "") {
    difference() {
        knob_body(s, w);
        bolt_cut();
        if (t != "") letter_cut(t);
    }
}

// ---- sun knob: the site icon's small variant (app/icon.svg in the web app),
// in icon units with the centre at 0,0 and y up ----
sun_rays = [[[-4.80, 17.35], [2.20, 31.42], [4.79, 17.35]], [[4.52, 17.42], [11.86, 23.14], [12.82, 12.62]], [[12.61, 12.82], [28.31, 13.8], [17.42, 4.52]], [[17.35, 4.80], [25.97, 1.30], [17.35, -4.79]], [[17.42, -4.52], [26.11, -17.61], [12.61, -12.82]], [[12.82, -12.61], [14.11, -21.84], [4.52, -17.42]], [[4.79, -17.35], [-2.19, -31.42], [-4.80, -17.35]], [[-4.52, -17.42], [-11.86, -23.14], [-12.82, -12.61]], [[-12.62, -12.82], [-28.31, -13.79], [-17.42, -4.52]], [[-17.35, -4.79], [-25.97, -1.29], [-17.35, 4.80]], [[-17.42, 4.52], [-26.11, 17.61], [-12.62, 12.82]], [[-12.82, 12.62], [-14.11, 21.84], [-4.52, 17.42]]];
sun_strokes = [[4.0, [[-15.0, 2.39], [-13.41, 3.48], [-11.84, 4.27], [-10.28, 4.73], [-8.75, 4.89], [-7.23, 4.73], [-5.73, 4.27], [-4.26, 3.48], [-2.80, 2.39], [-2.80, 2.39]]], [4.0, [[2.79, 2.39], [4.25, 3.48], [5.74, 4.27], [7.22, 4.73], [8.75, 4.89], [10.28, 4.73], [11.84, 4.27], [13.40, 3.48], [15.0, 2.39], [15.0, 2.39]]], [3.4, [[-7.39, -13.60], [-5.55, -12.68], [-3.69, -12.02], [-1.85, -11.63], [0.0, -11.5], [1.85, -11.63], [3.70, -12.03], [5.54, -12.68], [7.39, -13.60], [7.39, -13.60]]]];   // [width, points]: left eyelid, right eyelid, mouth
sun_k = sun_d / 63;      // icon units -> mm

module sun_plan() {
    offset(r = tip_round) offset(delta = -tip_round) union() {
        circle(r = 20.5 * sun_k);
        for (t = sun_rays) polygon([for (q = t) q * sun_k]);
    }
}
module sun_stroke(st) {
    for (i = [0:len(st[1]) - 2]) hull() {
        translate(st[1][i] * sun_k) circle(d = st[0] * sun_k, $fn = 16);
        translate(st[1][i + 1] * sun_k) circle(d = st[0] * sun_k, $fn = 16);
    }
}
module sun_face() {
    sun_stroke(sun_strokes[0]);
    sun_stroke(sun_strokes[1]);
    // "smirk" tips the icon's mouth so one corner lifts; "icon" leaves it level
    mouth_c = [0, -12.6] * sun_k;
    translate(mouth_c) rotate(sun_face == "smirk" ? smirk_tilt : 0) translate(-mouth_c) sun_stroke(sun_strokes[2]);
}

disc_r = 20.5 * sun_k;                   // the sun's round face
ray_h = knob_h - dome_h;                 // the rays stop here; the face domes above them
// The dome is a cap of a sphere sitting on the disc.
dome_R = (disc_r * disc_r + dome_h * dome_h) / (2 * dome_h);
module dome(lower = 0) {
    translate([0, 0, ray_h - lower]) intersection() {
        translate([0, 0, dome_h - dome_R]) sphere(r = dome_R, $fn = 128);
        cylinder(r = disc_r + 1, h = dome_h + 1);
    }
}
module sun_rays_body() {
    linear_extrude(foot_chamfer, scale = 1 / 0.93) scale(0.93) sun_plan();
    translate([0, 0, foot_chamfer - eps]) linear_extrude(ray_h - foot_chamfer - 0.8 + eps) sun_plan();
    translate([0, 0, ray_h - 0.8 - eps]) linear_extrude(0.8 + eps, scale = 0.94) sun_plan();
}

// Sun with a domed face. The face lines are grooves that follow the dome, and
// the pin pushes into a blind hole underneath that reaches up into the dome.
module sun_knob(t = "") {
    difference() {
        union() { sun_rays_body(); dome(); }
        if (sun_face != "none") difference() {
            translate([0, 0, ray_h - groove]) linear_extrude(dome_h + groove + 1) sun_face();
            dome(groove);
            translate([0, 0, -1]) cylinder(r = disc_r + 2, h = ray_h - groove + 1);
        }
        translate([0, 0, -eps]) cylinder(d = pin_socket_d, h = pin_socket_h, $fn = 32);
        if (t != "") translate([0, -1.2, 0]) letter_cut(t);
    }
}

// Sun rays around the open bolt pocket: the bolt's head is the sun's face.
module sun_bolt_knob(t = "") {
    difference() {
        union() {
            linear_extrude(foot_chamfer, scale = 1 / 0.93) scale(0.93) sun_plan();
            translate([0, 0, foot_chamfer - eps]) linear_extrude(knob_h - foot_chamfer - 0.8 + eps) sun_plan();
            translate([0, 0, knob_h - 0.8 - eps]) linear_extrude(0.8 + eps, scale = 0.94) sun_plan();
        }
        bolt_cut();
        if (t != "") translate([0, -1.2, 0]) letter_cut(t);
    }
}

// ---- hole gauge ----
gauge_l = len(gauge_sizes) * gauge_pitch + 3;
module gauge() {
    difference() {
        translate([0, -gauge_t / 2, 0]) cube([gauge_l, gauge_t, gauge_h]);
        for (i = [0:len(gauge_sizes) - 1]) {
            x = 1.5 + gauge_pitch * (i + 0.5);
            translate([x, 0, 4.2]) rotate([90, 0, 0]) cylinder(d = gauge_sizes[i], h = gauge_t + 2, center = true, $fn = 48);
            translate([x, 0, gauge_h - 0.5]) linear_extrude(0.6)
                text(str(round(gauge_sizes[i] * 10)), size = 3.4, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
        }
    }
}

module plate() {
    for (i = [0:3]) {
        translate([pitch * i, pitch, 0]) knob(styles[i], false, chr(65 + i));
        translate([pitch * i, 0, 0]) knob(styles[i], true, chr(69 + i));
    }
    translate([pitch * 4 + 3, pitch, 0]) sun_knob("I");
    translate([pitch * 4 + 3, 0, 0]) sun_bolt_knob("J");
    translate([pitch * 1.5 - gauge_l / 2, -pitch * 0.5 - gauge_t - 4, 0]) gauge();
}

echo(knob_d = knob_d, knob_h = knob_h, waist_d = 2 * (R - waist_in), under_head = knob_h - head_depth, gauge_l = gauge_l);

if (part == "plate") plate();
else if (part == "knob") knob(style, waist);
else if (part == "sun") sun_knob();
else if (part == "sun_bolt") sun_bolt_knob();
else if (part == "gauge") gauge();
