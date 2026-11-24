#
# Copyright (C) 2020 The LineageOS Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

COMMON_PATH := device/samsung/universal7420-common

include $(COMMON_PATH)/nk_features.mk

# Overlays
DEVICE_PACKAGE_OVERLAYS += $(COMMON_PATH)/overlay
PRODUCT_ENFORCE_RRO_TARGETS := *
PRODUCT_ENFORCE_RRO_EXCLUDED_OVERLAYS += \
	device/samsung/universal7420-common/overlay/hardware/samsung/AdvancedDisplay

# Tethering is an APEX module, so its overlay must be a runtime one.
PRODUCT_PACKAGES += \
	TetheringConfigOverlayUniversal7420

# Additional native libraries
PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/public.libraries.txt:$(TARGET_COPY_OUT_VENDOR)/etc/public.libraries.txt

# Display: density per resolution, for Settings > Display > Screen resolution
PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/displayconfig/default.xml:$(TARGET_COPY_OUT_VENDOR)/etc/displayconfig/default.xml

# AdvancedDisplay (MDNIE)
ifeq ($(NK_HAS_MDNIE),true)
PRODUCT_PACKAGES += \
	AdvancedDisplay
endif

# Audio
PRODUCT_PACKAGES += \
	audio.primary.universal7420_32 \
	audio.r_submix.default \
	audio.usb.default \
	tinymix \
	android.hardware.audio.service \
	android.hardware.audio@7.1-impl:32 \
	android.hardware.audio.effect@7.0-impl:32 \
	android.hardware.bluetooth.audio-impl:32 \
	audio.bluetooth.default
	
TARGET_EXCLUDES_AUDIOFX := true

PRODUCT_COPY_FILES += \
	frameworks/av/services/audiopolicy/config/audio_policy_volumes.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_volumes.xml \
	frameworks/av/services/audiopolicy/config/a2dp_in_audio_policy_configuration_7_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/a2dp_in_audio_policy_configuration_7_0.xml \
	frameworks/av/services/audiopolicy/config/bluetooth_audio_policy_configuration_7_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/bluetooth_audio_policy_configuration_7_0.xml \
	frameworks/av/services/audiopolicy/config/default_volume_tables.xml:$(TARGET_COPY_OUT_VENDOR)/etc/default_volume_tables.xml \
	frameworks/av/services/audiopolicy/config/r_submix_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/r_submix_audio_policy_configuration.xml \
	frameworks/av/services/audiopolicy/config/usb_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/usb_audio_policy_configuration.xml \
	$(COMMON_PATH)/configs/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration.xml \
	$(COMMON_PATH)/configs/audio/audio_effects.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_effects.xml \
	$(COMMON_PATH)/hardware/audio/mixer_paths_zero-wm1840.xml:$(TARGET_COPY_OUT_VENDOR)/etc/mixer_paths_zero-wm1840.xml

# Bluetooth
PRODUCT_PACKAGES += \
	android.hardware.bluetooth-service.default

# Boot animation
TARGET_BOOTANIMATION_HALF_RES := true
TARGET_SCREEN_HEIGHT := 2560
TARGET_SCREEN_WIDTH := 1440

# Mesa panfrost, minigbm and the KMS HWC for the 6.6 kernel
$(call inherit-product, vendor/nk/gfx/nk_gfx.mk)

# Camera: on 6.6 a libcamera HAL3 module behind the legacy provider
# (kernel_out/bringup/camera/DESIGN.md), not Samsung's fimc-is HAL.
ifeq ($(NK_HAS_CAMERA),true)
PRODUCT_PACKAGES += \
	android.hardware.camera.provider@2.5-service \
	libion

PRODUCT_COPY_FILES += \
	frameworks/native/data/etc/android.hardware.camera.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.xml \
	frameworks/native/data/etc/android.hardware.camera.flash-autofocus.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.flash-autofocus.xml \
	frameworks/native/data/etc/android.hardware.camera.front.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.front.xml \
	frameworks/native/data/etc/android.hardware.camera.full.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.full.xml \
	frameworks/native/data/etc/android.hardware.camera.raw.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.raw.xml
endif

# Charger
PRODUCT_PACKAGES += \
	libsuspend

# Kernel DT image. mkbootimg.mk packs $(PRODUCT_OUT)/dt.img into the boot
# and recovery images with --dt; it is copied from prebuilt/.
PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/prebuilt/dt.img:dt.img

