# -----------------------------------------------------------------------------
# genus_syn.tcl -- Cadence Genus synthesis for scorekeeper_top
# Library: gpdk045 / gsclib045 (ISU lab install), slow corner 1.0 V
# Run:  make syn      (from the baseball_scorekeeper folder)
# -----------------------------------------------------------------------------
set DESIGN  scorekeeper_top
set RTL_DIR ../../rtl
set GSC     /remote/cadencelib/gpdk045/gsclib045_all_v4.7/gsclib045

set_db init_lib_search_path $GSC/timing
set_db init_hdl_search_path $RTL_DIR
set_db library slow_vdd1v0_basicCells.lib
source ../../syn/dont_use.tcl

read_hdl -v2001 {
    clk_div.v debounce.v game_state.v led_array.v
    seg7_decoder.v display_mux.v scorekeeper_top.v
}
elaborate $DESIGN
check_design -unresolved

read_sdc ../../syn/scorekeeper.sdc

set_db syn_generic_effort medium
set_db syn_map_effort     medium
set_db syn_opt_effort     medium

syn_generic
syn_map
syn_opt

report_area   > area.rpt
report_timing > timing.rpt
report_power  > power.rpt
report_gates  > gates.rpt

write_hdl > ${DESIGN}_syn.v
write_sdc > ${DESIGN}_syn.sdc
write_sdf -timescale ns > ${DESIGN}_syn.sdf
exit
