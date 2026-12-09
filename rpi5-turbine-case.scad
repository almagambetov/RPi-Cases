// Raspberry Pi 5 / Armor Lite V5 enclosure. All dimensions are millimeters.
// x=0 is the microSD end. y=0 is the GPIO edge. z=0 is the base exterior.
// Select "base", "lid", or "assembly". The lid export is already face down.
part = "assembly";

$fn = 72;
eps = 0.02;
outside_min = [-2.55, -2.55];
outside_max = [87.65, 58.55];
inside_min = [-0.55, -0.55];
inside_max = [85.70, 56.55];
floor_height = 1.8;
edge_chamfer = 0.80;
standoff_height = 3;
standoff_od = 5.8;
screw_pilot = 2.20;
seam = 3.65;
roof = 25.50;
roof_inside = 22.85;
fan_xy = [27.55, 30.8];
fan_radius = 17.85;
rim_thickness = 0.94;
guide_height = 2.26;
guide_outer_inset = 1.24;
guide_inner_inset = 2.15;
snap_tip = 2.36;
end_opening_min = [17.6, 0.90];
end_opening_max = [44.9, 9.63];
end_opening_radius = 1.20;
mounts = [[3.5,3.5], [61.5,3.5], [3.5,52.5], [61.5,52.5]];

// Angle, edge center, tongue width, and clearance at each end of the beam.
// Keep each tongue on a solid wall segment clear of both connector banks.
clips = [[0,[14,outside_min.y],7,0.40], [0,[55,outside_min.y],7,0.40],
         [180,[68,outside_max.y],7,0.40],
         [-90,[outside_min.x,12],7,0.40]];
release_points = [[0,[35,outside_min.y]], [180,[79.5,outside_max.y]]];

module rounded_rect(lo, hi, r) {
    hull() for (x = [lo.x + r, hi.x - r], y = [lo.y + r, hi.y - r])
        translate([x, y]) circle(r=r, $fn=36);
}

module perimeter() {
    rounded_rect(outside_min, outside_max, 3.25);
}

module base_floor() {
    hull() {
        linear_extrude(height=eps)
            offset(delta=-edge_chamfer) perimeter();
        translate([0,0,edge_chamfer])
            linear_extrude(height=floor_height-edge_chamfer) perimeter();
    }
}

module lid_exterior() {
    hull() {
        translate([0,0,seam])
            linear_extrude(height=roof-seam-edge_chamfer) perimeter();
        translate([0,0,roof-eps])
            linear_extrude(height=eps)
                offset(delta=-edge_chamfer) perimeter();
    }
}

module cavity() {
    // The board corners clear the rounded intersections.
    rounded_rect(inside_min, inside_max, 1.15);
}

module at_clip(clip) {
    translate(clip[1]) rotate([0,0,clip[0]]) children();
}

// Extrude a 2D profile in local (inward, up) along the width of a clip.
module across_clip(width) {
    multmatrix([[0,0,1,-width/2], [1,0,0,0], [0,1,0,0], [0,0,0,1]])
        linear_extrude(height=width) children();
}

module receiver_trim(width) {
    translate([-width/2-0.62,0.55,floor_height])
        cube([width+1.24,2,seam-floor_height+eps]);
}

module latch_receiver(width) {
    // The lower ramp stays within 45 degrees for floor-down printing.
    // The upper ramp deflects the lid tongue inward as the lid seats.
    across_clip(width+1.48)
        polygon([[0,floor_height-eps], [0.61,floor_height-eps],
                 [0.61,2.44], [1.18,3.01], [1.18,3.12],
                 [0.65,seam], [0,seam]]);
}

module release_notch() {
    across_clip(8)
        polygon([[-eps,2.75],[0,2.75],[1.06,3.42],
                 [1.06,seam+eps],[-eps,seam+eps]]);
}

module base() {
    difference() {
        union() {
            base_floor();
            translate([0,0,floor_height-eps])
                linear_extrude(height=seam-floor_height+eps)
                    difference() {
                        perimeter();
                        offset(delta=-rim_thickness) perimeter();
                    }
            for (p=mounts) translate([p.x,p.y,floor_height-eps])
                cylinder(d=standoff_od,h=standoff_height+eps);
        }
        for (clip=clips) at_clip(clip) receiver_trim(clip[2]);
        for (point=release_points) at_clip(point) release_notch();
        for (p=mounts) translate([p.x,p.y,0.90])
            cylinder(d=screw_pilot,h=floor_height+standoff_height);
        sd_power_opening();
    }
    for (clip=clips) at_clip(clip) latch_receiver(clip[2]);
}

