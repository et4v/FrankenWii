#!/bin/bash
# step 1 of rebuilding the ubuntu installer iso: copy the mounted iso somewhere writable
set -e
mkdir -p /root/iso-build
cp -a /mnt/iso/. /root/iso-build/
echo "copy done"
