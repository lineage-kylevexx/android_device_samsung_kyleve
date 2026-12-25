#!/bin/bash
#
# Copyright (C) 2016 The CyanogenMod Project
# Copyright (C) 2017-2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

set -e

DEVICE=kylevess
VENDOR=samsung

# Load extract_utils and do some sanity checks
MY_DIR="${BASH_SOURCE%/*}"
if [[ ! -d "$MY_DIR" ]]; then MY_DIR="$PWD"; fi

LINEAGE_ROOT="${LINEAGE_ROOT:-$MY_DIR/../../..}"

HELPER="$LINEAGE_ROOT"/vendor/lineage/build/tools/extract_utils.sh
if [ ! -f "$HELPER" ]; then
    echo "Unable to find helper script at $HELPER"
    exit 1
fi
. "$HELPER"

# Default to sanitizing the vendor folder before extraction
CLEAN_VENDOR=true

while [ "$1" != "" ]; do
    case $1 in
        -n | --no-cleanup )     CLEAN_VENDOR=false
                                ;;
        -s | --section )        shift
                                SECTION=$1
                                CLEAN_VENDOR=false
                                ;;
        * )                     SRC=$1
                                ;;
    esac
    shift
done

if [ -z "$SRC" ]; then
    SRC=adb
fi

# Initialize the helper
setup_vendor "$DEVICE" "$VENDOR" "$LINEAGE_ROOT" false "$CLEAN_VENDOR"

extract "$MY_DIR"/proprietary-files.txt "$SRC" "$SECTION"

# The stock GT-S7390 system differs from the kylevess LineageOS 11 build for
# these nine blobs; keep the LOS11 versions used by the upstream kylevess
# vendor tree. Point LOS11_SRC at the LOS11 system directory (the directory
# containing lib/, bin/, etc/) to restore them after extracting from stock.
LOS11_BLOBS=(
    libBrcmOMX_Component.so
    libFraunhoferAAC.so
    libat.so
    libbrcm_ril.so
    libcontrolcsc.so
    libkeystore_client.so
    libvcdecoder_jni.so
    hw/audio.primary.hawaii.so
    egl/libGLES_hawaii.so
)
if [ -n "$LOS11_SRC" ]; then
    for blob in "${LOS11_BLOBS[@]}"; do
        cp -f "$LOS11_SRC/lib/$blob" \
            "$LINEAGE_ROOT/vendor/$VENDOR/$DEVICE/proprietary/vendor/lib/$blob"
    done
else
    echo "NOTE: extracted the stock versions of the nine blobs that differ from"
    echo "      kylevess LOS11. Set LOS11_SRC to the LOS11 system directory to"
    echo "      restore the LOS11 versions (see proprietary-files.txt)."
fi

# The KitKat OMX registry discovers libOMX.* filenames with scandir().
OMX_CORE="$LINEAGE_ROOT/vendor/$VENDOR/$DEVICE/proprietary/vendor/lib/libBrcmOMX_Core.so"
if [ -f "$OMX_CORE" ]; then
    python3 "$MY_DIR/libstagefrighthw/fix-omx-path.py" "$OMX_CORE"
fi

# glgps: keep its state under /data/gps and find its certificate in /vendor
GLCONFIG="$LINEAGE_ROOT"/vendor/"$VENDOR"/"$DEVICE"/proprietary/vendor/etc/gps/glconfig.xml
sed -i \
    -e 's|acNvStoDir="/data/"|acNvStoDir="/data/gps/"|' \
    -e 's|acLtoDir="/data/"|acLtoDir="/data/gps/"|' \
    -e 's|ctrlPipe="/data/glgpsctrl"|ctrlPipe="/data/gps/glgpsctrl"|' \
    -e 's|gpslogdPipePath="/data/system/.gpslogd.pipe"|gpslogdPipePath="/data/gps/.gpslogd.pipe"|' \
    -e 's|tlsCertPath="/system/bin/gps.cer"|tlsCertPath="/system/vendor/etc/gps/gps.cer"|' \
    "$GLCONFIG"

"$MY_DIR"/setup-makefiles.sh