# Task profiles: only the overrides of the system task_profiles.json.
# SurfaceFlinger still composes some frames on the GPU (when a layer fits
# no DECON plane), so its main thread and RenderEngine join the foreground
# cpuset (A53 and A57) instead of system-background (A53 only). The system
# cgroups.json covers every controller our kernel has, so no vendor
# cgroups.json is shipped.
# The Pixel power HAL applies SCHED_QOS_* profiles to ADPF threads. On
# Pixel they write /proc/vendor_sched, which our kernel lacks, so they
# are defined here with no actions.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/task_profiles.json:$(TARGET_COPY_OUT_VENDOR)/etc/task_profiles.json

# DRM
PRODUCT_PACKAGES += \
	android.hardware.drm-service.clearkey

# Grows the system filesystem to the SYSTEM partition after an install
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/releasetools/resize-system.sh:install/bin/resize-system.sh

# Fingerprint
PRODUCT_PACKAGES += \
	android.hardware.biometrics.fingerprint-service.samsung

# Fingerprint shim
PRODUCT_PACKAGES += \
	libbauthtzcommon_shim

# FlipFlap
PRODUCT_PACKAGES += \
	FlipFlap

# Gatekeeper
PRODUCT_PACKAGES += \
	android.hardware.gatekeeper@1.0-service \
	android.hardware.gatekeeper@1.0-impl

# GNSS
ifeq ($(NK_HAS_GPS),true)
ifneq ($(NK_HAS_SENSORHUB),true)
$(error NK_HAS_GPS needs NK_HAS_SENSORHUB: lhd runs the BCM4773)
endif
PRODUCT_PACKAGES += \
	android.hardware.gnss@1.0-impl.universal7420 \
	android.hardware.gnss@1.0-service.universal7420 \
	init.gps.rc

PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/gps/gps.conf:$(TARGET_COPY_OUT_SYSTEM)/etc/gps.conf \
	frameworks/native/data/etc/android.hardware.location.gps.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.location.gps.xml
endif

# Graphics: minigbm's AIDL allocator and stable-C mapper 5, from the same
# minigbm source (patches/external/minigbm) as the buffers' handle layout
# the gralloc0 module, Mesa and the HWC read. The composer is vendor/nk's
# AIDL composer3 service (nk_composer3.s6kms, in nk_gfx.mk).
PRODUCT_PACKAGES += \
	android.hardware.graphics.allocator-service.minigbm \
	mapper.minigbm

# Health: the AIDL service also runs charger mode (vendor.charger)
PRODUCT_PACKAGES += \
	android.hardware.health-service.samsung \
	android.hardware.health-service.samsung-recovery

# Hung-task detector: the system init.rc sets hung_task_timeout_secs to 0
# and llkd.rc restores it only when ro.khungtask.enable is true. With it,
# a task blocked for 120 s panics the kernel instead of hanging the phone
# while the watchdog stays fed. Debug builds only: a user build should not
# reboot on a long but finite I/O stall.
ifneq ($(TARGET_BUILD_VARIANT),user)
PRODUCT_SYSTEM_PROPERTIES += \
	ro.khungtask.enable=true \
	ro.khungtask.timeout=120
endif

# HIDL
PRODUCT_PACKAGES += \
	android.hidl.base@1.0 \
	android.hidl.manager@1.0 \
	libhidltransport \
	libhwbinder \
	vndservicemanager

# Keylayouts
PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/keylayout/sec_touchkey.kl:$(TARGET_COPY_OUT_SYSTEM)/usr/keylayout/sec_touchkey.kl \
	$(COMMON_PATH)/configs/keylayout/sec_touchscreen.kl:$(TARGET_COPY_OUT_SYSTEM)/usr/keylayout/sec_touchscreen.kl \
	$(COMMON_PATH)/configs/keylayout/sec_e-pen.kl:$(TARGET_COPY_OUT_SYSTEM)/usr/keylayout/sec_e-pen.kl \
	$(COMMON_PATH)/configs/idc/Synaptics_HID_TouchPad.idc:$(TARGET_COPY_OUT_SYSTEM)/usr/idc/Synaptics_HID_TouchPad.idc \
	$(COMMON_PATH)/configs/idc/ft5x06_ts.idc:$(TARGET_COPY_OUT_SYSTEM)/usr/idc/ft5x06_ts.idc \
	$(COMMON_PATH)/configs/idc/sec_e-pen.idc:$(TARGET_COPY_OUT_SYSTEM)/usr/idc/sec_e-pen.idc \
	$(COMMON_PATH)/configs/idc/sec_touchscreen.idc:$(TARGET_COPY_OUT_SYSTEM)/usr/idc/sec_touchscreen.idc

