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

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit device configuration
$(call inherit-product, device/samsung/kylevess/device.mk)

# Inherit some common Lineage stuff.
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# The kylevess system partition is only 907096000 bytes (865 MiB), unlike
# kyleproxx's 1.2 GB partition. Drop duplicate/optional apps and tools that
# are not needed for bring-up; keep the launcher, keyboard, browser, gallery,
# camera (Snap), WebView, telephony, and all hardware HALs.
PRODUCT_PACKAGES := $(filter-out \
    Backgrounds \
    Camera2 \
    Development \
    EasterEgg \
    Exchange2 \
    LiveWallpapersPicker \
    Music \
    MusicFX \
    OneTimeInitializer \
    PhotoTable \
    Recorder \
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
