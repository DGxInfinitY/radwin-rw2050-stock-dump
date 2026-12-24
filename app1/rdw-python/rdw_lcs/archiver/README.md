# Filesystem archiver

## Description

Creates an encrypted archive containing relevant file from the filesystem:

- core dump files
- configuration files
- changed files from the overlayfs

## Usage

`./archiver.sh [ -c ]`  

`-c  = Cleans SWU files from the filesystem`

## Decrypt

`openssl smime -decrypt -aes256 -in {PATH_TO_ENCRYPTED_FILE} -binary -inform  DEM -inkey {PATH_TO_PRIVATE_KEY} logger.tar.gz`
