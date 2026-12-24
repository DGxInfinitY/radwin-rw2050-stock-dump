#!/bin/sh

# Init GPIOs
# echo 44 > /sys/class/gpio/export
# echo 46 > /sys/class/gpio/export
# echo 45 > /sys/class/gpio/export
# echo "out" > /sys/class/gpio/gpio44/direction
# echo "out" > /sys/class/gpio/gpio46/direction
# echo "out" > /sys/class/gpio/gpio45/direction

# Init PLL Regs
/app/scripts/prod/write_pll.sh 0x00 0xBEFB
/app/scripts/prod/write_pll.sh 0x01 0x4064
/app/scripts/prod/write_pll.sh 0x02 0x9055
/app/scripts/prod/write_pll.sh 0x03 0x2D02
/app/scripts/prod/write_pll.sh 0x04 0xACBF
/app/scripts/prod/write_pll.sh 0x05 0xACBF
/app/scripts/prod/write_pll.sh 0x06 0x0028
/app/scripts/prod/write_pll.sh 0x07 0x0028
/app/scripts/prod/write_pll.sh 0x08 0xFF00
/app/scripts/prod/write_pll.sh 0x09 0x8220
/app/scripts/prod/write_pll.sh 0x0a 0x0202
/app/scripts/prod/write_pll.sh 0x0b 0xC800
/app/scripts/prod/write_pll.sh 0x12 0x2A80
/app/scripts/prod/write_pll.sh 0x13 0x0000
/app/scripts/prod/write_pll.sh 0x14 0x0000
/app/scripts/prod/write_pll.sh 0x15 0xC000
/app/scripts/prod/write_pll.sh 0x16 0x0001
/app/scripts/prod/write_pll.sh 0x17 0x4900
/app/scripts/prod/write_pll.sh 0x1c 0xC840
/app/scripts/prod/write_pll.sh 0x1d 0x0000
/app/scripts/prod/write_pll.sh 0x1e 0x0005
/app/scripts/prod/write_pll.sh 0x1f 0x8E02
/app/scripts/prod/write_pll.sh 0x00 0xBEFB

# Init PLL Frequency to 1380MHz:
/app/scripts/prod/write_pll.sh 0x15 0x8000
/app/scripts/prod/write_pll.sh 0x0c 0X0E14
/app/scripts/prod/write_pll.sh 0x0d 0xC000
/app/scripts/prod/write_pll.sh 0x0e 0x0000
/app/scripts/prod/write_pll.sh 0x0f 0x0E16
/app/scripts/prod/write_pll.sh 0x10 0xC000
/app/scripts/prod/write_pll.sh 0x11 0x0000

#Set frequency to 1380
/app/scripts/prod/set_freq_batch.sh 1380




















