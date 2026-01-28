module i2c_dri #(
    parameter CLK_FREQ = 29'd50_000_000,
    parameter I2C_FERQ = 18'd250_000,
    parameter SLAVE_ADDR = 7'b1010000
) (
    input                   clk,
    input                   rst_n,
    input                   i2c_exec,
    input                   bit_ctrl,
    input                   i2c_rh_wl,    //1为读，0为写
    input           [15:0]  i2c_addr,
    input           [7:0]   i2c_data_w,
    output    reg   [7:0]   i2c_data_r,
    output    reg           i2c_done,
    output    reg           i2c_ack,
    output    reg           scl,
    output    reg           dir_clk,  
    inout                   sda         //inout高阻态时由外部决定，否则由内部模块决定
);
    
    wire    [8: 0]  clk_divide;
    reg     [15: 0] clk_cnt;    //计数器确定dri_clk
    reg     [7: 0]  cur_state;
    reg     [7: 0]  next_state;       
    reg             st_done;    //每一个阶段完成后的信号
    reg     [6: 0]  cnt;        //第三部分计数
    reg             sda_dir;    //决定sda状态
    wire            sda_in;
    reg             sda_out;
    reg             wr_flag;    //与i2c_rh_wl有关
    reg     [15:0]  addr_t;     //临时存储地址
    reg     [7:0]   data_wr_t;  //临时存储数据
    reg     [7:0]   data_rd_t;

    localparam      st_idle     = 8'b0000_0001;
    localparam      st_sladdr   = 8'b0000_0010;
    localparam      st_addr16   = 8'b0000_0100;
    localparam      st_addr8    = 8'b0000_1000;
    localparam      st_data_wr  = 8'b0001_0000;
    localparam      st_addr_rd  = 8'b0010_0000;
    localparam      st_data_rd  = 8'b0100_0000;
    localparam      st_stop     = 8'b1000_0000;


    assign clk_divide = (CLK_FREQ / I2C_FERQ) >> 2'd2;  //200/4 = 50
    assign sda = sda_dir ? sda_out : 1'bz;
    assign sda_in = sda;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            clk_cnt <= 6'b0;
            dir_clk <= 1'b0;
        end
        else if (clk_cnt == ((clk_divide >> 1'b1) - 1)) begin//每25个时钟翻转一次,时钟周期0.1us
            dir_clk <= ~dir_clk;
            clk_cnt <= 6'b0;
        end
        else begin
            clk_cnt <= clk_cnt + 1;
        end
    end

    always @(posedge dir_clk or negedge rst_n) begin
        if (!rst_n) begin
            cur_state <= st_idle;
        end
        else begin
            cur_state <= next_state;
        end
    end

    always @(*) begin
        case (cur_state)
            st_idle: begin
                if (i2c_exec) begin
                    next_state = st_sladdr;
                end
                else begin
                    next_state = st_idle;
                end
            end
            st_sladdr: begin
                if (st_done) begin
                    if (bit_ctrl) begin
                        next_state = st_addr16;                        
                    end
                    else begin
                        next_state = st_addr8;                         
                    end
                end
                else begin
                    next_state = st_sladdr;
                end
            end            
            st_addr16: begin
                if (st_done) begin
                    next_state = st_addr8;
                end
                else begin
                    next_state = st_addr16;
                end
            end
            st_addr8: begin
                if (st_done) begin
                    if (wr_flag) begin
                        next_state = st_addr_rd;                        
                    end
                    else begin
                        next_state = st_data_wr;                         
                    end
                end
                else begin
                    next_state = st_addr8;
                end
            end              
            st_data_wr: begin
                if (st_done) begin
                    next_state = st_stop;
                end
                else begin
                    next_state = st_data_wr;
                end
            end
            st_addr_rd: begin
                if (st_done) begin
                    next_state = st_data_rd;
                end
                else begin
                    next_state = st_addr_rd;
                end
            end
            st_data_rd: begin
                if (st_done) begin
                    next_state = st_stop;
                end
                else begin
                    next_state = st_data_rd;
                end
            end
            st_stop: begin
                if (st_done) begin
                    next_state = st_idle;
                end
                else begin
                    next_state = st_stop;
                end
            end                        
            default: next_state = st_idle;
        endcase
    end

    always @(posedge dir_clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt        <=  6'b0;
            scl        <=  1'b1;
            sda_out    <=  1'b1;
            i2c_done   <=  1'd0;
            sda_dir    <=  1'b1;
            i2c_ack    <=  1'b0;
            st_done    <=  1'b0;
            wr_flag    <=  1'b0;
            addr_t     <=  7'd0;
            data_wr_t  <=  8'd0;
            data_rd_t  <=  8'd0;           
            i2c_data_r <=  8'd0;
        end
        else begin
            cnt     <= cnt + 1;
            st_done <= 1'd0;
            case (cur_state)
                st_idle: begin
                    scl     <= 1'b1;
                    sda_out <= 1'b1;
                    sda_dir <= 1'b1;
                    st_done <= 1'b0;
                    cnt     <= 1'b0;
                    i2c_ack <= 1'b0;
                    i2c_done <=  1'd0;         
                     if (i2c_exec) begin
                        wr_flag <= i2c_rh_wl;
                        addr_t <= i2c_addr;
                        data_wr_t <= i2c_data_w;
                     end
                end 
                st_sladdr: begin
                    case (cnt)
                        7'd1:  sda_out  <= 1'd0;
                        7'd3:  scl      <= 1'b0;
                        7'd4:  sda_out  <= SLAVE_ADDR[6];   
                        7'd5:  scl      <= 1'b1;
                        7'd7:  scl      <= 1'b0;
                        7'd8:  sda_out  <= SLAVE_ADDR[5];                         
                        7'd9:  scl      <= 1'b1;    
                        7'd11: scl      <= 1'b0;
                        7'd12: sda_out  <= SLAVE_ADDR[4];    
                        7'd13: scl      <= 1'b1;
                        7'd15: scl      <= 1'b0;
                        7'd16: sda_out  <= SLAVE_ADDR[3];    
                        7'd17: scl      <= 1'b1;
                        7'd19: scl      <= 1'b0;
                        7'd20: sda_out  <= SLAVE_ADDR[2];    
                        7'd21: scl      <= 1'b1;
                        7'd23: scl      <= 1'b0;
                        7'd24: sda_out  <= SLAVE_ADDR[1];    
                        7'd25: scl      <= 1'b1;
                        7'd27: scl      <= 1'b0;
                        7'd28: sda_out  <= SLAVE_ADDR[0];     
                        7'd29: scl      <= 1'b1;
                        7'd31: scl      <= 1'b0;
                        7'd32: sda_out  <= 1'd0;                        
                        7'd33: scl      <= 1'b1;                        
                        7'd35: scl      <= 1'b0;
                        7'd36: begin
                            sda_out <= 1'b1;
                            sda_dir <= 1'b0;
                        end
                        7'd37 : scl      <= 1'b1;
                        7'd38: begin
                            st_done <= 1'd1;
                            if (sda_in) begin
                                i2c_ack <= 1'b1;
                            end
                        end
                        7'd39:begin
                            scl <= 1'b0;
                            cnt <= 7'b0;
                        end                                                                                                                                                                                                                                  
                    endcase
                end
                st_addr16: begin
                    case (cnt)
                        7'd0: begin
                            sda_dir <= 1'd1;
                            sda_out <= addr_t[15];
                        end
                        7'd1: scl       <= 1'b1;
                        7'd3: scl       <= 1'b0;
                        7'd4: sda_out   <= addr_t[14];   
                        7'd5: scl       <= 1'b1;
                        7'd7: scl       <= 1'b0;
                        7'd8: sda_out   <= addr_t[13];                         
                        7'd9: scl       <= 1'b1;    
                        7'd11: scl      <= 1'b0;
                        7'd12: sda_out  <= addr_t[12];    
                        7'd13: scl      <= 1'b1;
                        7'd15: scl      <= 1'b0;
                        7'd16: sda_out  <= addr_t[11];    
                        7'd17: scl      <= 1'b1;
                        7'd19: scl      <= 1'b0;
                        7'd20: sda_out  <= addr_t[10];    
                        7'd21: scl      <= 1'b1;
                        7'd23: scl      <= 1'b0;
                        7'd24: sda_out  <= addr_t[9];    
                        7'd25: scl      <= 1'b1;
                        7'd27: scl      <= 1'b0;
                        7'd28: sda_out  <= addr_t[8];     
                        7'd29: scl      <= 1'b1;
                        7'd31: scl      <= 1'b0;
                        7'd32: begin
                            sda_out <= 1'b1;
                            sda_dir <= 1'b0;
                                end                        
                        7'd33: scl      <= 1'b1;                        
                        7'd34: begin
                            st_done <= 1'd1;
                            if (sda_in) begin
                                i2c_ack <= 1'b1;
                            end
                        end
                        7'd35: begin
                            scl <= 1'b0;
                            cnt <= 7'b0;
                        end                                                                                                                                                                                                                                           
                    endcase
                end
                st_addr8: begin
                    case (cnt)
                        7'd0: begin
                            sda_dir <= 1'd1;
                            sda_out <= addr_t[7];
                        end
                        7'd1: scl       <= 1'b1;
                        7'd3: scl       <= 1'b0;
                        7'd4: sda_out   <= addr_t[6];   
                        7'd5: scl       <= 1'b1;
                        7'd7: scl       <= 1'b0;
                        7'd8: sda_out   <= addr_t[5];                         
                        7'd9: scl       <= 1'b1;    
                        7'd11: scl      <= 1'b0;
                        7'd12: sda_out  <= addr_t[4];    
                        7'd13: scl      <= 1'b1;
                        7'd15: scl      <= 1'b0;
                        7'd16: sda_out  <= addr_t[3];    
                        7'd17: scl      <= 1'b1;
                        7'd19: scl      <= 1'b0;
                        7'd20: sda_out  <= addr_t[2];    
                        7'd21: scl      <= 1'b1;
                        7'd23: scl      <= 1'b0;
                        7'd24: sda_out  <= addr_t[1];    
                        7'd25: scl      <= 1'b1;
                        7'd27: scl      <= 1'b0;
                        7'd28: sda_out  <= addr_t[0];     
                        7'd29: scl      <= 1'b1;
                        7'd31: scl      <= 1'b0;
                        7'd32: begin
                            sda_out <= 1'b1;
                            sda_dir <= 1'b0;
                                end                        
                        7'd33: scl      <= 1'b1;                        
                        7'd34: begin
                            st_done <= 1'd1;
                            if (sda_in) begin
                                i2c_ack <= 1'b1;
                            end
                        end
                        7'd35: begin
                            scl <= 1'b0;
                            cnt <= 7'b0;
                        end                                                                                                                                                                                                                                           
                    endcase
                end
                st_data_wr: begin
                    case (cnt)
                        7'd0: begin
                            sda_dir <= 1'd1;
                            sda_out <= data_wr_t[7];
                        end
                        7'd1: scl       <= 1'b1;
                        7'd3: scl       <= 1'b0;
                        7'd4: sda_out   <= data_wr_t[6];   
                        7'd5: scl       <= 1'b1;
                        7'd7: scl       <= 1'b0;
                        7'd8: sda_out   <= data_wr_t[5];                         
                        7'd9: scl       <= 1'b1;    
                        7'd11: scl      <= 1'b0;
                        7'd12: sda_out  <= data_wr_t[4];    
                        7'd13: scl      <= 1'b1;
                        7'd15: scl      <= 1'b0;
                        7'd16: sda_out  <= data_wr_t[3];    
                        7'd17: scl      <= 1'b1;
                        7'd19: scl      <= 1'b0;
                        7'd20: sda_out  <= data_wr_t[2];    
                        7'd21: scl      <= 1'b1;
                        7'd23: scl      <= 1'b0;
                        7'd24: sda_out  <= data_wr_t[1];    
                        7'd25: scl      <= 1'b1;
                        7'd27: scl      <= 1'b0;
                        7'd28: sda_out  <= data_wr_t[0];     
                        7'd29: scl      <= 1'b1;
                        7'd31: scl      <= 1'b0;
                        7'd32: begin
                            sda_out <= 1'b1;
                            sda_dir <= 1'b0;
                                end                        
                        7'd33: scl      <= 1'b1;                        
                        7'd34: begin
                            st_done <= 1'd1;
                            if (sda_in) begin
                                i2c_ack <= 1'b1;
                            end
                        end
                        7'd35: begin
                            scl <= 1'b0;
                            cnt <= 7'b0;
                        end                                                                                                                                                                                                                                           
                    endcase
                end
                st_addr_rd: begin
                    case (cnt)
                        7'd0: begin
                            sda_dir <= 1'd1;
                            sda_out <= 1'd1;
                        end
                        7'd1: scl       <= 1'b1;
                        7'd2: sda_out   <= 1'd0;
                        7'd3: scl       <= 1'b0;
                        7'd4: sda_out   <= SLAVE_ADDR[6];   
                        7'd5: scl       <= 1'b1;
                        7'd7: scl       <= 1'b0;
                        7'd8: sda_out   <= SLAVE_ADDR[5];                         
                        7'd9: scl       <= 1'b1;    
                        7'd11: scl      <= 1'b0;
                        7'd12: sda_out  <= SLAVE_ADDR[4];    
                        7'd13: scl      <= 1'b1;
                        7'd15: scl      <= 1'b0;
                        7'd16: sda_out  <= SLAVE_ADDR[3];    
                        7'd17: scl      <= 1'b1;
                        7'd19: scl      <= 1'b0;
                        7'd20: sda_out  <= SLAVE_ADDR[2];    
                        7'd21: scl      <= 1'b1;
                        7'd23: scl      <= 1'b0;
                        7'd24: sda_out  <= SLAVE_ADDR[1];    
                        7'd25: scl      <= 1'b1;
                        7'd27: scl      <= 1'b0;
                        7'd28: sda_out  <= SLAVE_ADDR[0];
                        7'd29: scl      <= 1'b1;
                        7'd31: scl      <= 1'b0;
                        7'd32: sda_out  <= 1'd1;                       
                        7'd33: scl      <= 1'b1;
                        7'd35: scl      <= 1'b0;                        
                        7'd36: begin
                            sda_out <= 1'b1;
                            sda_dir <= 1'b0;
                                end                        
                        7'd37: scl      <= 1'b1;                        
                        7'd38: begin
                            st_done <= 1'd1;
                            if (sda_in) begin
                                i2c_ack <= 1'b1;
                            end
                        end
                        7'd39: begin
                            scl <= 1'b0;
                            cnt <= 7'b0;
                        end                                                                                                                                                                                                                                           
                    endcase
                end
                st_data_rd: begin                 //sda的传递在下降沿进行，通过data_rd_t来接受，如果也在下降沿的话，那么data_rd_t就读不到当前的值（非阻塞赋值同步变化），因此慢一拍
                    case (cnt)
                        7'd0: sda_dir <= 1'd0;
                        7'd1: begin
                            scl          <= 1'b1;
                            data_rd_t[7] <= sda_in;
                        end
                        7'd3: scl        <= 1'b0;
                        7'd5: begin
                            scl          <= 1'b1;
                            data_rd_t[6] <= sda_in;
                        end
                        7'd7: scl        <= 1'b0;
                        7'd9: begin
                            scl          <= 1'b1;
                            data_rd_t[5] <= sda_in;
                        end  
                        7'd11: scl       <= 1'b0;
                        7'd13: begin
                            scl          <= 1'b1;
                            data_rd_t[4] <= sda_in;
                        end
                        7'd15: scl       <= 1'b0;
                        7'd17: begin
                            scl          <= 1'b1;
                            data_rd_t[3] <= sda_in;
                        end
                        7'd19: scl       <= 1'b0;
                        7'd21: begin
                            scl          <= 1'b1;
                            data_rd_t[2] <= sda_in;
                        end
                        7'd23: scl       <= 1'b0;
                        7'd25: begin
                            scl          <= 1'b1;
                            data_rd_t[1] <= sda_in;
                        end
                        7'd27: scl       <= 1'b0;
                        7'd29: begin
                            scl          <= 1'b1;
                            data_rd_t[0] <= sda_in;
                        end
                        7'd31: scl       <= 1'b0;
                        7'd32: begin
                            sda_out <= 1'b1;
                            sda_dir <= 1'b1;
                        end                        
                        7'd33: scl      <= 1'b1;                        
                        7'd34: st_done <= 1'd1;
                        7'd35: begin
                            scl <= 1'b0;
                            cnt <= 7'b0;
                            i2c_data_r <= data_rd_t;
                        end                                                                                                                                                                                                                                           
                    endcase
                end
                st_stop:begin
                    case (cnt)
                        7'd0: begin
                            sda_dir <= 1'b1;
                            sda_out <= 1'd0;
                        end
                        7'd1:  scl     <= 1'd1;
                        7'd3:  sda_out <= 1'd1;
                        7'd15: st_done <= 1'd1;
                        7'd16: begin
                            cnt      <= 7'd0;
                            i2c_done <= 1'd1;
                        end
                    endcase
                end
            endcase
        end
    end
endmodule