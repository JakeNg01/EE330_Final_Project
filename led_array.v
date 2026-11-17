// -----------------------------------------------------------------------------
// led_array.v
// Thermometer decode of the count into the discrete LED arrays.
//   balls   -> 3 green  LEDs (ball_led[0] lights first)
//   strikes -> 2 red    LEDs
//   outs    -> 2 blue   LEDs
// ACTIVE_LOW = 1 when the pad sinks LED current (LED anode to VDD via resistor).
// ACTIVE_LOW = 0 when the pad sources current  (LED cathode to GND via resistor).
// -----------------------------------------------------------------------------
module led_array #(
    parameter ACTIVE_LOW = 0
)(
    input  wire [1:0] balls,
    input  wire [1:0] strikes,
    input  wire [1:0] outs,
    input  wire       bottom,
    output wire [2:0] ball_led,
    output wire [1:0] strike_led,
    output wire [1:0] out_led,
    output wire       half_led      // on = bottom of inning (home batting)
);
    wire [2:0] b = { (balls   >= 2'd3), (balls   >= 2'd2), (balls   >= 2'd1) };
    wire [1:0] s = { (strikes >= 2'd2), (strikes >= 2'd1) };
    wire [1:0] o = { (outs    >= 2'd2), (outs    >= 2'd1) };

    assign ball_led   = ACTIVE_LOW ? ~b      : b;
    assign strike_led = ACTIVE_LOW ? ~s      : s;
    assign out_led    = ACTIVE_LOW ? ~o      : o;
    assign half_led   = ACTIVE_LOW ? ~bottom : bottom;
endmodule
