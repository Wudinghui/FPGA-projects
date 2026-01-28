`timescale 1ns/1ns

module tb_top_e2prom ();
    reg  sys_clk;
    reg  sys_rst_n;
    wire led;
    wire iic_scl;
    wire iic_sda;

    parameter T = 20;

    always #(T / 2) sys_clk = ~ sys_clk;

    initial begin
        sys_clk <= 1'd0;
        sys_rst_n <= 1'd0;
        #(T + 1)
        sys_rst_n <= 1'd1;
    end

    pullup (iic_sda);

    top_e2prom u_top_e2prom(
        .sys_clk        (sys_clk),
        .sys_rst_n      (sys_rst_n),
        .led            (led),
        .iic_scl        (iic_scl),
        .iic_sda        (iic_sda)
    );

    EEPROM_AT24C64 u_EEPROM_AT24C64(
        .scl     (iic_scl),
        .sda     (iic_sda)
    );
endmodule