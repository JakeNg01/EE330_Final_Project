// -----------------------------------------------------------------------------
// tb_scorekeeper.v -- self-checking testbench for scorekeeper_top
//
// Run (Icarus):  make sim         (see Makefile)
// Run (Xcelium): xrun -access +rwc ../rtl/*.v tb_scorekeeper.v
//
// Divider parameters are shrunk so a "button press" takes ~100 clocks instead
// of ~1000s; the logic is identical to the silicon configuration.
// For POST-LAYOUT sim, compile the Innovus netlist + SDF instead of ../rtl and
// define POST_LAYOUT so hierarchical probes are skipped (only pins are checked).
// -----------------------------------------------------------------------------
`timescale 1us/1ns
module tb_scorekeeper;

    // 32.768 kHz -> 30.52 us period
    localparam real TCLK = 30.5176;

    reg clk = 1'b0;
    always #(TCLK/2.0) clk = ~clk;

    reg rst_n = 1'b0;
    reg btn_ball = 0, btn_strike = 0, btn_out = 0, btn_run_away = 0,
        btn_run_home = 0, btn_inning = 0, btn_rst_count = 0, btn_rst_outs = 0,
        sw_view = 0;

    wire [6:0] seg;
    wire       dp;
    wire [3:0] dig;
    wire [2:0] ball_led;
    wire [1:0] strike_led, out_led;
    wire       half_led;

`ifdef POST_LAYOUT
    scorekeeper_top dut (
`else
    scorekeeper_top #(.SCAN_BITS(2), .DB_BITS(2), .N_SAMPLES(4)) dut (
`endif
        .clk(clk), .rst_n(rst_n),
        .btn_ball(btn_ball), .btn_strike(btn_strike), .btn_out(btn_out),
        .btn_run_away(btn_run_away), .btn_run_home(btn_run_home),
        .btn_inning(btn_inning), .btn_rst_count(btn_rst_count),
        .btn_rst_outs(btn_rst_outs), .sw_view(sw_view),
        .seg(seg), .dp(dp), .dig(dig),
        .ball_led(ball_led), .strike_led(strike_led), .out_led(out_led),
        .half_led(half_led));

    // ------------------------------------------------------------------
    // Press timing (in clocks). Post-layout uses full-size dividers,
    // so presses must be much longer.
    // ------------------------------------------------------------------
`ifdef POST_LAYOUT
    localparam integer HOLD = 1500;
`else
    localparam integer HOLD = 40;
`endif

`ifdef POST_LAYOUT
    // back-annotate post-route delays from Innovus
    initial $sdf_annotate("scorekeeper_top_pnr.sdf", dut);
