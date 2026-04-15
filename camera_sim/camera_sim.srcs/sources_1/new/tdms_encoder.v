`timescale 1ns / 1ps
module tmds_encoder(
    input clk,
    input [7:0] vd,
    input [1:0] cd,
    input vde,
    output reg [9:0] tmds
);
    wire [3:0] n1d = vd[0] + vd[1] + vd[2] + vd[3] + vd[4] + vd[5] + vd[6] + vd[7];
    wire xnor_opt = (n1d > 4) || ((n1d == 4) && (vd[0] == 0));
    
    wire [8:0] q_m;
    assign q_m[0] = vd[0];
    assign q_m[1] = (xnor_opt) ? ~(q_m[0] ^ vd[1]) : (q_m[0] ^ vd[1]);
    assign q_m[2] = (xnor_opt) ? ~(q_m[1] ^ vd[2]) : (q_m[1] ^ vd[2]);
    assign q_m[3] = (xnor_opt) ? ~(q_m[2] ^ vd[3]) : (q_m[2] ^ vd[3]);
    assign q_m[4] = (xnor_opt) ? ~(q_m[3] ^ vd[4]) : (q_m[3] ^ vd[4]);
    assign q_m[5] = (xnor_opt) ? ~(q_m[4] ^ vd[5]) : (q_m[4] ^ vd[5]);
    assign q_m[6] = (xnor_opt) ? ~(q_m[5] ^ vd[6]) : (q_m[5] ^ vd[6]);
    assign q_m[7] = (xnor_opt) ? ~(q_m[6] ^ vd[7]) : (q_m[6] ^ vd[7]);
    assign q_m[8] = (xnor_opt) ? 1'b0 : 1'b1;

    reg [3:0] disparity = 0;
    wire [3:0] n1q_m = q_m[0] + q_m[1] + q_m[2] + q_m[3] + q_m[4] + q_m[5] + q_m[6] + q_m[7];
    wire [3:0] n0q_m = 8 - n1q_m;

    always @(posedge clk) begin
        if (!vde) begin
            disparity <= 0;
            case(cd)
                2'b00: tmds <= 10'b1101010100;
                2'b01: tmds <= 10'b0010101011;
                2'b10: tmds <= 10'b0101010100;
                2'b11: tmds <= 10'b1010101011;
            endcase
        end else begin
            if (disparity == 0 || n1q_m == n0q_m) begin
                tmds[9] <= ~q_m[8];
                tmds[8] <= q_m[8];
                tmds[7:0] <= (q_m[8]) ? q_m[7:0] : ~q_m[7:0];
                if (q_m[8]) disparity <= disparity + n1q_m - n0q_m;
                else        disparity <= disparity + n0q_m - n1q_m;
            end else begin
                if ((!disparity[3] && (n1q_m > n0q_m)) || (disparity[3] && (n0q_m > n1q_m))) begin
                    tmds[9] <= 1;
                    tmds[8] <= q_m[8];
                    tmds[7:0] <= ~q_m[7:0];
                    disparity <= disparity + {2'b0, q_m[8], 1'b0} + n0q_m - n1q_m;
                end else begin
                    tmds[9] <= 0;
                    tmds[8] <= q_m[8];
                    tmds[7:0] <= q_m[7:0];
                    disparity <= disparity - {2'b0, ~q_m[8], 1'b0} + n1q_m - n0q_m;
                end
            end
        end
    end
endmodule