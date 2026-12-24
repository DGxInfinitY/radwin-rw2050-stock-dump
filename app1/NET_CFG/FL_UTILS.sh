#!/bin/sh

# These Are utility functions to handle
# All Related information that will be stored
# directly on FLASH using MD5 Checksums


# Definitions to be used 

ART_MTDBLOCK=$(cat /proc/mtd | grep 0:ART | cut -d ":" -f1 | sed s/mtd/mtdblock/)


# Sizes of sections in the CAL partitionin Dwords units (32 bytes)
ART_WIFI_CAL_START=128
ART_RDW_CAL_START=640
ART_CAL_SIZE=377

# Sizes of HW Revision section in the CAL partition
ART_HW_REV_START=6400
ART_HW_REV_SIZE=1792

# Sizes of R/W information such as IP in the CAL partition
ART_IP_MAIN_START=8192
ART_IP_ALT_START=12288
ART_IP_SIZE=1792 # This can be increased up to 4096 (block size - 128K)

# Function: file_csum_test
# Arguments:
# $1 - File containing the information in specific format (see below) + checksum at the end to test
# $2 - [Optional] - File to copy the information to without the checksum line
# Return Value:
# 0 - Success i.e. checksum written in file matches the checksum calculated on the information 
# 1 - Checksum could not be calculated
# 2 - Checksums do not match
# Appendix - File Format example:

