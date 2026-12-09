# -----------------------------------------------------------------------------
# DE2-115 pin assignments for de2115_top
# In Quartus: Tools > Tcl Scripts... > select this file > Run
#
# !! Written from memory of the Terasic DE2-115 pin table. Before programming,
# !! cross-check against the official DE2_115.qsf / DE2-115 User Manual
# !! (Terasic System CD). Port names follow Terasic's conventions, so importing
# !! the official .qsf (Assignments > Import Assignments) also works.
# -----------------------------------------------------------------------------
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY de2115_top
set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to *

set_location_assignment PIN_Y2  -to CLOCK_50

set_location_assignment PIN_M23 -to KEY[0]
set_location_assignment PIN_M21 -to KEY[1]
set_location_assignment PIN_N21 -to KEY[2]
set_location_assignment PIN_R24 -to KEY[3]

set sw_pins {AB28 AC28 AC27 AD27 AB27 AC26 AD26 AB26 AC25 AB25 AC24 AB24 AB23 AA24 AA23 AA22 Y24 Y23}
for {set i 0} {$i < 18} {incr i} {
    set_location_assignment PIN_[lindex $sw_pins $i] -to SW\[$i\]
}

set ledr_pins {G19 F19 E19 F21 F18 E18 J19 H19 J17 G17 J15 H16 J16 H17 F15 G15 G16 H15}
for {set i 0} {$i < 18} {incr i} {
    set_location_assignment PIN_[lindex $ledr_pins $i] -to LEDR\[$i\]
}

set ledg_pins {E21 E22 E25 E24 H21 G20 G22 G21 F17}
for {set i 0} {$i < 9} {incr i} {
    set_location_assignment PIN_[lindex $ledg_pins $i] -to LEDG\[$i\]
}

set hex_pins {
    HEX0 {G18 F22 E17 L26 L25 J22 H22}
    HEX1 {M24 Y22 W21 W22 W25 U23 U24}
    HEX2 {AA25 AA26 Y25 W26 Y26 W27 W28}
    HEX3 {V21 U21 AB20 AA21 AD24 AF23 Y19}
    HEX4 {AB19 AA19 AG21 AH21 AE19 AF19 AE18}
    HEX5 {AD18 AC18 AB18 AH19 AG19 AF18 AH18}
    HEX6 {AA17 AB16 AA16 AB17 AB15 AA15 AC17}
    HEX7 {AD17 AE17 AG17 AH17 AF17 AG18 AA14}
}
foreach {name pins} $hex_pins {
    for {set i 0} {$i < 7} {incr i} {
        set_location_assignment PIN_[lindex $pins $i] -to ${name}\[$i\]
    }
}

export_assignments
