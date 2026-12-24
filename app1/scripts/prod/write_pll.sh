#!/bin/sh

# Write PLL Data
# Arguments: Reg_Addr, Data

if [ $# -ne 2 ]; then
   echo Bad number of arguments: Received: $#, Expected: 2
   echo usage: write_pll.sh PLL_Reg_Addr Data
   exit 1
fi 

GPIO_CLK=44
GPIO_DATA=46
GPIO_ENX=45

GPIO_OUT=0x203
GPIO_IN=0
GPIO_ON=1
GPIO_OFF=0
GPIO_OUT_DATA_SHIFT=1
GPIO_IN_DATA_SHIFT=0
gpio_out_on=$(( $GPIO_ON << $GPIO_OUT_DATA_SHIFT ))     # 0x2
gpio_out_off=$(( $GPIO_OFF << $GPIO_OUT_DATA_SHIFT ))   # 0x0 

gpios_base=0x1000000
gpio_space=0x1000

gpio_data_loc=4

# Set ohysical addresses corresponding to GPIOs 44, 46, 45
gpio_spi_clk_addr=$(($gpios_base + $GPIO_CLK * $gpio_space))
gpio_spi_data_addr=$(($gpios_base + $GPIO_DATA * $gpio_space))
gpio_spi_enx_addr=$(($gpios_base + $GPIO_ENX * $gpio_space))

# Configure 3 GPIOs as Output for Write
devmem $gpio_spi_clk_addr 32 $GPIO_OUT
devmem $gpio_spi_data_addr 32 $GPIO_OUT
devmem $gpio_spi_enx_addr 32 $GPIO_OUT

reg_addr=$1
data=$2

echo Write PLL: RegAddr = $reg_addr , data = $data

# echo "out" > /sys/class/gpio/gpio44/direction
# echo "out" > /sys/class/gpio/gpio46/direction
# echo "out" > /sys/class/gpio/gpio45/direction

# function to write one bit to PLLs through "spi-gpios" interface
spi_write_bit () {
   local write_bit=$(( $1 << $GPIO_OUT_DATA_SHIFT ))

   devmem $(($gpio_spi_data_addr + $gpio_data_loc)) 32 $write_bit
   devmem $(($gpio_spi_clk_addr + $gpio_data_loc)) 32 $gpio_out_on
   devmem $(($gpio_spi_clk_addr + $gpio_data_loc)) 32 $gpio_out_off

   # echo DEBUG: write $1
}

# function to write one bit to PLLs using GPIO /sys/class APIs
spi_sys_write_bit () {
   local write_bit=$1   # 0 or 1

   # Data , Clk = 1, Clk = 0
   echo $write_bit > /sys/class/gpio/gpio46/value
   echo 1 > /sys/class/gpio/gpio44/value
   echo 0 > /sys/class/gpio/gpio44/value

   # DEBUG: Set bit to 0 after write completion
   echo 0 > /sys/class/gpio/gpio46/value

   # echo DEBUG: write $1
}


# 0. 1 Clock to start the process
# echo 1 > /sys/class/gpio/gpio44/value
# echo 0 > /sys/class/gpio/gpio44/value
devmem $(($gpio_spi_clk_addr + $gpio_data_loc)) 32 $gpio_out_on
devmem $(($gpio_spi_clk_addr + $gpio_data_loc)) 32 $gpio_out_off

# 1. ENX = 0 (Clk and Data Init ???)
devmem $(($gpio_spi_enx_addr + $gpio_data_loc)) 32 $gpio_out_off
# echo 0 > /sys/class/gpio/gpio45/value

# 2. First Data bit is undefined - use 0  , , Clck = 1, Clk = 0
spi_write_bit $GPIO_OFF
# spi_sys_write_bit $GPIO_OFF

# 3. Write indication bit (0), Clck = 1, Clk = 0
spi_write_bit $GPIO_OFF
# spi_sys_write_bit $GPIO_OFF

# 4. Write address (7 bits, msb first), Clck = 1, Clk = 0 for each bit
# for i in {0..6}; do
for i in $(seq 6 -1 0);
do
   addr_bit=$((($reg_addr >> $i) & 0x1))
   # echo DEBUG: addr_bit = $addr_bit

   spi_write_bit $addr_bit

   # spi_sys_write_bit $addr_bit
done

# 5. Write 16 bit data (msb first), Clck = 1, Clk = 0 for each bit
for i in $(seq 15 -1 0);
do
   data_bit=$((($data >> $i) & 0x1))
   # echo DEBUG: data_bit = $data_bit

   spi_write_bit $data_bit

   # spi_sys_write_bit $data_bit

done

# 6. Set ENX to 1, Data = 0 , Clck - ?
devmem $(($gpio_spi_enx_addr + $gpio_data_loc)) 32 $gpio_out_on
devmem $(($gpio_spi_data_addr + $gpio_data_loc)) 32 $gpio_out_off

# echo 1 > /sys/class/gpio/gpio45/value
# echo 0 > /sys/class/gpio/gpio46/value

# 7. 1 Clock to finish the process
# echo 1 > /sys/class/gpio/gpio44/value
# echo 0 > /sys/class/gpio/gpio44/value
devmem $(($gpio_spi_clk_addr + $gpio_data_loc)) 32 $gpio_out_on
devmem $(($gpio_spi_clk_addr + $gpio_data_loc)) 32 $gpio_out_off








