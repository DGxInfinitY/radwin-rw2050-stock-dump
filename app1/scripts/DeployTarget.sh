# ??? Location of the below dirs/scripts: part of rootfs or app squashfs (rootfs must be built to include correct passes in scripts!!!) :
# HWRev -> ???
# DefCalib -> /lib/firmware/IPQ4019/hw.1/
# 05-ota -> /etc/hotplug.d/iface/   ???
# odu-ko -> /app/   ???
# scripts -> /root/  or /app/scripts   ???  :
#    load-ko
#    coredump.sh
#    mount_app.sh  
#    create_cert
#    qcawifi.sh

#    oduComp
#    hw_rev
#    

#    dhcp
#    snmpd.conf
#    wireless
#    nginx.conf
#

# chmod a+x may be required for scripts

# oduCompIPQLinux  - /app  - /root/new_exe or just /root may be used for R&D ???
# systeminfo       - /app









# !!!!!!!!!!!!!!  mount must be part of some init (note - it doesn't work at preinit time but works a bit later
# mount /app to correct UBI volume and /common to rdw_common volume
# This is done from service
# echo "Mount Application Folder"
# [ -e "/root/mount_app.sh" ] || {
#     return 1
# }
# /root/mount_app.sh

echo "Deploy start" > /tmp/deploy_debug.txt

