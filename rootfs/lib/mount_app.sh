#!/bin/sh
# Vladi: Mount correct application volume to /app

echo "mount app"

# Squashfs mount

local app_str="ubi_rootfs"
local app_num=1
local app="app1"
local found=0
local ubi_app_vol=2

set -- $(cat /proc/cmdline)

for x in "$@"; do
	case "$x" in
	 (*$app_str*)
	 # $app_str*)
	 app_num="${x#*$app_str}"
	 app="app"$app_num
	 echo "Mount $app volume"
	 found=1
	 ;;
	esac
done 
if [ $found -eq 0 ]; then
	echo "Mount Default volume: $app "
fi

#Set ubi_vol number for corect ubiblock usage. Later UBI vol num can be received from volume name (ubi_rootfsX) - shall be implemented
ubi_app_vol=$((($app_num-1)*3+2))

# Create block device and Mount RDW App as Squashfs
ubiblock -c /dev/ubi0_$ubi_app_vol
                                                    
# Mount correct application Volume to /app           
mount -t squashfs -r /dev/ubiblock0_$ubi_app_vol /app
                     
# Mount Common folder                     
mkdir -p /common
mount -t ubifs ubi0:rdw_common /common

# Create SWU folder on flash
mkdir -p /common/swu/img

# Create overlay FS for APP
mkdir -p /common/app
mount -t overlayfs -o lowerdir=/app,upperdir=/common/app overlayfs /app

# Let's put some configuration that will keep the filesystem more persistent
# 100 - memory can be about 1 sec in cache till written to flash  
# 100 - the sync process that syncs will wake up each 1 sec
# 5% of memory can be filled with dirty pages
# 10% Not sure what this is... taken from example 
echo 100 > /proc/sys/vm/dirty_expire_centisecs
echo 100 > /proc/sys/vm/dirty_writeback_centisecs
echo 5 > /proc/sys/vm/dirty_background_ratio
echo 10 > /proc/sys/vm/dirty_ratio

