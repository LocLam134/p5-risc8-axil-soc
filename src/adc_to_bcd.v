`timescale 1ns/1ps
// ============================================================================
// adc_to_bcd.v  -  ADC code (0 - 255) -> millivolts as 3 decimal digits
// ============================================================================
module adc_to_bcd (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start,          // 1-clock pulse: convert "code"
    input  wire [7:0] code,
    output reg        done,           // 1-clock pulse: digits are ready
    output wire [3:0] hundreds,
    output wire [3:0] tens,
    output wire [3:0] ones
);

    reg  [9:0]  mv;                   // millivolts, shifted out MSB first
    reg  [11:0] bcd;                  // three BCD digits
    reg  [3:0]  n;                    // shifts left to do
    reg         busy;

    wire [14:0] prod = code * 7'd125; // up to 31875

    // add 3 to every digit that is 5 or more
    wire [3:0] d0 = (bcd[3:0]  >= 4'd5) ? bcd[3:0]  + 4'd3 : bcd[3:0];
    wire [3:0] d1 = (bcd[7:4]  >= 4'd5) ? bcd[7:4]  + 4'd3 : bcd[7:4];
    wire [3:0] d2 = (bcd[11:8] >= 4'd5) ? bcd[11:8] + 4'd3 : bcd[11:8];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mv <= 10'h0;  bcd <= 12'h0;  n <= 4'd0;  busy <= 1'b0;  done <= 1'b0;
        end else begin
            done <= 1'b0;
            if (start) begin
                mv   <= prod[14:5];       // up to 996
                bcd  <= 12'h0;
                n    <= 4'd10;
                busy <= 1'b1;
            end else if (busy) begin
                {bcd, mv} <= {d2, d1, d0, mv} << 1;
                n <= n - 4'd1;
                if (n == 4'd1) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                end
            end
        end
    end

    assign hundreds = bcd[11:8];
    assign tens     = bcd[7:4];
    assign ones     = bcd[3:0];

endmodule
