// -----------------------------------------------------------------------------
// clk_div.v
// Free-running divider that produces two single-cycle enable ticks:
//   scan_tick - advances the 7-segment digit multiplexer
//   db_tick   - samples the push buttons for debouncing
// No derived clocks are created (everything runs on clk) -> clean STA/synthesis.
//
// Default (CLK = 32.768 kHz):
//   SCAN_BITS = 5 -> 32768/32  = 1024 Hz scan  -> 256 Hz per-digit refresh
//   DB_BITS   = 7 -> 32768/128 =  256 Hz sample -> ~15.6 ms debounce (4 samples)
// Shrink both parameters in simulation to keep runtimes short.
// -----------------------------------------------------------------------------
module clk_div #(
    parameter SCAN_BITS = 5,
    parameter DB_BITS   = 7
)(
    input  wire clk,
    input  wire rst_n,
    output reg  scan_tick,
    output reg  db_tick
);
    localparam W = (SCAN_BITS > DB_BITS) ? SCAN_BITS : DB_BITS;

    reg [W-1:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt       <= {W{1'b0}};
            scan_tick <= 1'b0;
            db_tick   <= 1'b0;
        end else begin
            cnt       <= cnt + 1'b1;
            scan_tick <= (cnt[SCAN_BITS-1:0] == {SCAN_BITS{1'b1}});
            db_tick   <= (cnt[DB_BITS-1:0]   == {DB_BITS{1'b1}});
        end
    end
endmodule
