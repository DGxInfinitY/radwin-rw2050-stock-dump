#!/bin/sh

SCRIPT_PATH="$( cd "$(dirname "$0")" >/dev/null 2>&1 ; pwd -P )"
WORK_DIR="/tmp/logger"
ARCHIVE_NAME="logger.enc"
MANIFEST_FILE="files.manifest"
ENCRYPTION_KEY="${SCRIPT_PATH}/publickey.pem"
CLEAN_SWU=0

# Reset in case getopts has been used previously in the shell
OPTIND=1

while getopts "c" opt; do
    case "$opt" in
    c)  CLEAN_SWU=1
        ;;
    esac
done

shift $((OPTIND-1))

# Clean old files
rm -rf "${WORK_DIR}" && mkdir "${WORK_DIR}"  && cd "${WORK_DIR}" || exit 1

# Determine platform
if [ -f /etc/os-release ] ; then
    # T1042
    UPPER_DIRS="/config/upper /common/upper"
else
    # dakota
    UPPER_DIRS="/overlay /common/app"
fi

# Find files of interest in the order of importance: core dump > config files > anything

for dir in $UPPER_DIRS ; do
    # Clean SWU files if requested
    if [ "${CLEAN_SWU}" -eq 1 ] ; then
        # TODO: properly identify swu files
        find "${dir}" -name *swu* -exec rm -f {} \;
    fi

    # Find core dumps
    find "${dir}" -name *.gz >> "${MANIFEST_FILE}"

    # Find configuration files in /overlay
    find "${dir}" -type f -name *.ini >> "${MANIFEST_FILE}"

    # Discover rest of the files in /overlay
    find "${dir}" -type f ! -name *.ini ! -name *.gz >> "${MANIFEST_FILE}"

    # Discover the files in /common/app
    find "${dir}" -type f ! -name *.ini ! -name *.gz ! -name "${MANIFEST_FILE}" >> "${MANIFEST_FILE}"
done

# Create encrypted archive
tar zcf - $(cat ${MANIFEST_FILE}) "${MANIFEST_FILE}" | openssl smime -encrypt -aes256 -binary -outform DEM -out "${ARCHIVE_NAME}" "${ENCRYPTION_KEY}"
