/*
Echo 2nd Gen (full-size, 2017, codename "radar") 3-pin USB pogo jig
for flashing LibreEcho onto several units in a row.

Built on the contact geometry measured by the LibreEcho project
(tools/libreecho-echo-gen2-pogo-plug-v6.zip, aslater3/LibreEcho):
  - 2 x 3 gold contacts on a 3.0 mm pitch, under the outer cover on the base
  - OUTER row (nearer the rim) = USB:  TP15 D+, TP14 D-, TP13 GND
  - INNER row (TP17/TP19/TP22) is NOT used; one of them is reported to be 15 V.
    This jig has NO bores over the inner row: it physically cannot touch it.

Additions over the upstream hand plug, for repeated flashing:
  - 3 pins only, permanently wired; solder cavity you fill with hot glue
  - cable channel + zip-tie anchor (strain relief, cable never pulls the pins)
  - strap tunnel for a 20 mm velcro strap / rubber band so the jig holds
    itself down hands-free (LibreEcho: "must stay on the contacts without
    being held")
  - keyed hook arm (same position as upstream v6): reversed, the lip lands on
    the base and the pins can't reach the contacts
  - tall stiff rib instead of a thin arm, so it prints without supports

Axes (looking at the Echo's underside, i.e. at the wiring side of the jig):
  +y -> centre of the Echo, -y -> rim.  z = 0 is the contact face of the insert.
  Outer row y = -1.5:  x = -3 TP15 (D+),  x = 0 TP14 (D-),  x = +3 TP13 (GND)
  The hook leaves on the GND end. Pin order is from LibreEcho's board photo and
  is NOT yet measured by them: check GND with a multimeter before first use.

Render:
  openscad -D 'part="print"' -D 'pin_bore_d=1.0' -o jig_bore1p00.stl echo_gen2_3pin_jig.scad
  part = "jig" (as used), "print" (flipped, roof on the bed, no supports), "preview"
*/

$fn = 64;
part = "jig";

// ---------- insert (LibreEcho v6 measured values) ----------
lid_l = 10.0;  lid_w = 7.6;  lid_r = 2.0;  lid_t = 2.0;
body_l = 8.8;  body_w = 6.0; body_r = 1.8;
insert_depth = 5.0;
lead_in_depth = 0.60;
lead_l = 8.15; lead_w = 5.35; lead_r = 1.50;
ridge_l = 9.9; ridge_w = 7.1; ridge_h = 0.56;     // v6 snug-in-PLA values
ridge_z = [1.10, 2.20, 3.30, 4.35];

// ---------- pins ----------
pitch = 3.0;
usb_row_y = -pitch/2;
pin_x = [-pitch, 0, pitch];          // D+, D-, GND
pin_bore_d = 1.0;     // 1.0 mm for a ~0.66-0.68 mm barrel (P50 class). Print
                      // LibreEcho's bore coupon first if unsure.
mouth_extra = 0.6;  mouth_depth = 0.7;

// ---------- head / tower ----------
tower_x = 24;          // wide enough for the strap tunnel
tower_y0 = -6;  tower_y1 = 9;
tower_z0 = insert_depth + lid_t;       // 7
cavity = [11, 8];      // solder cavity footprint (x, y), around the pin row
cavity_y0 = -5.5;
cavity_top = 15.1;     // opens into the strap tunnel: solder + hot-glue access from above
cable_d = 4.6;         // USB cable outer diameter + clearance
cable_z = 10.2;
strap_w = 21;  strap_h = 3.6;          // 20 mm velcro strap
strap_floor = 15.0;
roof_t = 2.0;
tower_top = strap_floor + strap_h + roof_t;   // 20.6

// ---------- key hook (LibreEcho v6 measured / fitted values) ----------
hook_dir = 330;        // deg, anticlockwise from +x (toward GND end / rim)
hook_rim_gap = 14.7;   // jig centre -> outside of rim
plate_r = 40.0;        // base plate radius (lip curvature)
hook_clear = 1.0;
lip_t = 3.0;  lip_w = 10.0;
hook_drop = 12.0;      // lip end below lid underside
rib_t = 3.2;
rib_floor = insert_depth + 0.2;   // rib stays 0.2 mm above the Echo's base

module rr2d(l, w, r) offset(r=r) square([l-2*r, w-2*r], center=true);
module rrp(l, w, r, h, z=0) translate([0,0,z]) linear_extrude(h) rr2d(l,w,r);
module slab(l, w, r, z) translate([0,0,z]) linear_extrude(0.01) rr2d(l,w,r);

