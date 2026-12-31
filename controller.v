// Simulated digital controller (synthesizable).
// Registered output, rising-edge clock, synchronous active-high reset.
// Priority: reset, then enable, then data.
`default_nettype none

module controller (
    input  wire clk,
    input  wire reset,
    input  wire enable,
    input  wire input_a,
    input  wire input_b,
    output reg  q
);
    always @(posedge clk) begin
        if (reset)
            q <= 1'b0;
        else
            q <= enable & input_a & input_b;
    end
endmodule

`default_nettype wire
