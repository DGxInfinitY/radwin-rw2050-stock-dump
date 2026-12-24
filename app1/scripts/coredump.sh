#!/bin/ash

iptables -F

#Lets sace the core File Name
coreFile=$(echo $1)

# Get the thread pid from filename
tid=`echo $coreFile | awk '{split($0,a,"."); print a[2]}'`

# Find the Parent PID of that thread
ppid=`find /proc -name $tid -print -type d -maxdepth 3 -mindepth 2 | sed -e 's/.*proc\///g' | sed -e 's/\/task.*//g'`

# Get the Executable full path to check it later against oduComp
filepath=`cat /proc/$ppid/cmdline`

#echo $tid $ppid $filepath

if echo "$filepath" | grep -e './*oduComp.*' > /dev/null ; then
	if ls /common/*gz 1> /dev/null 2>&1; then
		rm -rf /common/*gz
	fi
	/bin/pigz --fast -f -q -c > /common/$coreFile.gz
	sync
else
	echo >> /dev/null
fi




