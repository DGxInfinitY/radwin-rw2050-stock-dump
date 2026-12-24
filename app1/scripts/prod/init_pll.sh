#!/bin/sh

# Init GPIOs
# echo 44 > /sys/class/gpio/export
# echo 46 > /sys/class/gpio/export
# echo 45 > /sys/class/gpio/export
# echo "out" > /sys/class/gpio/gpio44/direction
# echo "out" > /sys/class/gpio/gpio46/direction
# echo "out" > /sys/class/gpio/gpio45/direction

# Init PLL Regs
./write_pll.sh 0x00 0xBEFB
./write_pll.sh 0x01 0x4064
./write_pll.sh 0x02 0x9055
./write_pll.sh 0x03 0x2D02
./write_pll.sh 0x04 0xACBF
./write_pll.sh 0x05 0xACBF
./write_pll.sh 0x06 0x0028
./write_pll.sh 0x07 0x0028
./write_pll.sh 0x08 0xFF00
./write_pll.sh 0x09 0x8220
./write_pll.sh 0x0a 0x0202
./write_pll.sh 0x0b 0xC800
./write_pll.sh 0x12 0x2A80
./write_pll.sh 0x13 0x0000
./write_pll.sh 0x14 0x0000
./write_pll.sh 0x15 0xC000
./write_pll.sh 0x16 0x0001
./write_pll.sh 0x17 0x4900
./write_pll.sh 0x1c 0xC840
./write_pll.sh 0x1d 0x0000
./write_pll.sh 0x1e 0x0005
./write_pll.sh 0x1f 0x8E02
./write_pll.sh 0x00 0xBEFB

# Init PLL Frequency to 2120MHz:
./write_pll.sh 0x0c 0x0B18
./write_pll.sh 0x0d 0x1555
./write_pll.sh 0x0e 0x5500
./write_pll.sh 0x0f 0x0B18
./write_pll.sh 0x10 0x1555
./write_pll.sh 0x11 0x5500

#Set frequency to 2120
./set_freq.sh 2120















