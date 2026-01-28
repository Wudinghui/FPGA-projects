module top_e2prom (
    input  sys_clk,
    input  sys_rst_n,
    output led,
    output iic_scl,
    inout  iic_sda
);
    parameter CLK_FREQ   = 29'd50_000_000;
    parameter I2C_FERQ   = 18'd250_000;
    parameter SLAVE_ADDR = 7'b1010000;
    parameter L_TIME     = 17'd125_000;
    parameter MAX_BYTE   = 16'd3;


    //e2prom_rw信号
    wire    [7: 0]  i2c_data_r;
    wire            i2c_ack;
    wire            i2c_done;
    wire            i2c_exec;
    wire            bit_ctrl;
    wire            i2c_rh_wl;
    wire    [15: 0] i2c_addr;
    wire    [7: 0]  i2c_data_w;
    wire            rw_down;
    wire            rw_result;

    //i2c_dri信号
    //wire            i2c_exec;
    //wire            bit_ctrl;
    //wire            i2c_rh_wl;
    //wire            i2c_addr;
    //wire            i2c_data_w;
    //wire            i2c_data_r;
    //wire            i2c_done;
    //wire            i2c_ack;
    //wire            scl;
    wire              dir_clk;
    //wire            sda;

    //rw_result_led信号
    //wire rw_result;
    //wire rw_down;


    e2prom_rw #(
        .MAX_BYTE       (MAX_BYTE)
    )u_e2prom_rw(
        .i2c_data_r     (i2c_data_r),
        .i2c_ack        (i2c_ack),
        .i2c_done       (i2c_done),
        .i2c_exec       (i2c_exec),
        .bit_ctrl       (bit_ctrl),
        .i2c_rh_wl      (i2c_rh_wl),
        .i2c_addr       (i2c_addr),
        .i2c_data_w     (i2c_data_w),
        .rw_down        (rw_down),
        .rw_result      (rw_result),
        .clk            (dir_clk),
        .rst_n          (sys_rst_n)       
    );

    i2c_dri #(
        .CLK_FREQ    (CLK_FREQ),
        .I2C_FERQ    (I2C_FERQ),
        .SLAVE_ADDR  (SLAVE_ADDR)
    ) u_i2c_dri(
        .i2c_exec    (i2c_exec),   
        .bit_ctrl    (bit_ctrl),
        .i2c_rh_wl   (i2c_rh_wl),
        .i2c_addr    (i2c_addr),
        .i2c_data_w  (i2c_data_w),
        .i2c_data_r  (i2c_data_r),
        .i2c_done    (i2c_done),
        .i2c_ack     (i2c_ack),
        .scl         (iic_scl),
        .dir_clk     (dir_clk),
        .sda         (iic_sda),
        .clk         (sys_clk),
        .rst_n       (sys_rst_n)
    );

    rw_result_led #(
        .L_TIME     (L_TIME)
    ) u_rw_result_led(
        .rw_result  (rw_result),
        .rw_down    (rw_down),
        .clk        (dir_clk),
        .rst_n      (sys_rst_n),
        .led        (led)
    );

endmodule