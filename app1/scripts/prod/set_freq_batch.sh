#!/bin/sh

if [ $# -ne 1 ]; then
   echo Bad number of arguments: Received: $#, Expected: 1 - frequency in MHz
   echo usage: set_freq.sh frequency
   exit 1
fi 

/app/scripts/prod/write_pll.sh 0x15 0x8000

if [ "$1" -eq 2120 ]; then
echo Set frequency to 2120MHz
./write_pll.sh 0x0c 0x0B18
./write_pll.sh 0x0d 0x1555
./write_pll.sh 0x0e 0x5500
./write_pll.sh 0x0f 0x0B18
./write_pll.sh 0x10 0x1555
./write_pll.sh 0x11 0x5500
fi

if [ "$1" -eq 2400 ]; then
echo Set frequency to 2400MHz
./write_pll.sh 0x0c 0x0C98
./write_pll.sh 0x0d 0x0000
./write_pll.sh 0x0e 0x0000
./write_pll.sh 0x0f 0x0C98
./write_pll.sh 0x10 0x0000
./write_pll.sh 0x11 0x0000
fi

if [ "$1" -eq 1450 ]; then
echo Set frequency to 1450MHz
./write_pll.sh 0x0c 0x0F14
./write_pll.sh 0x0d 0x3555
./write_pll.sh 0x0e 0x5500
./write_pll.sh 0x0f 0x0F14
./write_pll.sh 0x10 0x3555
./write_pll.sh 0x11 0x5500
fi

if [ "$1" -eq 1380 ]; then
echo Set frequency to 1380MHz
/app/scripts/prod/write_pll.sh 0x15 0x8000
/app/scripts/prod/write_pll.sh 0x0c 0X0E14
/app/scripts/prod/write_pll.sh 0x0d 0xC000
/app/scripts/prod/write_pll.sh 0x0e 0x0000
/app/scripts/prod/write_pll.sh 0x0f 0x0E16
/app/scripts/prod/write_pll.sh 0x10 0xC000
/app/scripts/prod/write_pll.sh 0x11 0x0000
fi


/app/scripts/prod/write_pll.sh 0x15 0xC000


