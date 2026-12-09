// -----------------------------------------------------------------------------
// scorekeeper_top.v  --  EE330 Fall 2026 Digital Baseball Scorekeeper
//
// Core-level top (this is what gets synthesized and placed in the pad frame).
//
// Pin summary (33 signal/power pads incl. VDD/GND):
//   Inputs  (11): clk, rst_n, btn_ball, btn_strike, btn_out, btn_run_away,
//                 btn_run_home, btn_inning, btn_rst_count, btn_rst_outs,
//                 sw_view (toggle: 0 = scores, 1 = inning)
//   Outputs (20): seg[6:0], dp, dig[3:0], ball_led[2:0], strike_led[1:0],
//                 out_led[1:0], half_led
//   Power   ( 2): VDD, GND
// -----------------------------------------------------------------------------
module scorekeeper_top #(
    parameter SCAN_BITS    = 5,   // 32.768 kHz / 32  = 1024 Hz scan
    parameter DB_BITS      = 7,   // 32.768 kHz / 128 = 256 Hz debounce sample
    parameter N_SAMPLES    = 4,
    parameter BTN_ACT_LOW  = 0,
    parameter LED_ACT_LOW  = 0,
    parameter COMMON_ANODE = 1,
    parameter DIG_INVERT   = 0
)(
    input  wire       clk,
    input  wire       rst_n,

    input  wire       btn_ball,
    input  wire       btn_strike,
    input  wire       btn_out,
    input  wire       btn_run_away,
    input  wire       btn_run_home,
    input  wire       btn_inning,
    input  wire       btn_rst_count,
    input  wire       btn_rst_outs,
    input  wire       sw_view,

    output wire [6:0] seg,
    output wire       dp,
    output wire [3:0] dig,
    output wire [2:0] ball_led,
    output wire [1:0] strike_led,
    output wire [1:0] out_led,
    output wire       half_led
);
    // ---- reset synchronizer (async assert, sync de-assert) ---------------
    reg rst_s1, rst_s2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) {rst_s2, rst_s1} <= 2'b00;
        else        {rst_s2, rst_s1} <= {rst_s1, 1'b1};
    end
    wire srst_n = rst_s2;

    // ---- timing ticks ----------------------------------------------------
    wire scan_tick, db_tick;
    clk_div #(.SCAN_BITS(SCAN_BITS), .DB_BITS(DB_BITS)) u_div (
        .clk(clk), .rst_n(srst_n), .scan_tick(scan_tick), .db_tick(db_tick));

    // ---- button conditioning --------------------------------------------
    localparam NB = 8;
    wire [NB-1:0] btn_raw = { btn_rst_outs, btn_rst_count, btn_inning,
                              btn_run_home, btn_run_away, btn_out,
                              btn_strike,   btn_ball };
    wire [NB-1:0] ev;

    genvar i;
    generate
        for (i = 0; i < NB; i = i + 1) begin : g_btn
            debounce #(.N_SAMPLES(N_SAMPLES), .ACTIVE_LOW(BTN_ACT_LOW)) u_db (
                .clk(clk), .rst_n(srst_n), .db_tick(db_tick),
                .btn_in(btn_raw[i]), .level(), .pulse(ev[i]));
        end
    endgenerate

    // View toggle switch: level signal, just synchronize + debounce
    wire view;
    debounce #(.N_SAMPLES(N_SAMPLES), .ACTIVE_LOW(BTN_ACT_LOW)) u_db_view (
        .clk(clk), .rst_n(srst_n), .db_tick(db_tick),
        .btn_in(sw_view), .level(view), .pulse());

    // ---- game state ------------------------------------------------------
    wire [1:0] balls, strikes, outs;
    wire       bottom;
    wire [7:0] inning_bcd, away_bcd, home_bcd;

    game_state u_game (
        .clk(clk), .rst_n(srst_n),
        .ev_ball(ev[0]), .ev_strike(ev[1]), .ev_out(ev[2]),
        .ev_run_away(ev[3]), .ev_run_home(ev[4]), .ev_inning(ev[5]),
        .ev_rst_count(ev[6]), .ev_rst_outs(ev[7]),
        .balls(balls), .strikes(strikes), .outs(outs), .bottom(bottom),
        .inning_bcd(inning_bcd), .away_bcd(away_bcd), .home_bcd(home_bcd));

    // ---- outputs ---------------------------------------------------------
    led_array #(.ACTIVE_LOW(LED_ACT_LOW)) u_led (
        .balls(balls), .strikes(strikes), .outs(outs), .bottom(bottom),
        .ball_led(ball_led), .strike_led(strike_led), .out_led(out_led),
        .half_led(half_led));

    display_mux #(.COMMON_ANODE(COMMON_ANODE), .DIG_INVERT(DIG_INVERT)) u_disp (
        .clk(clk), .rst_n(srst_n), .scan_tick(scan_tick), .view(view),
        .bottom(bottom), .inning_bcd(inning_bcd),
        .away_bcd(away_bcd), .home_bcd(home_bcd),
        .seg(seg), .dp(dp), .dig(dig));
endmodule