# Keymaster
PRODUCT_PACKAGES += \
	android.hardware.keymaster@3.0 \
	android.hardware.keymaster@3.0-impl \
	android.hardware.keymaster@3.0-service \
	libkeymaster3device

# Lights
PRODUCT_PACKAGES += \
	android.hardware.light-service.universal7420

# Lineage Health
PRODUCT_PACKAGES += \
	vendor.lineage.health-service.default

# Media profile
PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/media/media_profiles_V1_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_profiles_V1_0.xml

# Hardware video codecs: AOSP's V4L2 Codec2 HAL over the kernel's s5p-mfc
# driver (MFC v9). The 64-bit service only; both variants define the same
# service. The HAL allocates its output through the gralloc pool, which
# CCodec offers only when the pool mask has it (0x70000, Pixel's value);
# without it the HAL's frame pool dereferences a missing block pool.
PRODUCT_SOONG_NAMESPACES += \
	external/v4l2_codec2

PRODUCT_PACKAGES += \
	android.hardware.media.c2@1.2-service-v4l2:64 \
	libc2plugin_store

PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/media/media_codecs_c2.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_c2.xml \
	$(COMMON_PATH)/configs/seccomp/android.hardware.media.c2-extended-seccomp_policy:$(TARGET_COPY_OUT_VENDOR)/etc/seccomp_policy/android.hardware.media.c2-extended-seccomp_policy

PRODUCT_VENDOR_PROPERTIES += \
	debug.stagefright.c2-poolmask=458752

# Network
PRODUCT_PACKAGES += \
	netutils-wrapper-1.0

# Neural Networks
PRODUCT_PACKAGES += \
	android.hardware.neuralnetworks@1.0 \
	android.hardware.neuralnetworks@1.1 \
	libtextclassifier_hash

# NFC
ifeq ($(NK_HAS_NFC),true)
PRODUCT_PACKAGES += \
	libnfc-nci \
	libnfc_nci_jni \
	NfcNci \
	Tag \
	com.android.nfc_extras \
	android.hardware.nfc@1.2-service.exynos7420

PRODUCT_COPY_FILES += \
	frameworks/native/data/etc/android.hardware.nfc.hce.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.hce.xml \
	frameworks/native/data/etc/android.hardware.nfc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.xml \
	frameworks/native/data/etc/android.hardware.nfc.hcef.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.hcef.xml \
	frameworks/native/data/etc/android.hardware.nfc.uicc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.uicc.xml \
	frameworks/native/data/etc/android.hardware.nfc.ese.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.ese.xml \
	frameworks/native/data/etc/com.android.nfc_extras.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/com.android.nfc_extras.xml \
	frameworks/native/data/etc/com.nxp.mifare.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/com.nxp.mifare.xml
endif

# Partitions
$(call inherit-product, $(SRC_TARGET_DIR)/product/non_ab_device.mk)

