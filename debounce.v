// -----------------------------------------------------------------------------
// debounce.v
// One SPST push-button input path:
//   1. 2-FF synchronizer (button is asynchronous to clk)
//   2. Sample on db_tick into a shift register; output only changes state after
//      N_SAMPLES consecutive identical samples (filters contact bounce)
//   3. Rising-edge detect -> 'pulse' is high for exactly one clk cycle per press
//
// ACTIVE_LOW = 1 : button pulls the pin to GND, external/pad pull-up to VDD
// ACTIVE_LOW = 0 : button pulls the pin to VDD, external pull-down to GND
// -----------------------------------------------------------------------------
module debounce #(
    parameter N_SAMPLES  = 4,
    parameter ACTIVE_LOW = 0
)(
    input  wire clk,
    input  wire rst_n,
    input  wire db_tick,
    input  wire btn_in,     // raw pin
    output reg  level,      // debounced level (1 = pressed)
    output wire pulse       // 1-clk pulse on press
);
    // --- synchronizer -------------------------------------------------------
    reg s1, s2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s1 <= 1'b0;
            s2 <= 1'b0;
        end else begin
            s1 <= ACTIVE_LOW ? ~btn_in : btn_in;
            s2 <= s1;
        end
    end

    // --- debounce filter ----------------------------------------------------
    reg [N_SAMPLES-1:0] hist;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hist  <= {N_SAMPLES{1'b0}};
            level <= 1'b0;
        end else if (db_tick) begin
            hist <= {hist[N_SAMPLES-2:0], s2};
            if (&{hist[N_SAMPLES-2:0], s2})
                level <= 1'b1;
            else if (~|{hist[N_SAMPLES-2:0], s2})
                level <= 1'b0;
        end
    end

    // --- rising edge detect -------------------------------------------------
    reg level_d;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) level_d <= 1'b0;
        else        level_d <= level;
    end

    assign pulse = level & ~level_d;
endmodule
