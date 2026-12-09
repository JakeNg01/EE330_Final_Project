# Timing setup for Innovus (gsclib045 slow corner)
create_library_set -name libs \
    -timing /remote/cadencelib/gpdk045/gsclib045_all_v4.7/gsclib045/timing/slow_vdd1v0_basicCells.lib
create_rc_corner       -name rc
create_delay_corner    -name dc -library_set libs -rc_corner rc
create_constraint_mode -name cm -sdc_files ../syn/scorekeeper_top_syn.sdc
create_analysis_view   -name av -constraint_mode cm -delay_corner dc
set_analysis_view -setup av -hold av
