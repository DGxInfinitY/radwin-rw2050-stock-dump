#RECIVED_PARAMS="$#"
#echo "Number of Received arguments $RECIVED_PARAMS" >> ${LOG}
if [ ! -d "/common/swu/img/" ]; then
  echo "/common/swu/img/ doesn't exist." 
  exit 0
fi

BASE_DIR=/tmp/swu/backUp
#$PWD

#Set Globals Parameters
IMAGE_CNT=0
OFFSET=0
BACKUP_INFO_FILE_PATH=${BASE_DIR}"/backup_info.txt"

FINAL_BIN_OUTPUT_FILE="/common/swu/img/backup.backupl"
META_DATA_FILE=${BASE_DIR}"/metadata"
LOG=${BASE_DIR}"/log"
#LOG="/common/swu/backUp/log"

echo "${BASE_DIR}" >> ${LOG}
echo "${BACKUP_INFO_FILE_PATH}" >> ${LOG}
#Clear Old Info
> ${LOG}
> ${FINAL_BIN_OUTPUT_FILE}
> ${META_DATA_FILE}

#Read Hardware Release 
HW_REV=`cat ${BACKUP_INFO_FILE_PATH} | grep "Compatible HW Revision"`;
#Read Date Info
META_DATA_DATE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Date"`;
echo "read date ${META_DATA_DATE}" >> ${LOG}

#Read Override Value
OVERRIDE_VALUE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Override"`;

#Read Type Value
TYPE_VALUE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Type"`;

#Read Vendor ID Value
VENDOR_ID_VALUE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Vendor ID"`;

#Read Band ID Value
BAND_ID_VALUE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Band ID"`;

#Read Product ID Value
PRODUCT_ID_VALUE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Product ID"`;

#Read Mac Address Value
MAC_ADDR_VALUE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Mac Address"`;

#Read Capacity Value
CAPACITY_VALUE=`cat ${BACKUP_INFO_FILE_PATH} | grep "Capacity"`;

#Write Hardware Info To Metadata File
echo "${HW_REV}" >> ${META_DATA_FILE}


#Read Parameters from File and set to variables Start
#Kernel Parameters
KERNEL_REL=`cat ${BACKUP_INFO_FILE_PATH} | grep "Kernel Info" | cut -d : -f 2 | cut -d , -f 1 | cut -d = -f 2 | sed 's/;//' `
KERNEL_DESC=`cat ${BACKUP_INFO_FILE_PATH} | grep "Kernel Info" | cut -d : -f 2 | cut -d , -f 2 | cut -d = -f 2 | sed 's/;//'`
KERNEL_VOLUME=`cat ${BACKUP_INFO_FILE_PATH} | grep "Kernel Info" | cut -d : -f 2 | cut -d , -f 3 | cut -d = -f 2 | sed 's/;//'`
let IMAGE_CNT=${IMAGE_CNT}+1

#RootFs Parameters
ROOTFS_REL=`cat ${BACKUP_INFO_FILE_PATH} | grep "Rootfs Info" | cut -d : -f 2 | cut -d , -f 1 | cut -d = -f 2 | sed 's/;//'`
ROOTFS_DESC=`cat ${BACKUP_INFO_FILE_PATH} | grep "Rootfs Info" | cut -d : -f 2 | cut -d , -f 2 | cut -d = -f 2 | sed 's/;//'`
ROOTFS_VOLUME=`cat ${BACKUP_INFO_FILE_PATH} | grep "Rootfs Info" | cut -d : -f 2 | cut -d , -f 3 | cut -d = -f 2 | sed 's/;//'`
let IMAGE_CNT=${IMAGE_CNT}+1

