if {[file exists "work"]} {vdel -all -lib work}
vlib work
vmap work work
#cd F://xlinix/xlinix_project/e2prom/sim

# 工程路径
set WORK_HOME "F://xlinix/xlinix_project/e2prom"

#新版本vlog编译命令
vlog -work work -O0 $WORK_HOME/dut/*.v  $WORK_HOME/sim/*.v  

#旧版本vlog编译命令
#vlog $WORK_HOME/dut/*.v

#//vlog $WORK_HOME/sim/*.v

# 2020.4版本仿真命令
vsim -voptargs=+acc work.tb_top_e2prom

#旧版本vsim仿真命令
#vsim -novopt work.tb_flow_led

#添加波形
view wave
delete wave *   
add wave -position insertpoint \
tb_top_e2prom/u_top_e2prom/ *\
tb_top_e2prom/u_EEPROM_AT24C64/ * 

# 波形格式配置：时间单位纳秒，信号名宽度适配，美观清晰
configure wave -timelineunits ns
configure wave -signalnamewidth 1

# 双保险运行仿真，先跑30us看完整流水灯效果，再跑全部
run -all

# 仿真结束后全屏缩放波形，必显示完整波形，顺序绝对正确
wave zoom full