# Permissions
PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/permissions/com.samsung.permission.HRM_EXT.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/com.samsung.permission.HRM_EXT.xml \
	$(COMMON_PATH)/configs/permissions/com.sec.feature.spo2.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/com.sec.feature.spo2.xml \
	frameworks/native/data/etc/android.hardware.bluetooth.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth.xml \
	frameworks/native/data/etc/android.hardware.bluetooth_le.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth_le.xml \
	frameworks/native/data/etc/android.hardware.fingerprint.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.fingerprint.xml \
	frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.accelerometer.xml \
	frameworks/native/data/etc/android.hardware.sensor.barometer.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.barometer.xml \
	frameworks/native/data/etc/android.hardware.sensor.compass.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.compass.xml \
	frameworks/native/data/etc/android.hardware.sensor.gyroscope.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.gyroscope.xml \
	frameworks/native/data/etc/android.hardware.sensor.light.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.light.xml \
	frameworks/native/data/etc/android.hardware.sensor.proximity.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.proximity.xml \
	frameworks/native/data/etc/android.hardware.sensor.stepcounter.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.stepcounter.xml \
	frameworks/native/data/etc/android.hardware.sensor.stepdetector.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.stepdetector.xml \
	frameworks/native/data/etc/android.hardware.sensor.heartrate.ecg.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.heartrate.ecg.xml \
	frameworks/native/data/etc/android.hardware.sensor.heartrate.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.heartrate.xml \
	frameworks/native/data/etc/android.hardware.sensor.hifi_sensors.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.hifi_sensors.xml \
	frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
	frameworks/native/data/etc/android.hardware.usb.accessory.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.accessory.xml \
	frameworks/native/data/etc/android.hardware.usb.host.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.host.xml \
	frameworks/native/data/etc/android.hardware.wifi.direct.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.direct.xml \
	frameworks/native/data/etc/android.hardware.wifi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.xml \
	frameworks/native/data/etc/android.software.midi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.midi.xml \
	frameworks/native/data/etc/android.software.sip.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.sip.xml \
	frameworks/native/data/etc/android.software.sip.voip.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.sip.voip.xml \
	frameworks/native/data/etc/handheld_core_hardware.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/handheld_core_hardware.xml \
	frameworks/native/data/etc/android.software.freeform_window_management.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.freeform_window_management.xml \
	frameworks/native/data/etc/android.software.picture_in_picture.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.picture_in_picture.xml

# Power
PRODUCT_PACKAGES += \
	android.hardware.power-service.pixel-libperfmgr

PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/power/powerhint.json:$(TARGET_COPY_OUT_VENDOR)/etc/powerhint.json

# Radio
ifeq ($(NK_HAS_MODEM),true)
PRODUCT_PACKAGES += \
	cbd \
	init.nk-modem.rc \
	android.hardware.radio@1.2 \
	android.hardware.radio@1.3 \
	android.hardware.radio@1.4 \
	android.hardware.radio.config@1.0 \
	android.hardware.radio.config@1.1 \
	android.hardware.radio.config@1.2 \
	android.hardware.radio.deprecated@1.0 \
	libxml2 \
	libprotobuf-cpp-full 

# Copy stock APN config as lineage one seams to be quite broken and outdated
PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/ril/apns-conf.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/apns-conf.xml \
	$(COMMON_PATH)/configs/ril/spn-conf.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/spn-conf.xml

PRODUCT_COPY_FILES += \
	frameworks/native/data/etc/android.hardware.telephony.gsm.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.telephony.gsm.xml \
	frameworks/native/data/etc/android.hardware.telephony.cdma.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.telephony.cdma.xml
else
PRODUCT_PACKAGES += \
	init.nk-nomodem.rc
endif

# Ramdisk
PRODUCT_PACKAGES += \
	init.power.rc \
	init.samsung.rc \
	init.recovery.samsungexynos7420.rc \
	mobicore.rc \
	init.samsungexynos7420.rc \
	init.samsungexynos7420.usb.rc \
	fstab.samsungexynos7420 \
	fstab.samsungexynos7420_ramdisk \
	init.baseband.rc \
	init.touch.sh \
	ueventd.samsungexynos7420.rc

# Sensor hub
ifeq ($(NK_HAS_SENSORHUB),true)
PRODUCT_PACKAGES += \
	init.sensorhub.rc

PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/sensor/bcm4773_sensorhub.patch:$(TARGET_COPY_OUT_VENDOR)/etc/sensor/bcm4773_sensorhub.patch \
	$(COMMON_PATH)/configs/sensor/lhd-nk.conf:$(TARGET_COPY_OUT_VENDOR)/etc/sensor/lhd-nk.conf
endif

# Sensors: the AOSP multihal with the IIO sub-HAL on the NK kernel,
# Samsung's HIDL HAL otherwise.
ifeq ($(NK_HAS_SENSORHUB),true)
PRODUCT_PACKAGES += \
	android.hardware.sensors-service.multihal \
	hals.conf.universal7420 \
	sensors.universal7420-iio
else
PRODUCT_PACKAGES += \
	android.hardware.sensors@1.0-impl.samsung:64 \
	android.hardware.sensors@1.0-service
endif

# Sensor shim
PRODUCT_PACKAGES += \
	sensor_shim

