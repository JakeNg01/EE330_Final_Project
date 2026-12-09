// -----------------------------------------------------------------------------
// de2115_top.v -- FPGA test wrapper for the Baseball Scorekeeper on a
// Terasic DE2-115 (Cyclone IV E EP4CE115F29C7).
//
// The chip RTL in ../rtl is used UNCHANGED; this file only adapts it to the
// board. Do NOT include this file in the Genus/Innovus flow.
//
// Board controls
//   KEY[3]  ball          KEY[2]  strike        KEY[1]  out
//   KEY[0]  run (credited to the team at bat: away in top, home in bottom)
//   SW[0]   view          (down = scores AA.HH, up = inning t-NN / b-NN)
//   SW[1]   advance half-inning    } flip UP to trigger, then back down
//   SW[2]   reset count (balls/strikes)
//   SW[3]   reset outs
//   SW[17]  new-game reset (UP = hold in reset)
//
// Board indicators
//   HEX3 HEX2 HEX1 HEX0  = display digits 0..3 (left to right)
//   LEDG[2:0] balls      LEDR[1:0] strikes      LEDR[5:4] outs
//   LEDG[8]   bottom of inning
//
// The DE2-115 HEX displays are NOT multiplexed (each digit has its own 7 pins,
// active-low). The wrapper captures the core's multiplexed seg[] bus whenever a
// digit enable is active and holds it on that digit's HEX display. This still
// exercises the real scan/decode logic of display_mux.
// -----------------------------------------------------------------------------
module de2115_top (
    input  wire        CLOCK_50,
    input  wire [3:0]  KEY,        // active-low push buttons (board-debounced)
    input  wire [17:0] SW,         // slide switches, up = 1
    output wire [17:0] LEDR,
    output wire [8:0]  LEDG,
    output wire [6:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, HEX6, HEX7
);
    // Buttons into the core are active-high (BTN_ACT_LOW = 0)
    wire k_ball   = ~KEY[3];
    wire k_strike = ~KEY[2];
    wire k_out    = ~KEY[1];
    wire k_run    = ~KEY[0];

    wire [6:0] seg;
    wire       dp;
    wire [3:0] dig;
    wire [2:0] ball_led;
    wire [1:0] strike_led, out_led;
    wire       half_led;            // 1 = bottom (home at bat)

    // Run button goes to whichever team is batting
    wire run_away = k_run & ~half_led;
    wire run_home = k_run &  half_led;

    scorekeeper_top #(
        .SCAN_BITS   (16),   // 50 MHz / 65536  = 763 Hz scan
        .DB_BITS     (18),   // 50 MHz / 262144 = 191 Hz sample -> ~21 ms debounce
        .N_SAMPLES   (4),
        .BTN_ACT_LOW (0),
        .LED_ACT_LOW (0),    // DE2-115 LEDs are active-high
        .COMMON_ANODE(1),    // seg active-low  == DE2-115 HEX polarity
        .DIG_INVERT  (0)     // dig active-high
    ) u_core (
        .clk          (CLOCK_50),
        .rst_n        (~SW[17]),
        .btn_ball     (k_ball),
        .btn_strike   (k_strike),
        .btn_out      (k_out),
        .btn_run_away (run_away),
        .btn_run_home (run_home),
        .btn_inning   (SW[1]),
        .btn_rst_count(SW[2]),
        .btn_rst_outs (SW[3]),
        .sw_view      (SW[0]),
        .seg(seg), .dp(dp), .dig(dig),
        .ball_led(ball_led), .strike_led(strike_led), .out_led(out_led),
        .half_led(half_led)
    );

    // ---- de-multiplex the scanned display onto 4 static HEX digits --------
    // seg is active-low {g,f,e,d,c,b,a}; DE2-115 HEXn[6:0] is also {g..a}
    reg [6:0] hex_q [0:3];
    integer i;
    initial for (i = 0; i < 4; i = i + 1) hex_q[i] = 7'h7F;  // all off

    always @(posedge CLOCK_50) begin
        for (i = 0; i < 4; i = i + 1)
            if (dig[i]) hex_q[i] <= seg;
    end

    assign HEX3 = hex_q[0];   // leftmost
    assign HEX2 = hex_q[1];
    assign HEX1 = hex_q[2];
    assign HEX0 = hex_q[3];   // rightmost
    assign HEX4 = 7'h7F;
    assign HEX5 = 7'h7F;
    assign HEX6 = 7'h7F;
    assign HEX7 = 7'h7F;

    // ---- LEDs ------------------------------------------------------------
    assign LEDG[2:0]  = ball_led;
    assign LEDG[7:3]  = 5'b0;
    assign LEDG[8]    = half_led;
    assign LEDR[1:0]  = strike_led;
    assign LEDR[3:2]  = 2'b0;
    assign LEDR[5:4]  = out_led;
    assign LEDR[16:6] = 11'b0;
    assign LEDR[17]   = SW[17];   // reset indicator
endmodule