`endif

    integer errors = 0;

    // seg patterns (active-high {g..a}); display is common-anode -> pads = ~pat
    function [6:0] pat;
        input [3:0] s;
        case (s)
            0: pat = 7'b0111111;  1: pat = 7'b0000110;  2: pat = 7'b1011011;
            3: pat = 7'b1001111;  4: pat = 7'b1100110;  5: pat = 7'b1101101;
            6: pat = 7'b1111101;  7: pat = 7'b0000111;  8: pat = 7'b1111111;
            9: pat = 7'b1101111; 11: pat = 7'b1111000; 12: pat = 7'b1111100;
           13: pat = 7'b1000000; default: pat = 7'b0000000;
        endcase
    endfunction

    // ---------------- stimulus helpers --------------------------------
    task press;                       // clean press + release
        input integer which;
        begin
            set_btn(which, 1'b1); repeat (HOLD) @(posedge clk);
            set_btn(which, 1'b0); repeat (HOLD) @(posedge clk);
        end
    endtask

    task press_bouncy;                // contact bounce on make and break
        input integer which;
        integer k;
        begin
            for (k = 0; k < 6; k = k + 1) begin
                set_btn(which, 1'b1); repeat (1 + (k % 3)) @(posedge clk);
                set_btn(which, 1'b0); repeat (1 + (k % 2)) @(posedge clk);
            end
            set_btn(which, 1'b1); repeat (HOLD) @(posedge clk);
            for (k = 0; k < 6; k = k + 1) begin
                set_btn(which, 1'b0); repeat (1 + (k % 2)) @(posedge clk);
                set_btn(which, 1'b1); repeat (1) @(posedge clk);
            end
            set_btn(which, 1'b0); repeat (HOLD) @(posedge clk);
        end
    endtask

    localparam BALL=0, STRIKE=1, OUT=2, RUN_A=3, RUN_H=4, INN=5, RCNT=6, ROUTS=7;

    task set_btn;
        input integer which;
        input         v;
        case (which)
            BALL:   btn_ball      = v;
            STRIKE: btn_strike    = v;
            OUT:    btn_out       = v;
            RUN_A:  btn_run_away  = v;
            RUN_H:  btn_run_home  = v;
            INN:    btn_inning    = v;
            RCNT:   btn_rst_count = v;
            ROUTS:  btn_rst_outs  = v;
        endcase
    endtask

    // ---------------- checkers (pin level) ----------------------------
    task check_leds;
        input [2:0] b;  input [1:0] s;  input [1:0] o;  input h;
        input [8*40-1:0] msg;
        begin
            if (ball_led !== b || strike_led !== s || out_led !== o || half_led !== h) begin
                $display("FAIL @%0t %0s : leds B=%b S=%b O=%b H=%b  expected B=%b S=%b O=%b H=%b",
                         $time, msg, ball_led, strike_led, out_led, half_led, b, s, o, h);
                errors = errors + 1;
            end else
                $display("pass  %0s", msg);
        end
    endtask

    // waits for digit 'd' to be enabled and compares its segments
    task check_digit;
        input integer d;  input [3:0] sym;  input [8*40-1:0] msg;
        integer guard;
        begin
            guard = 0;
            @(negedge clk);
            while (dig !== (4'b0001 << d) && guard < 5000) begin
                @(negedge clk); guard = guard + 1;
            end
            if (seg !== ~pat(sym)) begin
                $display("FAIL @%0t %0s : digit%0d seg=%b expected %b",
                         $time, msg, d, seg, ~pat(sym));
                errors = errors + 1;
            end else
                $display("pass  %0s (digit %0d)", msg, d);
        end
    endtask

`ifndef POST_LAYOUT
    task check_state;
        input [7:0] inn; input bot; input [7:0] away; input [7:0] home;
        input [8*40-1:0] msg;
        begin
            if (dut.u_game.inning_bcd !== inn || dut.u_game.bottom !== bot ||
                dut.u_game.away_bcd   !== away || dut.u_game.home_bcd !== home) begin
                $display("FAIL @%0t %0s : inn=%h bot=%b away=%h home=%h", $time, msg,
                         dut.u_game.inning_bcd, dut.u_game.bottom,
                         dut.u_game.away_bcd, dut.u_game.home_bcd);
                errors = errors + 1;
            end else
                $display("pass  %0s", msg);
        end
    endtask
`endif

    integer n;

    // ---------------- test sequence -----------------------------------
    initial begin
        $dumpfile("tb_scorekeeper.vcd");
        $dumpvars(0, tb_scorekeeper);

        repeat (10) @(posedge clk);
        rst_n = 1'b1;
        repeat (20) @(posedge clk);

        // 1. power-on state
        check_leds(3'b000, 2'b00, 2'b00, 1'b0, "reset: empty count, top");
`ifndef POST_LAYOUT
        check_state(8'h01, 1'b0, 8'h00, 8'h00, "reset: top 1st, 0-0");
