## I2C原理

![a656f998c0a8dc196f87b5313bc38900](https://raw.githubusercontent.com/Wudinghui/blogImage/main/a656f998c0a8dc196f87b5313bc38900.jpg)

一般情况从器件保持关闭状态，为高阻态，此时上拉电阻使得线路保持高电平，当主机发出地址和从器件地址相同时，从器件保持低电平，拉低线路，从而给主机一个应答

## I2C协议

![cf86ba7cd940d648b18df75f1a0911b5](https://raw.githubusercontent.com/Wudinghui/blogImage/main/cf86ba7cd940d648b18df75f1a0911b5.jpg)

SDA的变换只能在SCL为0时进行变化（除了起始和停止），一开始SDA保持高电平，起始时拉低，然后再SCL为低电平时进行数据的变化，传输结束后拉低，作为有效应答，完成后SDA保持高电平作为停止信号

注意：

只有仿真才能用#，而硬件里面没有延时这个指令，只能通过计数器来进行时钟的反转

## 对于状态机波形图的思路

由于本实验状态机有8个情况且信号很多，可以画出他们中间相同的地方（每个状态都传输8个字节），这样能节省时间的同时，也能较好的看出信号之间的关系
![20260128164210](https://raw.githubusercontent.com/Wudinghui/blogImage/main/20260128164210.png)

## 仿真测试

![20260128164508](https://raw.githubusercontent.com/Wudinghui/blogImage/main/20260128164508.png)

由于数据的写入需要时间（5ms）因此左边三次是写入，读出不需要时间等待，右边为读出
![20260128164713](https://raw.githubusercontent.com/Wudinghui/blogImage/main/20260128164713.png)

sda的输入和输出状态改变的过程中，会出现短暂的亚稳态，不影响功能

最后上板测试，结果正确，后续将改变输入的值重新进行多次测试