module insert() {
    hull() { slab(lead_l,lead_w,lead_r,0); slab(body_l,body_w,body_r,lead_in_depth); }
    rrp(body_l, body_w, body_r, insert_depth-lead_in_depth, lead_in_depth);
    // diamond-profile retention ridges (print without supports either way up)
    for (z = ridge_z) hull() {
        slab(body_l, body_w, body_r, z-ridge_h/2);
        slab(ridge_l, ridge_w, body_r+0.3, z);
        slab(body_l, body_w, body_r, z+ridge_h/2);
    }
    rrp(lid_l, lid_w, lid_r, lid_t, insert_depth);
}

module tower() {
    translate([-tower_x/2, tower_y0, tower_z0])
        cube([tower_x, tower_y1-tower_y0, tower_top-tower_z0]);
}

module hook() {
    // radial rib from the jig centre to past the rim
    reach = hook_rim_gap + hook_clear + lip_t;
    rotate(hook_dir) translate([0, -rib_t/2, rib_floor])
        cube([reach, rib_t, tower_top-rib_floor]);
    // lip: a piece of ring that drops over the rim
    lip_z0 = insert_depth - hook_drop;
    translate([0,0,lip_z0]) linear_extrude(tower_top-lip_z0)
        rotate(hook_dir) intersection() {
            translate([hook_rim_gap-plate_r, 0]) difference() {
                circle(r=plate_r+hook_clear+lip_t, $fn=360);
                circle(r=plate_r+hook_clear, $fn=360);
            }
            translate([hook_rim_gap, -lip_w/2]) square([hook_clear+lip_t+1, lip_w]);
        }
}

module zip_anchor() {   // tab on the cable side with a slot for a 2.5 mm zip tie
    difference() {
        translate([-6, tower_y1-0.01, tower_z0]) cube([12, 6, 7]);
        translate([-1.6, tower_y1+1.8, tower_z0-1]) cube([3.2, 2.6, 9]);   // tie slot
        translate([0, tower_y1-1, cable_z]) rotate([-90,0,0]) cylinder(h=10, d=cable_d);
    }
}

module cuts() {
    // pin bores (USB row only) with a flared mouth at the contact face
    for (x = pin_x) translate([x, usb_row_y, 0]) {
        translate([0,0,-1]) cylinder(h=tower_z0+2, d=pin_bore_d);
        translate([0,0,-0.01]) cylinder(h=mouth_depth, d1=pin_bore_d+mouth_extra, d2=pin_bore_d);
    }
    // solder cavity above the pins
    translate([-cavity[0]/2, cavity_y0, tower_z0]) cube([cavity[0], cavity[1], cavity_top-tower_z0]);
    // cable channel from the cavity out toward the Echo's centre (+y)
    translate([0, cavity_y0+cavity[1]-1, cable_z]) rotate([-90,0,0])
        cylinder(h=tower_y1-cavity_y0+10, d=cable_d);
    // strap tunnel, running radially (y) across the jig
    translate([-strap_w/2, tower_y0-1, strap_floor])
        cube([strap_w, tower_y1-tower_y0+2, strap_h]);
    // engraved pin labels on the roof (readable from the wiring side)
    for (i = [0:2]) translate([pin_x[i]*2.2, -3.2, tower_top-0.5])
        linear_extrude(1) text(["D+","D-","GND"][i], size=2.4, halign="center",
                               valign="center", font="Liberation Sans:style=Bold");
    // "rim" arrow on the roof: points to the rim side
    translate([0, 3.5, tower_top-0.5]) linear_extrude(1)
        polygon([[-2.2,0],[2.2,0],[0,-3]]);
}

module jig() {
    difference() {
        union() { insert(); tower(); hook(); zip_anchor(); }
        cuts();
    }
}

module pogo(x, y) color([0.8,0.6,0.15]) {
    translate([x,y,-2]) cylinder(h=9.5, d=0.68);
    translate([x,y,-2]) sphere(d=0.72);
    translate([x,y,7.4]) cylinder(h=5, d=0.5);
}

if (part == "jig") jig();
else if (part == "print") translate([0,0,tower_top]) rotate([180,0,0]) jig();
else if (part == "preview") {
    color([0.15,0.4,0.6]) jig();
    for (x = pin_x) pogo(x, usb_row_y);
}
