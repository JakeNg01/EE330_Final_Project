// -----------------------------------------------------------------------------
// display_mux.v
// Time-multiplexes the 4-digit 7-segment display (Vishay TDCx105xM/106xM).
// Digit 0 = leftmost.
//
//   view = 0 (SCORE):  [AWAY tens][AWAY ones] . [HOME tens][HOME ones]
//                      decimal point on digit 1 separates the two scores
//   view = 1 (INNING): [ t / b ][ - ][INN tens][INN ones]
//
// Leading zeros of each 2-digit field are blanked (e.g. " 3. 0" -> "  3  0").
// Digits are cycled once per scan_tick; a 1-clk blanking gap is inserted on
// each digit change to prevent ghosting while segment/digit lines settle.
//
// COMMON_ANODE = 1  (TDCx1050M): digit pin is driven HIGH to enable, segments
//                   are pulled LOW to light -> seg/dp active-low, dig active-high
// COMMON_ANODE = 0  (TDCx1060M): the opposite.
// If external PNP/NPN digit transistors are used, set DIG_INVERT to match.
// (Confirm common-anode vs common-cathode against the Vishay datasheet.)
// -----------------------------------------------------------------------------
module display_mux #(
    parameter COMMON_ANODE = 1,
    parameter DIG_INVERT   = 0
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       scan_tick,
    input  wire       view,
    input  wire       bottom,
    input  wire [7:0] inning_bcd,
    input  wire [7:0] away_bcd,
    input  wire [7:0] home_bcd,
    output wire [6:0] seg,        // {g,f,e,d,c,b,a} at pad
    output wire       dp,
    output wire [3:0] dig         // dig[0] = leftmost digit
);
    reg [1:0] sel;
    reg       blank;

    // Advance to the next digit on every scan_tick. 'blank' is high for exactly
    // ONE clk cycle right after the digit changes (~30 us at 32.768 kHz), so
    // the old segment pattern never appears on the new digit, while each digit
    // still gets ~97% of its time slot (~24% overall duty).
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sel   <= 2'd0;
            blank <= 1'b1;
        end else if (scan_tick) begin
            sel   <= sel + 2'd1;
            blank <= 1'b1;
        end else begin
            blank <= 1'b0;
        end
    end

    // ---- choose symbol for current digit ---------------------------------
    reg [3:0] sym;
    reg       dp_on;
    always @(*) begin
        dp_on = 1'b0;
        if (!view) begin
            case (sel)
                2'd0: sym = (away_bcd[7:4] == 4'd0) ? 4'd10 : away_bcd[7:4];
                2'd1: begin sym = away_bcd[3:0]; dp_on = 1'b1; end
                2'd2: sym = (home_bcd[7:4] == 4'd0) ? 4'd10 : home_bcd[7:4];
                default: sym = home_bcd[3:0];
            endcase
        end else begin
            case (sel)
                2'd0: sym = bottom ? 4'd12 : 4'd11;
                2'd1: sym = 4'd13;
                2'd2: sym = (inning_bcd[7:4] == 4'd0) ? 4'd10 : inning_bcd[7:4];
                default: sym = inning_bcd[3:0];
            endcase
        end
    end

    wire [6:0] seg_raw;
    seg7_decoder u_dec (.sym(sym), .seg(seg_raw));

    // ---- one-hot digit enable, gated by blanking -------------------------
    wire [3:0] dig_raw = blank ? 4'b0000 : (4'b0001 << sel);
    wire [6:0] seg_on  = blank ? 7'b0    : seg_raw;
    wire       dp_raw  = ~blank & dp_on;

    // ---- polarity + output registers ---------------------------------------
    // Registered so the pads never see glitches from the combinational decode.
    wire [6:0] seg_nx = COMMON_ANODE ? ~seg_on : seg_on;
    wire       dp_nx  = COMMON_ANODE ? ~dp_raw : dp_raw;
    wire [3:0] dig_pl = COMMON_ANODE ? dig_raw : ~dig_raw;
    wire [3:0] dig_nx = DIG_INVERT   ? ~dig_pl : dig_pl;

    // "all off" value at the pads, used during reset
    localparam [6:0] SEG_OFF = COMMON_ANODE ? 7'h7F : 7'h00;
    localparam       DP_OFF  = COMMON_ANODE ? 1'b1  : 1'b0;
    localparam [3:0] DIG_OFF = (COMMON_ANODE ^ DIG_INVERT) ? 4'h0 : 4'hF;

    reg [6:0] seg_q;
    reg       dp_q;
    reg [3:0] dig_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            seg_q <= SEG_OFF;
            dp_q  <= DP_OFF;
            dig_q <= DIG_OFF;
        end else begin
            seg_q <= seg_nx;
            dp_q  <= dp_nx;
            dig_q <= dig_nx;
        end
    end

    assign seg = seg_q;
    assign dp  = dp_q;
    assign dig = dig_q;
endmodule