# ipaddr=10.0.0.120
# netmask=255.255.255.0
# ip6assign=60
# gateway=10.0.0.1
# vlan=0
# 517e554c6c02208cd35e2f49d4c33075
file_csum_test() {
	local in_file=$1
	local out_file=$2


	if [ ! -f $in_file ]; then
	    echo ">>> Error: File to check does not exist"
	    return 1
	fi

	local random_file="/tmp/$(basename $0).$$.tmp"
	
	cat /dev/null > $random_file
	cond=running
	
	while IFS= read -r line; do
		if [ "$cond" = "running" ]; then
			case "$line" in
			*=*)
				echo $line
				echo $line >> $random_file
				;;
			*)
				md5_crc=${line//[[:alpha:]]/}
				cond=stop
			esac
		fi
	done < $in_file
	
	if [ ! -s $random_file ]; then
	    echo ">>> Error: Could not calculate checksum"
	    return 1
	fi
	dirty=`md5sum $random_file | cut -d ' ' -f1`
	md5_calc=${dirty//[[:alpha:]]/} 
	if [ $md5_calc = $md5_crc ]; then
		echo ">>> checksum is OK"
		if [ $# -eq 2 ]; then
			mv $random_file $out_file
		else
			rm -f $random_file
		fi
		
		return 0
	else
		echo ">>> checksum is corrupted!"
		echo read $md5_crc
		echo calc $md5_calc
		rm -f $random_file
		return 1
	fi

}

# Function: file_create_from_flash_tr
# Arguments:
# $1 - if device e.g. /dev/mtdblock8
# $2 - start offset in dwords
# $3 - Size in dwords
# $4 - File to copy information to
# Return Value:
# 0 - Success 
# 1 - fail
file_create_from_flash_tr()
{
	if [ $# != 4 ]; then
		return 1
	fi

	if [ -f $2 ]; then
	    echo ">>> Warning: Output file already exists, overwriting"
	    echo /dev/null >> $4
	fi

	dd if=$1 bs=32 count=$3 skip=$2 2> /dev/null | tr -d '\377' > $4

	if [ $? -eq 0 -a -f $4 ]; then
		return 0
	else
		echo ">>> Reading from $1 offset: $2 Size: $3 to $4 Failed"
		return 1
	fi
	
}

# Function: file_write_to_flash_tr
# Arguments:
# $1 - output device e.g. /dev/mtdblock8
# $2 - start offset in dwords
# $3 - File which we copy to flash
# Return Value:
# 0 - Success 
# 1 - fail
file_write_to_flash_tr()
{
	local status=1
	if [ ! -f $3 ]; then
	    echo ">>> Error: File $3 does not exist"
		return $status
	fi

	local random_file="/tmp/$(basename $0).$$.tmp"

	# copy content of the file
	cat $3 > $random_file

	# compute and add MD5 checksum to the end of file
	md5sum $random_file | cut -d ' ' -f1 >> $random_file

	let file_sz=$(wc -c $random_file | cut -d " " -f1)
	file_blk_sz=$(($file_sz / 32 + 1)) 


	dd if=$random_file of=$1 bs=32 count=$file_blk_sz seek=$2 2> /dev/null

	if [ $? -eq 0 ]; then
		status=0
	else
		echo ">>> Writing to $1 from $3 offset: $2 Size: $file_sz Failed"
		status=1
	fi

	rm -rf $random_file
	return $status
}


# Unit Tests
UT_TEST_READ()
{
	file_create_from_flash_tr /dev/$ART_MTDBLOCK $ART_IP_MAIN_START $ART_IP_SIZE /tmp/ut_read_ip1.txt
	if [ $? -eq 1 ]; then
		echo ">>> Failed Unit Test of IP[1] Flash->FILE"
	fi	
	
	file_csum_test /tmp/ut_read_ip1.txt /tmp/alex1

	if [ $? -eq 1 ]; then
		echo ">>> Failed Checksun on IP Info [1]"
	fi

	file_create_from_flash_tr /dev/$ART_MTDBLOCK $ART_IP_ALT_START $ART_IP_SIZE /tmp/ut_read_ip2.txt
	if [ $? -eq 1 ]; then
		echo ">>> Failed Unit Test of IP[2] Flash->FILE"
	fi	
	file_csum_test /tmp/ut_read_ip2.txt


	if [ $? -eq 1 ]; then
		echo ">>> Failed Checksun on IP Info [2]"
	fi


	file_create_from_flash_tr  /dev/$ART_MTDBLOCK $ART_HW_REV_START $ART_HW_REV_SIZE /tmp/ut_read_hw_rev.txt
	if [ $? -eq 1 ]; then
		echo ">>> Failed Unit Test of HW Revision Flash->FILE"
	fi

	file_csum_test /tmp/ut_read_hw_rev.txt

	if [ $? -eq 1 ]; then
		echo ">>> Failed Checksun on HW Revision"
	fi
}

UT_TEST_WRITE()
{
	# Test IP Write
 	local result1=$(file_write_to_flash_tr /dev/$ART_MTDBLOCK $ART_IP_MAIN_START /tmp/ut_write_ip.txt)
	local result2=$(file_write_to_flash_tr /dev/$ART_MTDBLOCK $ART_IP_ALT_START /tmp/ut_write_ip.txt)

	#Test HW Revision
}

# Argument - offset where to put ZERO 
UT_TEST_BAD_CSUM()
{
	dd if=/dev/zero of=/dev/$ART_MTDBLOCK bs=32 count=1 seek=$1 2> /dev/null
}

###############
# General
###############

ART_ST()
{
	echo "ART Partition"
	echo "Size Offset"
	echo "WIFI Cal. Offset: 	$ART_WIFI_CAL_START"
	echo "Backhaul Cal. Offset:	$ART_RDW_CAL_START"
	echo "HW Revision Offset:	$ART_HW_REV_START"
	echo "IP Main block Offset:	$ART_IP_MAIN_START"
	echo "IP Alt. block Offset:	$ART_IP_ALT_START"
}

ART_DEL_CAL()
{
	dd if=/dev/zero of=/dev/$ART_MTDBLOCK bs=32 count=$ART_CAL_SIZE seek=$ART_WIFI_CAL_START 2> /dev/null
	dd if=/dev/zero of=/dev/$ART_MTDBLOCK bs=32 count=$ART_CAL_SIZE seek=$ART_RDW_CAL_START 2> /dev/null
}

ART_DEL_HW_REV()
{
	dd if=/dev/zero of=/dev/$ART_MTDBLOCK bs=32 count=$ART_HW_REV_SIZE seek=$ART_HW_REV_START 2> /dev/null
}

ART_DEL_IP()
{
	dd if=/dev/zero of=/dev/$ART_MTDBLOCK bs=32 count=$ART_IP_SIZE seek=$ART_IP_MAIN_START 2> /dev/null
	dd if=/dev/zero of=/dev/$ART_MTDBLOCK bs=32 count=$ART_IP_SIZE seek=$ART_IP_ALT_START 2> /dev/null
}

ART_DEL_ALL()
{
	ART_DEL_CAL
	ART_DEL_HW_REV
	ART_DEL_IP
}