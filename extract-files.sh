#!/bin/bash
#
# Copyright (C) 2020 The LineageOS Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

set -e

VENDOR=samsung
DEVICE_COMMON=universal7420-common

# Load extractutils and do some sanity checks
MY_DIR="${BASH_SOURCE%/*}"
if [[ ! -d "$MY_DIR" ]]; then MY_DIR="$PWD"; fi

ANDROID_ROOT="${MY_DIR}/../../.."

HELPER="${ANDROID_ROOT}/tools/extract-utils/extract_utils.sh"
if [ ! -f "${HELPER}" ]; then
    echo "Unable to find helper script at ${HELPER}"
    exit 1
fi
source "${HELPER}"

# Default to sanitizing the vendor folder before extraction
CLEAN_VENDOR=true

KANG=
SECTION=

while [ "${#}" -gt 0 ]; do
    case "${1}" in
        -n | --no-cleanup )
                CLEAN_VENDOR=false
                ;;
        -k | --kang )
                KANG="--kang"
                ;;
        -s | --section )
                SECTION="${2}"; shift
                CLEAN_VENDOR=false
                ;;
        * )
                SRC="${1}"
                ;;
    esac
    shift
done

if [ -z "${SRC}" ]; then
    SRC="adb"
fi


# Initialize the helper
setup_vendor "${DEVICE_COMMON}" "${VENDOR}" "${ANDROID_ROOT}" true "${CLEAN_VENDOR}"

extract "${MY_DIR}/proprietary-files.txt" "${SRC}" "${KANG}" --section "${SECTION}"

# Fix proprietary blobs
BLOB_ROOT="$ANDROID_ROOT"/vendor/"$VENDOR"/"$DEVICE_COMMON"/proprietary

"${PATCHELF}" --replace-needed libgui.so libsensor-mod.so $BLOB_ROOT/vendor/bin/hw/gpsd

# gpsd and the GPS HAL keep their pipes and state in /data/vendor/gps, where
# lhd already is, and gpsd reads gps.conf from vendor. Same-length strings.
sed -i "s|/data/system/gps|/data/vendor/gps|g" $BLOB_ROOT/vendor/bin/hw/gpsd
sed -i "s|/data/system/gps|/data/vendor/gps|g" $BLOB_ROOT/vendor/lib64/hw/gps.universal7420.so
sed -i "s|/system/etc/gps.conf|/vendor/etc/gps.conf|g" $BLOB_ROOT/vendor/bin/hw/gpsd
sed -i "s|/data/system/gps/|/data/vendor/gps/|g" $BLOB_ROOT/vendor/etc/gnss/gps.xml

"${PATCHELF}" --remove-needed vendor.samsung.hardware.nfc@1.0.so $BLOB_ROOT/vendor/lib/hw/nfc_nci.default.so
"${PATCHELF}" --remove-needed vendor.samsung.hardware.nfc@1.0.so $BLOB_ROOT/vendor/lib64/hw/nfc_nci.default.so

# replace SSLv3_client_method with SSLv23_method
sed -i "s/SSLv3_client_method/SSLv23_method\x00\x00\x00\x00\x00\x00/" $BLOB_ROOT/vendor/bin/hw/gpsd

# Replace libutils with libutils-v32
"${PATCHELF}" --replace-needed libutils.so libutils-v32.so $BLOB_ROOT/vendor/bin/hw/gpsd
"${PATCHELF}" --replace-needed libutils.so libutils-v32.so $BLOB_ROOT/vendor/bin/hw/lhd

# Android 17 has no VNDK, and vendor code can't load system-only libraries.
# lhd, gpsd and libwrappergps use no symbol from libicuuc or libgui;
# libsensor-mod takes its two AppOpsManager symbols from sensor_shim.
"${PATCHELF}" --remove-needed libicuuc.so --remove-needed libgui.so $BLOB_ROOT/vendor/bin/hw/lhd
"${PATCHELF}" --remove-needed libicuuc.so $BLOB_ROOT/vendor/bin/hw/gpsd
"${PATCHELF}" --remove-needed libgui.so $BLOB_ROOT/vendor/lib64/libwrappergps.so
"${PATCHELF}" --remove-needed libpermission.so $BLOB_ROOT/vendor/lib/libsensor-mod.so
"${PATCHELF}" --remove-needed libpermission.so $BLOB_ROOT/vendor/lib64/libsensor-mod.so
# TARGET_LD_SHIM_LIBS is not read any more; load the shim as a dependency.
"${PATCHELF}" --add-needed sensor_shim.so $BLOB_ROOT/vendor/lib/libsensor-mod.so
"${PATCHELF}" --add-needed sensor_shim.so $BLOB_ROOT/vendor/lib64/libsensor-mod.so

# The Nougat fingerprint libraries list libstdc++, which Android 17 vendor
# code can't load; their __cxa_* symbols come from libc.
for lib in lib lib64; do
    for blob in libbauthtzcommon.so libegis_fp_normal_sensor_test.so; do
        "${PATCHELF}" --remove-needed libstdc++.so "$BLOB_ROOT/vendor/$lib/$blob"
    done
done

# libsec-ril answers GET_SMSC_ADDRESS in +CSCA form, "<digits>",<toa>.
# Android uses that string as the SMSC address: it keeps the digits up to
# the comma and loses the '+', so every SMS goes out with an unknown-type
# SMSC and the network refuses it (RP cause 111). Print "+<digits>" for
# toa 145 and "<digits>" otherwise.
python3 -I - "$BLOB_ROOT/vendor/lib64/libsec-ril.so" <<'PYEOF'
import struct, sys
path = sys.argv[1]
d = bytearray(open(path, "rb").read())
def put(off, old, new):
    if d[off:off + len(old)] != old:
        sys.exit("libsec-ril.so: unexpected bytes at %#x" % off)
    d[off:off + len(new)] = new
put(0x10eea7, b'"%s",%d\0', b"+%s\0,%d\0")
# cmp w5, #145 in place of a dead movi v0.2d, #0
put(0x28294c, bytes.fromhex("00e4006f"), struct.pack("<I", 0x710244bf))
# cinc x2, x2, ne (skip the '+') in place of the dead va_list zeroing
put(0x2829a0, bytes.fromhex("a0833ead"), struct.pack("<I", 0x9a820442))
open(path, "wb").write(d)
PYEOF

"${MY_DIR}/setup-makefiles.sh"
