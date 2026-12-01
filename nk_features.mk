# Hardware the NK 6.6 kernel does not drive yet. Each switch keeps its
# HALs, feature files and VINTF entries out of the build, so the framework
# does not wait on or restart a HAL whose kernel driver is missing. Set a
# switch to true once the kernel supports that block.
# Modem: the 6.6 kernel boots the Shannon 333 CP over SPI and MIPI-LLI;
# cbd and the RIL start with class main.
NK_HAS_MODEM ?= true
# Camera: the 6.18 kernel drives the front S5K4E6 (CSIS1, FIMC-LITE B);
# the rear sensors behind the 73C2 companion are not driven yet.
NK_HAS_CAMERA ?= true
# NFC: the S3FWRN5P through the 6.18 kernel's sec-nfc module
# (/dev/sec-nfc) and Lineage's AIDL S.LSI HAL. Needs sec-nfc.ko in
# prebuilt/modules (since 75b8545c345e) and hardware/samsung_slsi/nfc
# in the tree.
NK_HAS_NFC ?= true
# Sensor hub: the BCM4773's bridge and ssp_sensors modules, and lhd,
# which loads the hub's RAM patch and runs its firmware.
NK_HAS_SENSORHUB ?= true
# GPS (gpsd and the GNSS HAL) also runs on the BCM4773 through lhd, so it
# needs NK_HAS_SENSORHUB. gpsd and the HAL share /data/vendor/gps with lhd.
NK_HAS_GPS ?= true
# The Lineage touch HAL (glove, stylus, key disabler) drives Samsung's
# sec/tsp and sec/sec_touchkey sysfs nodes, which the mainline stmfts and
# touchkey drivers do not provide. Its VINTF entry must go with it:
# system_server blocks in getService() on a declared IStylusMode that never
# registers.
NK_HAS_SEC_TOUCH ?= false
# Vibrator: the 6.6 kernel drives the motor as a force-feedback input
# device (max77693-haptic), so it uses the input-FF HAL in
# hardware/vibrator, not Samsung's timed_output one.
NK_HAS_VIBRATOR ?= true
# IR blaster: the LED in the TMD4903 proximity sensor, driven by the
# sensor hub. The 6.18 kernel's ssp_sensors registers it as an rc-core
# transmitter (/dev/lirc0, since 055344aa), which the IR HAL
# (android.hardware.ir-service.lineage) sends through.
NK_HAS_IR ?= true
# mDNIe screen modes (AdvancedDisplay) drive Samsung's mdnie sysfs class.
# The DRM panel driver has no mDNIe control, so their settings would
# change nothing; colour transforms belong in the HWC. A real mDNIe driver
# would pair with hardware/samsung's AIDL LiveDisplay service
# (vendor.lineage.livedisplay-service.samsung-exynos).
NK_HAS_MDNIE ?= false
