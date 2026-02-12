module alu (
    input               i_clk,
    input               i_rst_n,
    input               i_valid,
    input signed [11:0] i_data_a,
    input signed [11:0] i_data_b,
    input        [2:0]  i_inst,
    output              o_valid,
    output       [11:0] o_data,
    output              o_overflow
);
    
// ---------------------------------------------------------------------------
// Wires and Registers
// ---------------------------------------------------------------------------
reg         [11:0] o_data_w, o_data_r;
reg                o_valid_w, o_valid_r;
reg                o_overflow_w, o_overflow_r;    
reg  signed [23:0] full_product;
reg         [2:0]  prev_inst;    

// ---------------------------------------------------------------------------
// Continuous Assignment
// ---------------------------------------------------------------------------
assign o_valid = o_valid_r;
assign o_data = o_data_r;
assign o_overflow = o_overflow_r;

// ---------------------------------------------------------------------------
// Combinational Blocks
// ---------------------------------------------------------------------------

always@(*) begin
    
    o_valid_w = i_valid;
    o_data_w = 12'd0;
    o_overflow_w = 1'b0; 

    case (i_inst)
        3'b000: begin // Signed addition
            o_data_w = i_data_a + i_data_b;
            o_overflow_w = ((i_data_a[11] == i_data_b[11]) && (o_data_w[11] != i_data_a[11]));
        end

        3'b001: begin // Signed subtraction
            o_data_w = i_data_a - i_data_b;
            o_overflow_w = ((i_data_a[11] != i_data_b[11]) && (o_data_w[11] != i_data_a[11]));
        end

        3'b010: begin // Signed multiplication
            full_product = ($signed(i_data_a) * $signed(i_data_b)) + (24'sd16);
            o_data_w = full_product[16:5];
            o_overflow_w = (full_product[23:16] != {8{o_data_w[11]}});
        end

        3'b011: begin // MAC
            full_product = ($signed(i_data_a) * $signed(i_data_b)) + (24'sd16);
            if (i_valid) begin
                if (prev_inst != 3'b011 ) begin
                    o_data_w = full_product[16:5];
                    o_overflow_w = (full_product[23:16] != {8{o_data_w[11]}});
                end else begin
                    o_data_w = o_data_r + full_product[16:5];
                    o_overflow_w = (o_overflow) ? 1'b1 : (o_data_r[11] == full_product[16]) && (o_data_w[11] != o_data_r[11]);
                end
            end else begin
                o_data_w = o_data_r;
                o_overflow_w = o_overflow_r;
            end
        end

        3'b100: begin // Bitwise XNOR
            o_data_w = ~(i_data_a ^ i_data_b);
            o_overflow_w = 1'b0;
        end

        3'b101: begin // ReLU
            o_data_w = (i_data_a[11] == 1'b0) ? i_data_a : 12'b0;
            o_overflow_w = 1'b0;
        end

        3'b110: begin // Mean
            o_data_w = ($signed({i_data_a[11],i_data_a}) + $signed({i_data_b[11],i_data_b})) >>> 1;
            o_overflow_w = 1'b0; 
        end

        3'b111: begin // Absolute max
            o_data_w =  (($signed(i_data_a[11] ? -i_data_a : i_data_a)) > ($signed(i_data_b[11] ? -i_data_b : i_data_b))) ? 
                        (i_data_a[11] ? (~i_data_a + 1) : i_data_a) : (i_data_b[11] ? (~i_data_b + 1) : i_data_b);
            o_overflow_w = 1'b0;
        end

    endcase
end

// ---------------------------------------------------------------------------
// Sequential Block
// ---------------------------------------------------------------------------

always@(posedge i_clk or negedge i_rst_n) begin
    if(!i_rst_n) begin
        o_data_r <= 0;
        o_overflow_r <= 0;
        o_valid_r <= 0;
        prev_inst <= 0;
    end else begin
        if (i_valid) begin
            o_data_r <= o_data_w;
            prev_inst <= i_inst;
        end
        o_overflow_r <= o_overflow_w;
        o_valid_r <= o_valid_w;
    end
end
endmodule