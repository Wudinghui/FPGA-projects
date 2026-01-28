module rw_result_led #(
    parameter L_TIME = 17'd125_000
) (
    input          rw_result,    
    input          rw_down,
    input          clk,
    input          rst_n,
    output  reg    led
);
    
    reg     rw_down_flag;
    reg     [16: 0]led_cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rw_down_flag <= 1'd0;
        end
        else begin
            if (rw_down) begin
                rw_down_flag <= 1'd1;
            end
            else begin
                rw_down_flag <= rw_down_flag;
            end
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            led_cnt <= 16'd0;
            led     <= 1'd0;
        end
        else if (rw_down_flag == 1'd1) begin
            if (rw_result == 1'd1) begin                    
                led <= 1'd1; 
            end
            else begin    
                led_cnt <= led_cnt + 1'd1;
                if (led_cnt == L_TIME - 1'd1) begin
                    led     <= ~led;
                    led_cnt <= 16'd0;               
                end
                else begin
                    led <= led;
                end            
            end
        end
    end
endmodule