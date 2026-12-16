`timescale 1ns/1ps
// ============================================================================
// adc_sar.v  -  digital half of an 8-bit SAR ADC (successive approximation)
// ============================================================================
module adc_sar #(
    parameter SAMPLE_CYCLES = 4,
    parameter SETTLE_CYCLES = 4
) (
    input  wire       clk,
    input  wire       rst_n,
    output reg  [7:0] dac,          // DAC code to the analog part
    output reg        sample,       // 1 = sample & hold is tracking vin
    input  wire       cmp,          // comparator: 1 = vin >= DAC voltage
    output reg        done,         // 1-clock pulse: a new result
    output reg  [7:0] result
);

    localparam S_SAMPLE = 2'd0, S_TRIAL = 2'd1, S_DONE = 2'd2;

    reg [1:0] state;
    reg [2:0] bit_n;                // bit being tried: 7 .. 0
    reg [3:0] count;                // clocks spent in this phase

    // ---------------- synchroniser for the comparator output ----------------
    reg [1:0] cmp_sync;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) cmp_sync <= 2'b00;
        else        cmp_sync <= {cmp_sync[0], cmp};
    end
    wire cmp_s = cmp_sync[1];

    wire [7:0] one_hot = 8'h01 << bit_n;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state  <= S_SAMPLE;
            bit_n  <= 3'd7;
            count  <= 4'd0;
            dac    <= 8'h00;
            sample <= 1'b1;
            done   <= 1'b0;
            result <= 8'h00;
        end else begin
            done <= 1'b0;
            case (state)
                S_SAMPLE: begin
                    if (count == SAMPLE_CYCLES - 1) begin
                        sample <= 1'b0;             // hold vin
                        bit_n  <= 3'd7;
                        dac    <= 8'h80;            // first trial: the MSB
                        count  <= 4'd0;
                        state  <= S_TRIAL;
                    end else begin
                        count  <= count + 4'd1;
                    end
                end
                S_TRIAL: begin
                    if (count == SETTLE_CYCLES - 1) begin
                        count <= 4'd0;
                        // keep the bit if vin >= DAC, else clear it
                        if (bit_n == 3'd0) begin
                            result <= cmp_s ? dac : (dac & ~one_hot);
                            state  <= S_DONE;
                        end else begin
                            dac   <= (cmp_s ? dac : (dac & ~one_hot)) | (one_hot >> 1);
                            bit_n <= bit_n - 3'd1;
                        end
                    end else begin
                        count <= count + 4'd1;
                    end
                end
                default: begin                      // S_DONE
                    done   <= 1'b1;
                    sample <= 1'b1;                 // track vin again
                    dac    <= 8'h00;
                    state  <= S_SAMPLE;
                end
            endcase
        end
    end

endmodule