#RootFs Parameters
RDW_REL=`cat ${BACKUP_INFO_FILE_PATH} | grep "Rdw Info" | cut -d : -f 2 | cut -d , -f 1 | cut -d = -f 2 | sed 's/;//'`
RDW_DESC=`cat ${BACKUP_INFO_FILE_PATH} | grep "Rdw Info" | cut -d : -f 2 | cut -d , -f 2 | cut -d = -f 2 | sed 's/;//'`
RDW_VOLUME=`cat ${BACKUP_INFO_FILE_PATH} | grep "Rdw Info" | cut -d : -f 2 | cut -d , -f 3 | cut -d = -f 2 | sed 's/;//'`
let IMAGE_CNT=${IMAGE_CNT}+1

#Config Parameters
CONFIG_REL=`cat ${BACKUP_INFO_FILE_PATH} | grep "Config Info" | cut -d : -f 2 | cut -d , -f 1 | cut -d = -f 2 | sed 's/;//'`
CONFIG_DESC=`cat ${BACKUP_INFO_FILE_PATH} | grep "Config Info" | cut -d : -f 2 | cut -d , -f 2 | cut -d = -f 2 | sed 's/;//'`
CONFIG_VOLUME=`cat ${BACKUP_INFO_FILE_PATH} | grep "Config Info" | cut -d : -f 2 | cut -d , -f 3 | cut -d = -f 2 | sed 's/;//'`
let IMAGE_CNT=${IMAGE_CNT}+1

####################End Read Parameters###########



#Set OpenSll Key
KEY="01020304050607080900010203040506"

for i in `seq 1 $IMAGE_CNT`;
do

	case "$i" in

	1)  IMAGE_NAME="Kernel"
	    LOCAL_NAME=${KERNEL_VOLUME}
		REL=${KERNEL_REL}
		DESC=${KERNEL_DESC}
		;;
	2)  IMAGE_NAME="Rootfs"
		LOCAL_NAME=${ROOTFS_VOLUME}
		REL=${ROOTFS_REL}
		DESC=${ROOTFS_DESC}
		;;
	3)  IMAGE_NAME="Rdw"
		LOCAL_NAME=${RDW_VOLUME}
		REL=${RDW_REL}
		DESC=${RDW_DESC}
		;;
	4)  IMAGE_NAME="Config"
		LOCAL_NAME=${CONFIG_VOLUME}
		REL=${CONFIG_REL}
		DESC=${CONFIG_DESC}
		;;
	*) echo "Unsupported volume name "
	   ;;
	esac

	#Create Image From Existing Partitions
	dd if=/dev/${LOCAL_NAME} of=/tmp/${LOCAL_NAME} bs=2k
	echo "Create Image of /dev/${LOCAL_NAME}" >> ${LOG}

	#Get FileSize
	FILE_SIZE=`ls -nl /tmp/${LOCAL_NAME} | awk '{print $5}'`
	echo "DD SIZE ---> /tmp/${LOCAL_NAME} File Size ${FILE_SIZE}" >> ${LOG}
		   
	#Get File Cksum
	CKSUM_IMAGE=`md5sum /tmp/${LOCAL_NAME} | awk '{print $1}'`
	echo "File /tmp/${LOCAL_NAME} CksumStart = ${CKSUM_IMAGE}" >> ${LOG}

	#Compress Files
	tar -c /tmp/$LOCAL_NAME | pigz --fast -f -q -c > /tmp/$LOCAL_NAME.tar.gz  ; rm -rf /tmp/${LOCAL_NAME}
	echo "Compress /tmp/$LOCAL_NAME.tar.gz File" >> ${LOG}

	#Get FileSize
	FILE_SIZE=`ls -nl /tmp/${LOCAL_NAME}.tar.gz | awk '{print $5}'`
	echo "GZIP SIZE ---> /tmp/${LOCAL_NAME}.tar.gz File Size ${FILE_SIZE}" >> ${LOG}
		   
	#Encrypt Files
	openssl enc -aes-128-cbc -e -in /tmp/${LOCAL_NAME}.tar.gz -out /tmp/${LOCAL_NAME}.swe -K ${KEY} -iv ${KEY} ; rm -rf /tmp/${LOCAL_NAME}.tar.gz
	echo "Encrypt ${LOCAL_NAME}.tar.gz File" >> ${LOG}

	#Get FileSize
	FILE_SIZE=`ls -nl /tmp/${LOCAL_NAME}.swe | awk '{print $5}'`
	echo "SWE SIZE --->/tmp/${LOCAL_NAME}.swe File Size ${FILE_SIZE}" >> ${LOG}

	#Get Files Cksum Final
	CKSUM_IMAGE_END=`md5sum /tmp/${LOCAL_NAME}.swe | awk '{print $1}'`
	
	#Update MetaData File With Current Image Information
	echo "$IMAGE_NAME Info:Size=${FILE_SIZE},Initial Checksum=${CKSUM_IMAGE},Final Checksum=${CKSUM_IMAGE_END},StartOffset=${OFFSET},Release=${REL},Description=${DESC};" >> ${META_DATA_FILE}
	
	let OFFSET=${OFFSET}+${FILE_SIZE}

