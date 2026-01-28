module e2prom_rw  #(
    parameter MAX_BYTE    = 16'd256
)(
    input                   clk,    
    input                   rst_n,
    input        [7: 0]     i2c_data_r,
    input                   i2c_ack,
    input                   i2c_done,
    output  reg             i2c_exec,
    output  wire            bit_ctrl,
    output  reg             i2c_rh_wl,
    output  reg  [15: 0]    i2c_addr,
    output  reg  [7: 0]     i2c_data_w,
    output  reg             rw_down,
    output  reg             rw_result    
);
    
    parameter WR_CLK_TIME = 14'd5000;

    reg     [14: 0]  cnt;
    reg     [1: 0]   flow_cnt;

    assign bit_ctrl = 1'd1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            flow_cnt   <= 2'd0;
            cnt        <= 8'd0;
            i2c_exec   <= 1'd0;
            i2c_addr   <= 16'd0;
            i2c_data_w <= 8'd0;
            i2c_rh_wl  <= 1'd0;
            rw_down    <= 1'd0;
            rw_result  <= 1'd0;
        end
        else begin
            i2c_exec <= 1'd0;
            case (flow_cnt)
                2'd0: begin //此时写入数据
                    cnt      <= cnt + 1;
                    if (cnt == WR_CLK_TIME - 1) begin
                        cnt <= 8'd0;
                        if (i2c_addr == MAX_BYTE) begin
                            i2c_addr   <= 0;
                            i2c_data_w <= 0;                        
                            flow_cnt   <= 2'd2;
                            i2c_rh_wl  <= 1'd1;
                        end
                        else begin
                            i2c_exec <= 1'd1;
                            flow_cnt <= 2'd1;
                        end
                    end
                end
                2'd1: begin
                    if (i2c_done == 1) begin
                        i2c_addr    <= i2c_addr + 1;
                        i2c_data_w  <= i2c_data_w + 1;
                        flow_cnt    <= 2'd0;
                    end
                end
                2'd2: begin
                    i2c_exec <= 1'd1;
                    flow_cnt <= 2'd3;
                end
                2'd3: begin
                    if (i2c_done == 1) begin
                        if (i2c_data_r != i2c_addr[7: 0] || i2c_ack == 1) begin
                            rw_down   <= 1'd1;
                            rw_result <= 1'd0;
                        end
                        else if (i2c_data_r == MAX_BYTE - 1) begin
                            rw_down   <= 1'd1;
                            rw_result <= 1'd1;                            
                        end
                        else begin
                            flow_cnt <= 2'd2;
                            i2c_addr <= i2c_addr + 1;
                        end
                    end
                end
            endcase
        end
    end
endmodule