`endif
        check_digit(1, 4'd0, "reset: away ones = 0");
        check_digit(3, 4'd0, "reset: home ones = 0");

        // 2. balls and a walk
        press(BALL); press(BALL); press(BALL);
        check_leds(3'b111, 2'b00, 2'b00, 1'b0, "3 balls");
        press(BALL);
        check_leds(3'b000, 2'b00, 2'b00, 1'b0, "ball 4 = walk, count cleared");

        // 3. strikeout
        press(STRIKE); press(BALL); press(STRIKE);
        check_leds(3'b001, 2'b11, 2'b00, 1'b0, "1-2 count");
        press(STRIKE);
        check_leds(3'b000, 2'b00, 2'b01, 1'b0, "strike 3 -> 1 out");

        // 4. bouncy button must count once
        press_bouncy(BALL);
        check_leds(3'b001, 2'b00, 2'b01, 1'b0, "bouncy press counted once");

        // 5. third out by strikeout ends top half
        press(OUT);
        check_leds(3'b000, 2'b00, 2'b11, 1'b0, "2 outs, count cleared");
        press(STRIKE); press(STRIKE); press(STRIKE);
        check_leds(3'b000, 2'b00, 2'b00, 1'b1, "3rd out -> bottom of 1st");
`ifndef POST_LAYOUT
        check_state(8'h01, 1'b1, 8'h00, 8'h00, "bottom 1st");
`endif

        // 6. home team scores 12 (exercise BCD carry)
        for (n = 0; n < 12; n = n + 1) press(RUN_H);
`ifndef POST_LAYOUT
        check_state(8'h01, 1'b1, 8'h00, 8'h12, "home = 12");
`endif
        check_digit(2, 4'd1,  "home tens = 1");
        check_digit(3, 4'd2,  "home ones = 2");
        check_digit(0, 4'd10, "away tens blanked");

        // 7. three outs -> top of 2nd
        press(OUT); press(OUT); press(OUT);
        check_leds(3'b000, 2'b00, 2'b00, 1'b0, "top of 2nd");
`ifndef POST_LAYOUT
        check_state(8'h02, 1'b0, 8'h00, 8'h12, "inning 2");
`endif

        // 8. away runs + inning view
        press(RUN_A); press(RUN_A); press(RUN_A);
        check_digit(1, 4'd3, "away ones = 3");
        sw_view = 1'b1; repeat (HOLD) @(posedge clk);
        check_digit(0, 4'd11, "view: 't' for top");
        check_digit(1, 4'd13, "view: '-'");
        check_digit(2, 4'd10, "view: inning tens blank");
        check_digit(3, 4'd2,  "view: inning = 2");
        sw_view = 1'b0; repeat (HOLD) @(posedge clk);

        // 9. manual inning advance + manual resets
        press(OUT); press(BALL); press(STRIKE);
        press(RCNT);
        check_leds(3'b000, 2'b00, 2'b01, 1'b0, "reset count keeps outs");
        press(ROUTS);
        check_leds(3'b000, 2'b00, 2'b00, 1'b0, "reset outs");
        press(BALL); press(INN);
        check_leds(3'b000, 2'b00, 2'b00, 1'b1, "manual half-inning advance");
        sw_view = 1'b1; repeat (HOLD) @(posedge clk);
        check_digit(0, 4'd12, "view: 'b' for bottom");
        sw_view = 1'b0; repeat (HOLD) @(posedge clk);

`ifndef POST_LAYOUT
        // 10. score saturation at 99 (skipped post-layout: too long)
        for (n = 0; n < 90; n = n + 1) press(RUN_H);
        check_state(8'h02, 1'b1, 8'h03, 8'h99, "home saturates at 99");
`endif

        // 11. new game reset
        rst_n = 1'b0; repeat (5) @(posedge clk); rst_n = 1'b1;
        repeat (20) @(posedge clk);
        check_leds(3'b000, 2'b00, 2'b00, 1'b0, "new game reset");
`ifndef POST_LAYOUT
        check_state(8'h01, 1'b0, 8'h00, 8'h00, "new game: top 1st, 0-0");
`endif

        $display("--------------------------------------------");
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $display("--------------------------------------------");
        $finish;
    end
endmodule
