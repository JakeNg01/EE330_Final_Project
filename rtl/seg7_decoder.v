// -----------------------------------------------------------------------------
// seg7_decoder.v
// Symbol -> segment pattern. Output order is {g,f,e,d,c,b,a}, active-HIGH
// (1 = segment lit). Polarity for the actual display is applied in display_mux.
//
//        a
//      f   b
//        g
//      e   c
//        d
//
// Symbol codes: 0-9 digits, 10 = blank, 11 = 't' (top), 12 = 'b' (bottom),
//               13 = '-'
// -----------------------------------------------------------------------------
module seg7_decoder (
    input  wire [3:0] sym,
    output reg  [6:0] seg      // {g,f,e,d,c,b,a}
);
    always @(*) begin
        case (sym)
            4'd0:  seg = 7'b0111111;
            4'd1:  seg = 7'b0000110;
            4'd2:  seg = 7'b1011011;
            4'd3:  seg = 7'b1001111;
            4'd4:  seg = 7'b1100110;
            4'd5:  seg = 7'b1101101;
            4'd6:  seg = 7'b1111101;
            4'd7:  seg = 7'b0000111;
            4'd8:  seg = 7'b1111111;
            4'd9:  seg = 7'b1101111;
            4'd11: seg = 7'b1111000;   // t : d,e,f,g
            4'd12: seg = 7'b1111100;   // b : c,d,e,f,g
            4'd13: seg = 7'b1000000;   // -
            default: seg = 7'b0000000; // blank (10, 14, 15)
        endcase
    end
endmodule