module lid_guide() {
    // The guide ring seats inside the outer rim and stops side-to-side motion.
    // The narrowed lead-in starts 1.39 mm below the seam.
    difference() {
        hull() {
            translate([0,0,guide_height]) linear_extrude(height=eps)
                offset(delta=-(guide_outer_inset+0.24)) perimeter();
            translate([0,0,guide_height+0.32]) linear_extrude(height=seam-guide_height-0.32+eps)
                offset(delta=-guide_outer_inset) perimeter();
        }
        translate([0,0,guide_height-eps])
            linear_extrude(height=seam-guide_height+3*eps)
                offset(delta=-guide_inner_inset) perimeter();
    }
}

module latch_tongue(width) {
    // Concealed beam with an outward-facing hook. It springs inward on entry
    // and returns under the base's ledge once the lid reaches the seam.
    across_clip(width)
        polygon([[1.35,12.85],[2.14,12.85],[2.14,2.00],[1.15,2.00],
                 [0.79,snap_tip],[1.35,2.92]]);
}

module clip_clearance(width, gap) {
    translate([-width/2-gap,0.86,guide_height-eps])
        cube([width+2*gap,1.62,12.60-guide_height+eps]);
}

module port_profile(center, width, ceiling, shoulder=0.9) {
    floor = 1.95;
    polygon([[center-width/2,floor], [center+width/2,floor],
             [center+width/2,ceiling-shoulder],
             [center+width/2-shoulder,ceiling],
             [center-width/2+shoulder,ceiling],
             [center-width/2,ceiling-shoulder]]);
}

module connector_side(center, width, ceiling, flare=1.7) {
    // Give the cable boot room where it meets the exterior, while
    // keeping the board-side opening close to the receptacle.
    hull() {
        translate([0,58.85,0]) rotate([90,0,0])
            linear_extrude(height=0.30)
                port_profile(center,width+flare,ceiling+0.65);
        translate([0,56.95,0]) rotate([90,0,0])
            linear_extrude(height=1.05)
                port_profile(center,width,ceiling);
    }
}

module usb_end_port(center, width, ceiling) {
    translate([85,0,0]) rotate([90,0,90])
        linear_extrude(height=3.1) port_profile(center,width,ceiling,0.80);
}

module gpio_opening() {
    translate([0,0,roof_inside-eps])
        linear_extrude(height=roof-roof_inside+2*eps)
            rounded_rect([6.3,0.65],[58.8,7.65],0.65);
}

module side_vent(x, y) {
    // A 2.2 mm capsule with semicircular ends and straight vertical sides.
    translate([x,y,0]) rotate([90,0,0])
        linear_extrude(height=3.25,center=true)
            hull() for (z = [9.55,16.70])
                translate([0,z]) circle(d=2.20,$fn=36);
}

module fan_opening() {
    translate([fan_xy.x,fan_xy.y,roof_inside-eps]) {
        cylinder(h=roof-roof_inside+2*eps,r=fan_radius);
        translate([0,0,1.15])
            cylinder(h=1.54,r1=fan_radius,r2=19.25);
    }
}

module sd_power_opening() {
    // Shared cut through both halves keeps the opening straight across the seam.
    translate([-4,0,0]) rotate([90,0,90])
        linear_extrude(height=5.55)
            rounded_rect(end_opening_min, end_opening_max, end_opening_radius);
}

module lid_shell() {
    difference() {
        union() {
            lid_exterior();
            lid_guide();
        }
        translate([0,0,seam-eps])
            linear_extrude(height=roof_inside-seam+eps) cavity();
        // Each connector bank opens to the lid seam as one cutout.
        connector_side(25.25,39.50,10.70,1.00);  // USB-C and two micro-HDMI ports
        usb_end_port(28.6125,54.325,22.40);    // USB and Ethernet
        sd_power_opening();
        gpio_opening();
        for (x=[24:4:44]) side_vent(x,-1.55);
        for (x=[64:4:80]) side_vent(x,-1.55);
        for (x=[54.7:3.5:61.7]) side_vent(x,57.55);
        for (x=[74,78]) side_vent(x,57.55);
        for (clip=clips) at_clip(clip) clip_clearance(clip[2],clip[3]);
        fan_opening();
    }
}

module lid() {
    union() {
        lid_shell();
        for (clip=clips) at_clip(clip) latch_tongue(clip[2]);
    }
}

if (part == "base") base();
if (part == "lid") translate([0,0,roof]) rotate([180,0,0]) lid();
if (part == "assembly") {
    color("dimgray") base();
    color("silver") lid();
}
