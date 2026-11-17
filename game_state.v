// -----------------------------------------------------------------------------
// game_state.v
// The scorekeeping "brain". Every input is a 1-clk event pulse.
//
// Count / game rules implemented:
//   ball      : 0->1->2->3 ; 4th ball = walk  -> clear balls & strikes
//   strike    : 0->1->2    ; 3rd strike       -> strikeout = an out
//   out       : 0->1->2    ; 3rd out          -> clear count & outs, next half
//   run_away  : away score +1 (BCD, saturates at 99)
//   run_home  : home score +1 (BCD, saturates at 99)
//   inning    : manual advance to next half-inning (clears count & outs)
//   rst_count : clear balls & strikes (new batter / umpire correction)
//   rst_outs  : clear outs
//   Half-inning sequence: Top N -> Bottom N -> Top N+1 ... (inning saturates 99)
//   rst_n (pin): full new-game reset -> 0-0, Top of 1st, empty count.
//
// Scores and inning are stored directly in BCD so no binary->BCD converter is
// needed in front of the 7-segment decoder.
// If two events arrive in the same cycle (practically impossible with human
// button presses + debounce) the priority below applies.
// -----------------------------------------------------------------------------
module game_state (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       ev_ball,
    input  wire       ev_strike,
    input  wire       ev_out,
    input  wire       ev_run_away,
    input  wire       ev_run_home,
    input  wire       ev_inning,
    input  wire       ev_rst_count,
    input  wire       ev_rst_outs,

    output reg  [1:0] balls,       // 0..3
    output reg  [1:0] strikes,     // 0..2
    output reg  [1:0] outs,        // 0..2
    output reg        bottom,      // 0 = top (away bats), 1 = bottom (home bats)
    output reg  [7:0] inning_bcd,  // {tens, ones}
    output reg  [7:0] away_bcd,
    output reg  [7:0] home_bcd
);
    // ---- BCD +1 with saturation at 99 -------------------------------------
    function [7:0] bcd_inc;
        input [7:0] v;
        begin
            if (v == 8'h99)          bcd_inc = 8'h99;
            else if (v[3:0] == 4'd9) bcd_inc = {v[7:4] + 4'd1, 4'd0};
            else                     bcd_inc = {v[7:4], v[3:0] + 4'd1};
        end
    endfunction

    // An out is recorded either directly or by strikeout
    wire strikeout = ev_strike & (strikes == 2'd2);
    wire any_out   = ev_out | strikeout;
    wire third_out = any_out & (outs == 2'd2);
    wire next_half = third_out | ev_inning;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            balls      <= 2'd0;
            strikes    <= 2'd0;
            outs       <= 2'd0;
            bottom     <= 1'b0;
            inning_bcd <= 8'h01;
            away_bcd   <= 8'h00;
            home_bcd   <= 8'h00;
        end else begin
            // ---------------- half-inning change (highest priority) --------
            if (next_half) begin
                balls   <= 2'd0;
                strikes <= 2'd0;
                outs    <= 2'd0;
                bottom  <= ~bottom;
                if (bottom)                     // Bottom N -> Top N+1
                    inning_bcd <= bcd_inc(inning_bcd);
            end
            // ---------------- out (direct or strikeout), not 3rd -----------
            else if (any_out) begin
                balls   <= 2'd0;
                strikes <= 2'd0;
                outs    <= outs + 2'd1;
            end
            // ---------------- strike (not strike 3) ------------------------
            else if (ev_strike) begin
                strikes <= strikes + 2'd1;
            end
            // ---------------- ball / walk ----------------------------------
            else if (ev_ball) begin
                if (balls == 2'd3) begin        // ball four -> walk
                    balls   <= 2'd0;
                    strikes <= 2'd0;
                end else begin
                    balls <= balls + 2'd1;
                end
            end
            // ---------------- manual resets --------------------------------
            else if (ev_rst_count) begin
                balls   <= 2'd0;
                strikes <= 2'd0;
            end
            else if (ev_rst_outs) begin
                outs <= 2'd0;
            end

            // ---------------- runs (independent of count logic) ------------
            if (ev_run_away) away_bcd <= bcd_inc(away_bcd);
            if (ev_run_home) home_bcd <= bcd_inc(home_bcd);
        end
    end
endmodule
