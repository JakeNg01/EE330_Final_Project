# -----------------------------------------------------------------------------
# innovus_pnr.tcl -- Cadence Innovus place & route of the synthesized core.
# Library: gpdk045 / gsclib045 (ISU lab install)
# Run:  make pnr   (after make syn). The Innovus window stays open at the end
#       so you can look at / screenshot the layout. Type  exit  to close it.
# -----------------------------------------------------------------------------
set DESIGN scorekeeper_top
set GSC    /remote/cadencelib/gpdk045/gsclib045_all_v4.7/gsclib045
set GDS_MAP /remote/cadencelib/gpdk045/gpdk045_v_6_0/soce/streamOut.map
set STD_GDS $GSC/gds/gsclib045.gds

set init_lef_file   [list $GSC/lef/gsclib045_tech.lef $GSC/lef/gsclib045_macro.lef]
set init_verilog    ../syn/${DESIGN}_syn.v
set init_top_cell   $DESIGN
set init_pwr_net    VDD
set init_gnd_net    VSS
set init_mmmc_file  ../../pnr/mmmc.tcl
init_design
setAnalysisMode -analysisType onChipVariation

# Core floorplan: aspect 1.0, 70% utilization, 10 um margin for the power ring
floorPlan -r 1.0 0.7 10 10 10 10

# Power: connect cell VDD/VSS pins, ring around the core, rails along rows
globalNetConnect VDD -type pgpin -pin VDD -inst *
globalNetConnect VSS -type pgpin -pin VSS -inst *
addRing -nets {VDD VSS} -type core_rings -follow core \
        -layer {top Metal5 bottom Metal5 left Metal6 right Metal6} \
        -width 2 -spacing 1 -offset 1
sroute -connect {corePin} -nets {VDD VSS}

# I/O pins around the core edge (wired to the pad frame later in Virtuoso)
editPin -side Left   -layer Metal3 -spreadType side -pin {clk rst_n btn_ball btn_strike btn_out btn_run_away}
editPin -side Bottom -layer Metal2 -spreadType side -pin {btn_run_home btn_inning btn_rst_count btn_rst_outs sw_view}
editPin -side Right  -layer Metal3 -spreadType side -pin {seg[0] seg[1] seg[2] seg[3] seg[4] seg[5] seg[6] dp}
editPin -side Top    -layer Metal2 -spreadType side -pin {dig[0] dig[1] dig[2] dig[3] ball_led[0] ball_led[1] ball_led[2] strike_led[0] strike_led[1] out_led[0] out_led[1] half_led}

place_design
setTieHiLoMode -cell {TIEHI TIELO} -maxFanout 8
addTieHiLo
ccopt_design
routeDesign
optDesign -postRoute

addFiller -cell {FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1} -prefix FILLER

# Checks -- both should report 0 violations
verify_drc         -report ${DESIGN}_drc.rpt
verifyConnectivity -report ${DESIGN}_conn.rpt

# Reports for the final report/presentation
report_area                > ${DESIGN}_area.rpt
report_timing              > ${DESIGN}_timing.rpt
report_power               > ${DESIGN}_power.rpt

# Outputs
saveDesign  ${DESIGN}.enc
saveNetlist ${DESIGN}_pnr.v
write_sdf   ${DESIGN}_pnr.sdf
streamOut   ${DESIGN}.gds -mapFile $GDS_MAP -merge $STD_GDS -units 1000
defOut -floorplan -netlist -routing ${DESIGN}.def

puts "\n==== Innovus done. Check ${DESIGN}_drc.rpt and ${DESIGN}_conn.rpt ===="
puts "==== Layout is shown in the window. Type 'exit' to quit. ====\n"