# Android 17 has no VNDK apex. Install the vendor builds of the system
# libraries the prebuilt Samsung blobs link against (rild and libsec-ril,
# Widevine, skeymaster, the floating feature readers) and the 64-bit
# libsecril-client for libsec_semRil and libwrappergps.
PRODUCT_PACKAGES += \
	android.hardware.drm@1.0.vendor \
	android.hardware.drm@1.1.vendor \
	android.hardware.radio.config@1.0.vendor \
	android.hardware.radio.config@1.1.vendor \
	android.hardware.radio.config@1.2.vendor \
	android.hardware.radio.deprecated@1.0.vendor \
	android.hidl.base@1.0.vendor \
	libexpat.vendor \
	libhidltransport.vendor \
	libhwbinder.vendor \
	libnetutils.vendor \
	libsecril-client \
	libsqlite.vendor

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
	$(COMMON_PATH) \
	hardware/samsung \
	hardware/google/interfaces \
	hardware/google/pixel \
	hardware/google/pixel/power-libperfmgr \
	hardware/google/pixel/pixelstats \
	hardware/google/pixel/thermal \
	hardware/samsung_slsi-linaro/exynos/cpboot

# Stagefright shim
PRODUCT_PACKAGES += \
	libstagefright_shim

# Touch
ifeq ($(NK_HAS_SEC_TOUCH),true)
PRODUCT_PACKAGES += \
	vendor.lineage.touch@1.0-service.samsung
endif

# Thermal: Pixel's AIDL HAL reads the device's thermal_info_config.json
# and wakes on the kernel's thermal netlink trip events instead of polling;
# thermal_symlinks sets vendor.thermal.link_ready, which starts it.
PRODUCT_PACKAGES += \
	android.hardware.thermal-service.pixel \
	pixelatoms-cpp \
	thermal_symlinks

PRODUCT_VENDOR_PROPERTIES += \
	persist.vendor.enable.thermal.genl=true

# USB
PRODUCT_PACKAGES += \
	android.hardware.usb@1.3-service.basic

# VNDK prebuilts
PRODUCT_COPY_FILES += \
	prebuilts/vndk/v32/arm64/arch-arm64-armv8-a/shared/vndk-sp/libutils.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libutils-v32.so \
	prebuilts/vndk/v32/arm64/arch-arm-armv8-a/shared/vndk-sp/libutils.so:$(TARGET_COPY_OUT_VENDOR)/lib/libutils-v32.so \
	$(COMMON_PATH)/prebuilt/vendor/lib/libprotobuf-cpp-lite-v29.so:$(TARGET_COPY_OUT_VENDOR)/lib/libprotobuf-cpp-lite-v29.so

# Vibrator
ifeq ($(NK_HAS_VIBRATOR),true)
PRODUCT_PACKAGES += \
	android.hardware.vibrator-service.universal7420
endif

# Wifi
PRODUCT_PACKAGES += \
	hostapd \
	libwpa_client \
	wificond \
	wpa_supplicant \
	wpa_supplicant.conf \
	android.hardware.wifi@1.0 \
	android.hardware.wifi-service

PRODUCT_COPY_FILES += \
	$(COMMON_PATH)/configs/wifi/cred.conf:$(TARGET_COPY_OUT_VENDOR)/etc/wifi/cred.conf \
	$(COMMON_PATH)/configs/wifi/p2p_supplicant_overlay.conf:$(TARGET_COPY_OUT_VENDOR)/etc/wifi/p2p_supplicant_overlay.conf \
	$(COMMON_PATH)/configs/wifi/wpa_supplicant_overlay.conf:$(TARGET_COPY_OUT_VENDOR)/etc/wifi/wpa_supplicant_overlay.conf

$(call inherit-product, vendor/nk/wifi/nk_wifi.mk)
$(call inherit-product, vendor/nk/bluetooth/nk_bluetooth.mk)

# call the proprietary setup
$(call inherit-product, vendor/samsung/universal7420-common/universal7420-common-vendor.mk)

# Soong namespaces
$(call inherit-product, hardware/samsung_slsi-linaro/config/config.mk)

# Bring-up logcat (debug builds only); vendor/nk/modules cancels the
# test-boot auto-recovery in every build
$(call inherit-product, vendor/nk/debug/nk_debug.mk)
