#
# Copyright (C) 2019-2026 The LineageOS Project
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

# Inherit from the trimmed AOSP base product (see base.mk).
$(call inherit-product, device/samsung/kylevess/base.mk)

# Inherit device configuration
$(call inherit-product, device/samsung/kylevess/device.mk)

# The kylevess system partition is only 907096000 bytes (865 MiB), unlike
# kyleproxx's 1.2 GB partition. Do not inherit common_full_phone.mk here:
# inherit-product only records @inherit tags on Android 9, so packages added
# by an inherited makefile cannot be removed with PRODUCT_PACKAGES filter-out.
# Include common.mk directly so its package list is local and can be trimmed,
# then add back the common_mobile/common_full_phone parts we want.
include vendor/lineage/config/common.mk

# common_mobile.mk (Backgrounds, LiveWallpapersPicker, PhotoTable and
# Exchange2 dropped)
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    ro.config.notification_sound=Argon.ogg \
    ro.config.alarm_alert=Hassium.ogg

ifneq ($(TARGET_BUILD_VARIANT),user)
# Thank you, please drive thru!
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += persist.sys.dun.override=0
endif

PRODUCT_PACKAGES += \
    AudioFX \
    Eleven \
    ExactCalculator \
    Jelly \
    LockClock \
    TrebuchetQuickStep \
    WeatherProvider

# Berry styles
PRODUCT_PACKAGES += \
    LineageBlackTheme \
    LineageDarkTheme \
    LineageBlackAccent \
    LineageBlueAccent \
    LineageBrownAccent \
    LineageCyanAccent \
    LineageGreenAccent \
    LineageOrangeAccent \
    LineagePinkAccent \
    LineagePurpleAccent \
    LineageRedAccent \
    LineageYellowAccent

# Charger
PRODUCT_PACKAGES += \
    charger_res_images

# Custom off-mode charger
ifeq ($(WITH_LINEAGE_CHARGER),true)
PRODUCT_PACKAGES += \
    lineage_charger_res_images \
    font_log.png \
    libhealthd.lineage
endif

# Media
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    media.recorder.show_manufacturer_and_model=true

# common_full.mk (Recorder dropped)
PRODUCT_SIZE := full

# common_full_phone.mk
PRODUCT_PACKAGES += \
    LatinIME

PRODUCT_PACKAGE_OVERLAYS += vendor/lineage/overlay/dictionaries

# telephony.mk (included directly, like common.mk)
include vendor/lineage/config/telephony.mk

# Drop optional command-line tools and apps added by common.mk.
PRODUCT_PACKAGES := $(filter-out \
    Development \
    Terminal \
    Updater \
    7z \
    bzip2 \
    curl \
    fsck.exfat \
    fsck.ntfs \
    htop \
    lib7z \
    mkfs.exfat \
    mkfs.ntfs \
    mount.ntfs \
    pigz \
    powertop \
    rsync \
    scp \
    sftp \
    ssh \
    sshd \
    sshd_config \
    ssh-keygen \
    start-ssh \
    unrar \
    unzip \
    vim \
    wget \
    zip, \
    $(PRODUCT_PACKAGES))

# These debug tools are only installed on eng/userdebug builds and add little
# value on a 512 MB bring-up target.
PRODUCT_PACKAGES_DEBUG := $(filter-out micro_bench procmem procrank,$(PRODUCT_PACKAGES_DEBUG))

# Device identifier. This must come after all inclusions
PRODUCT_NAME := lineage_kylevess
PRODUCT_DEVICE := kylevess
PRODUCT_BRAND := samsung
PRODUCT_MANUFACTURER := samsung
PRODUCT_MODEL := GT-S7390
PRODUCT_CHARACTERISTICS := phone

PRODUCT_BUILD_PROP_OVERRIDES += \
    PRODUCT_NAME=kylevess \
    TARGET_DEVICE=kylevess
