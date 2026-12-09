set fh [open $GSC/lef/gsclib045_macro.lef r]
set macro ""
set double_cells {}
while {[gets $fh line] >= 0} {
    if {[regexp {^\s*MACRO\s+(\S+)} $line -> m]} { set macro $m }
    if {[regexp {SITE\s+CoreSiteDouble} $line] && $macro ne ""} { lappend double_cells $macro }
}
close $fh
set n_dont 0
foreach c [get_db lib_cells] {
    set n [get_db $c .base_name]
    if {[string match "SDFF*" $n] || [string match "SEDFF*" $n] || [lsearch -exact $double_cells $n] >= 0} {
        set_db $c .dont_use true
        incr n_dont
    }
}
puts "==== dont_use set on $n_dont cells ===="
