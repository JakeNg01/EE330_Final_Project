# EE330 Baseball Scorekeeper
RTL = rtl/clk_div.v rtl/debounce.v rtl/game_state.v rtl/led_array.v \
      rtl/seg7_decoder.v rtl/display_mux.v rtl/scorekeeper_top.v
TB  = tb/tb_scorekeeper.v

.PHONY: sim xsim syn pnr postsim clean

# Verilog models of the standard cells (from your class kit)
STDCELL_V ?= /remote/cadencelib/gpdk045/gsclib045_all_v4.7/gsclib045/verilog/slow_vdd1v0_basicCells.v

# Icarus Verilog (free; works on a laptop)
sim:
	mkdir -p build
	iverilog -g2005 -Wall -o build/tb.vvp $(RTL) $(TB)
	cd build && vvp tb.vvp

# Cadence Xcelium (lab machines)
xsim:
	mkdir -p build
	cd build && xrun -access +rwc -timescale 1ns/1ps $(addprefix ../,$(RTL)) ../$(TB)

# Cadence Genus synthesis
syn:
	mkdir -p build/syn
	cd build/syn && genus -files ../../syn/genus_syn.tcl -log genus

# Cadence Innovus place & route
pnr:
	mkdir -p build/pnr
	cd build/pnr && innovus -files ../../pnr/innovus_pnr.tcl -log innovus

# Post-layout gate-level sim with SDF delays (Xcelium)
postsim:
	cd build/pnr && xrun -access +rwc +define+POST_LAYOUT -timescale 1ns/1ps \
	    $(STDCELL_V) scorekeeper_top_pnr.v ../../$(TB)

clean:
	rm -rf build *.vcd