# Create links to Application libs in /lib
ln -s /app/libs/* /lib/

# copy new HOSTAPD to main dir
cp /app/libs/hostapd /usr/sbin/
chmod a+x /usr/sbin/hostapd

# Create /flashVolume... For now it is link to /usr/xenomai/lib - Shall be removed when SW is changed
mkdir -p  /usr/xenomai/lib
mkdir -p  /flashVolume/flashDisk/

mkdir -p  /flashVolume/flashDisk/HighLink
cp -r /app/HighLink/* /flashVolume/flashDisk/HighLink/

# Software Upgrade support - Copy device , combo and defaults from swu folder: "/mnt/rootfsX_data/cfg" if they exist
if [ -f "/merged_cfg/device.ini" ]; then
	# Software Upgrade is in process - copy files to correct location
	echo "Update device configuration after SWU" >> /tmp/deploy_debug.txt
	mv /merged_cfg/*evice*.ini     /flashVolume/flashDisk/HighLink/Config/Odu/
fi
sync

if [ -f "/merged_cfg/ComboBands.ini" ]; then
	# Software Upgrade is in process - copy files to correct location
	echo "Update Combo configuration after SWU" >> /tmp/deploy_debug.txt
	mv /merged_cfg/ComboBands.ini /flashVolume/flashDisk/HighLink/Config/Defaults/
fi
sync

if [ -f "/merged_cfg/Carrier1Defaults.ini" ]; then
	# Software Upgrade is in process - copy files to correct location
	echo "Update defaults configuration after SWU" >> /tmp/deploy_debug.txt
	mv /merged_cfg/*efaults*.ini   /flashVolume/flashDisk/HighLink/Config/Defaults/
fi
sync

#Below dir can be created at build
mkdir -p  /lib/firmware/ath10k/QCA99X0/hw2.0

# Link firmware
ln -s /app/firmware/codeswap.bin /lib/firmware/ath10k/QCA99X0/hw2.0/codeswap.bin
ln -s /app/firmware/firmware.bin /lib/firmware/ath10k/QCA99X0/hw2.0/firmware.bin
ln -s /app/firmware/otp.bin /lib/firmware/ath10k/QCA99X0/hw2.0/otp.bin

# Handle Calibration - AlexP

# First copy the default calibration files to Qualcomm firmware dir (for QCMBR)
cp /app/DefCalib/*.bin /lib/firmware/IPQ4019/hw.1/
sync


# Handle HW revision
cp ./app/scripts/hw_rev /etc/init.d/
/etc/init.d/hw_rev enable
sync
# read hw_rev from Flash:
/etc/init.d/hw_rev boot


# MOVED TO ODUCOMP
# Now Test if there is not calibration burned into this card and put the default 
# so there would be no issue with rt_modem initialization
# We check for specific pattern at start of file.
# if ! [ -n "`hexdump -x -n 2 /tmp/wifi1.caldata | grep 2f20`" ]; then
#	cp /app/DefCalib/boarddata_1.bin /tmp/wifi1.caldata
# fi

# TODO - Calibration MUST be burned before running oduComp
ln -s /tmp/wifi1.caldata /lib/firmware/ath10k/QCA99X0/hw2.0/board.bin
# cp /app/firmware/hw2.0/board.bin /lib/firmware/ath10k/QCA99X0/hw2.0/board.bin

# Copy oduComp to /etc/init.d   or link
cp /app/scripts/oduComp /etc/init.d/
# ln -s /app/scripts/oduComp /etc/init.d/oduComp
chmod a+x /etc/init.d/oduComp

# Copy network to /etc/init.d
cp /app/scripts/network /etc/init.d/
chmod a+x /etc/init.d/network

# /etc/init.d/oduComp enable



/etc/init.d/dnsmasq disable

# Copy snmpd.conf
rm /etc/snmp/snmpd.conf
cp /app/scripts/snmpd.conf /etc/snmp/
sync

# Copy dhcp
rm /etc/config/dhcp
cp /app/scripts/dhcp /etc/config/
chmod a+x /etc/config/dhcp

# run wireless_config and copy the result to /etc/config/wireless
cp /app/scripts/wireless_config /tmp/
chmod a+x /tmp/wireless_config
rm /etc/config/wireless
/tmp/wireless_config > /etc/config/wireless

#cp /app/scripts/wireless /etc/config/
chmod a+x /etc/config/wireless
sync

# Wifi driver initialization script modifications
# ??? - Do we need this - or it is part of build
# rm /lib/wifi/qcawifi.sh
cp /app/scripts/qcawifi.sh /lib/wifi/
chmod a+x /lib/wifi/qcawifi.sh

cp /app/scripts/update_smp_affinity.sh /lib/
chmod a+x /lib/update_smp_affinity.sh

sync

# Snmp
rm -rf /etc/default/snmpd

cp /app/scripts/snmpd_defaults /etc/default/

cp /app/scripts/snmpd /etc/init.d/
sync

# Nginx Configuration
cp /app/scripts/nginx.conf /etc/nginx/
cp /app/scripts/nginx_both.conf /etc/nginx/nginx_both.conf
cp /app/scripts/nginx_http.conf /etc/nginx/nginx_http.conf
cp /app/scripts/nginx_https.conf /etc/nginx/nginx_https.conf
cp /app/scripts/nginx_https_strict.conf /etc/nginx/nginx_https_strict.conf

cp /app/scripts/index_redir.html /www/index_redir.html
cp /app/scripts/index_redir_https.html /www/index_redir_https.html

# TBD - ?????
cp /app/scripts/network_config /tmp/
chmod a+x /tmp/network_config
/tmp/network_config

# Currently used for file log
cp /app/scripts/system.sh /tmp/
chmod a+x /tmp/system.sh
/tmp/system.sh

# make /root basedir (probably not needed)
mkdir -p /root

# Create folder for WEB logs/temp - corresponding writable files from /app/flask/.. are links
# TODO - location can be changed to /tmp
mkdir -p /common/flask/FlaskServer/FlaskServer/temp

# set rdw-lcs service 
cp /app/rdw-python/rdw_lcs/ulc_service /etc/init.d/rdw-lcs
chmod a+x /etc/init.d/rdw-lcs

# Add cli user home folder
mkdir -p /home/cli

#/etc/init.d/rdw-lcs enable
# We're done
echo "Deploy done" >> /tmp/deploy_debug.txt
