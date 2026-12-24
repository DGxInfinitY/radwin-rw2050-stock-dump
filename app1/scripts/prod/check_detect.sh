#!/bin/sh


GPIO_PLL_LOCK_DETECT=47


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

# Set ohysical addresses corresponding to GPIOs 47
gpio_pll_lock_addr=$(($gpios_base + $GPIO_PLL_LOCK_DETECT * $gpio_space))

# Configure 3 GPIOs as Output for Write
devmem $gpio_pll_lock_addr 32 $GPIO_IN

devmem $(($gpio_pll_lock_addr + $gpio_data_loc)) 32









