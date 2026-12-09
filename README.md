# EE330 Fall 2026 — Digital Baseball Scorekeeper

A synthesizable Verilog core for an umpire's scorekeeper. It tracks balls, strikes,
outs, runs for both teams, and the inning. It drives:

- a Vishay TDCx1050M/1060M 4-digit 7-segment display (multiplexed);
- 3 green ball LEDs, 2 red strike LEDs and 2 blue out LEDs;
- a top/bottom indicator LED.

## Directory layout
```
rtl/  clk_div.v        enable ticks for display scan + debounce (no derived clocks)
      debounce.v       2-FF sync -> N-sample debounce -> 1-clk press pulse
      game_state.v     count / out / inning / score logic (BCD scores)
      led_array.v      thermometer decode -> discrete LED arrays
      seg7_decoder.v   symbol -> {g..a} segments (0-9, blank, t, b, -)
      display_mux.v    4-digit time-multiplexing with blanking, polarity params
      scorekeeper_top.v core top (reset synchronizer + all blocks)
tb/   tb_scorekeeper.v self-checking testbench (RTL and post-layout modes)
syn/  genus_syn.tcl, scorekeeper.sdc
pnr/  innovus_pnr.tcl
```

## Block diagram
```
 btn_* ─► debounce ×8 ─► event pulses ─► game_state ─┬─► led_array ─► LEDs (8)
 sw_view ► debounce ─────────── view ───────────┐    │
 clk ─► clk_div ─┬─ db_tick ─► (debouncers)     ▼    ▼
                 └─ scan_tick ─────────────► display_mux ─► seg[6:0], dp, dig[3:0]
```

## Game rules implemented
| Button        | Effect |
|---------------|--------|
| `btn_ball`    | Balls 0→3. Ball 4 is a walk and clears the count. |
| `btn_strike`  | Strikes 0→2. Strike 3 adds an out. |
| `btn_out`     | Adds an out and clears the count. Out 3 clears everything and switches top/bottom. Bottom → Top also adds 1 to the inning. |
| `btn_run_away`/`btn_run_home` | Score +1 (BCD, stops at 99). |
| `btn_inning`  | Manually advances to the next half-inning. |
| `btn_rst_count` | Clears balls and strikes. |
| `btn_rst_outs`  | Clears outs. |
| `rst_n`       | New game: 0-0, top of the 1st. |
| `sw_view` (toggle) | 0 = `AA.HH` scores, 1 = `t-NN` / `b-NN` inning. |

Runs are entered manually; the walk logic does not force in runs with the bases loaded.

## Configuration parameters (`scorekeeper_top`)
| Param | Default | Meaning |
|-------|---------|---------|
| `SCAN_BITS` | 5 | 32.768 kHz/32 = 1024 Hz scan, so each digit refreshes at 256 Hz |
| `DB_BITS` | 7 | 256 Hz debounce sampling |
| `N_SAMPLES` | 4 | ~16 ms of stable input required |
| `BTN_ACT_LOW` | 0 | 1 if the buttons pull the pin to GND (with a pull-up) |
| `LED_ACT_LOW` | 0 | 1 if the pads sink LED current |
| `COMMON_ANODE` | 1 | 1 = TDCx1050M, 0 = TDCx1060M. **Verify against the datasheet.** |
| `DIG_INVERT` | 0 | Set to 1 if external digit transistors invert the digit signal |

## Pin count
11 inputs + 20 outputs + VDD + GND = **33 pads**. Check this against the TA's pad frame.

## Running
```
make sim     # Icarus Verilog: prints pass/FAIL lines, then "ALL TESTS PASSED"
make xsim    # Xcelium on the lab machines
make syn     # Genus (edit the lib paths in syn/genus_syn.tcl first)
make pnr     # Innovus (edit the LEF/lib paths in pnr/innovus_pnr.tcl)
```
For post-layout simulation, compile the Innovus netlist plus the standard-cell
Verilog models instead of `rtl/`, annotate the SDF, and add `+define+POST_LAYOUT`.
The testbench then uses full-length button presses and checks only the pins.

## Still to do
- Size the digit drivers. Each common pin can carry 7 segments plus DP, roughly
  8 × 10–20 mA. Either size the output pad drivers or use external transistors,
  and document the calculation.
- Choose LED part numbers and current-limiting resistors: R = (VDD − Vf) / I_LED.
- Insert the core into the pad frame in Virtuoso, then run DRC/LVS and post-layout simulation.