done

#Write Date Info to Metadata File
echo "${META_DATA_DATE}" >> ${META_DATA_FILE}

#Write Override Info to Metadata File
echo "${OVERRIDE_VALUE}" >> ${META_DATA_FILE}

#Write Override Info to Metadata File
echo "${TYPE_VALUE}" >> ${META_DATA_FILE}

#Write Override Info to Metadata File
echo "${PRODUCT_ID_VALUE}" >> ${META_DATA_FILE}

#Write Override Info to Metadata File
echo "${VENDOR_ID_VALUE}" >> ${META_DATA_FILE}

#Write Override Info to Metadata File
echo "${BAND_ID_VALUE}" >> ${META_DATA_FILE}

#Write Override Info to Metadata File
echo "${MAC_ADDR_VALUE}" >> ${META_DATA_FILE}

#Write Override Info to Metadata File
echo "${CAPACITY_VALUE}" >> ${META_DATA_FILE}

#Get Current MetaData Checksum
META_DATA_CKSUM=`md5sum ${META_DATA_FILE} | awk '{print $1}'`

#Append MetaData CRC to MetaData File
echo "Metadata Checksum:${META_DATA_CKSUM};" >> ${META_DATA_FILE}


#Encrypt MetaData File
openssl enc -aes-128-cbc -e -in ${META_DATA_FILE} -out ${META_DATA_FILE}.swe -K ${KEY} -iv ${KEY} #; rm -rf ${META_DATA_FILE}
echo "Encrypt ${META_DATA_FILE} File" >> ${LOG}

#Get Encrypted MetaData File Size and save it to file
python ${BASE_DIR}/Size2Bin.py

echo "after pyhton" >> ${LOG}

cat ${BASE_DIR}/output.bin > ${FINAL_BIN_OUTPUT_FILE}
cat ${META_DATA_FILE}.swe >> ${FINAL_BIN_OUTPUT_FILE}; rm -rf ${META_DATA_FILE}.swe
cat /tmp/${KERNEL_VOLUME}.swe >> ${FINAL_BIN_OUTPUT_FILE} ; rm -rf /tmp/${KERNEL_VOLUME}.swe
echo "after kernel" >> ${LOG}
cat /tmp/${ROOTFS_VOLUME}.swe >> ${FINAL_BIN_OUTPUT_FILE} ; rm -rf /tmp/${ROOTFS_VOLUME}.swe
echo "after rootfs" >> ${LOG}
cat /tmp/${RDW_VOLUME}.swe >> ${FINAL_BIN_OUTPUT_FILE} ; rm -rf /tmp/${RDW_VOLUME}.swe
echo "after app" >> ${LOG}
cat /tmp/${CONFIG_VOLUME}.swe >> ${FINAL_BIN_OUTPUT_FILE} ; rm -rf /tmp/${CONFIG_VOLUME}.swe
echo "after rootfs_data" >> ${LOG}
