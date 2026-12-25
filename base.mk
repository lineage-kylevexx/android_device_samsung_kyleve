#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Trimmed AOSP base product for kylevess.
#
# This mirrors build/make/target/product/full_base_telephony.mk ->
# aosp_base.mk -> full_base.mk -> generic_no_telephony.mk -> core.mk, but
# drops duplicate/optional apps that do not fit the 865 MiB system partition.
# The package list has to be flattened here: on Android 9 inherit-product only
# records @inherit tags, so a PRODUCT_PACKAGES filter-out in the product
# makefile cannot remove packages added by an inherited makefile.
#

PRODUCT_PROPERTY_OVERRIDES := \
    keyguard.no_require_sim=true

PRODUCT_COPY_FILES := \
    frameworks/av/media/libeffects/data/audio_effects.conf:system/etc/audio_effects.conf

PRODUCT_LOCALES := en_US

# generic_no_telephony.mk (Camera2, Music, MusicFX, EasterEgg and
# OneTimeInitializer dropped)
PRODUCT_PACKAGES := \
    Bluetooth \
    BluetoothMidiService \
    Gallery2 \
    Provision \
    SystemUI \
    SysuiDarkThemeOverlay \
    DisplayCutoutEmulationDoubleOverlay \
    DisplayCutoutEmulationCornerOverlay \
    DisplayCutoutEmulationTallOverlay \
    WallpaperCropper

PRODUCT_PACKAGES += \
    clatd \
    clatd.conf \
    pppd \
    screenrecord

PRODUCT_PACKAGES += \
    librs_jni \
    libvideoeditor_jni \
    libvideoeditor_core \
    libvideoeditor_osal \
    libvideoeditor_videofilters \
    libvideoeditorplayer

PRODUCT_PACKAGES += \
    audio.primary.default \
    local_time.default \
    vibrator.default \
    power.default

PRODUCT_PROPERTY_OVERRIDES += \
    ro.carrier=unknown

# full_base.mk additions
PRODUCT_PACKAGES += \
    libfwdlockengine \
    WAPPushManager \
    audio.a2dp.default \
    netutils-wrapper-1.0

# core.mk (Browser2, Email, Launcher3QuickStep, BasicDreams, QuickSearchBox,
# print stack, Traceur and vr dropped; TrebuchetQuickStep and Jelly are added
# by lineage_kylevess.mk)
PRODUCT_PACKAGES += \
    BlockedNumberProvider \
    BookmarkProvider \
    Calendar \
    CalendarProvider \
    CaptivePortalLogin \
    CertInstaller \
    Contacts \
    DeskClock \
    DocumentsUI \
    DownloadProviderUi \
    ExactCalculator \
    ExternalStorageProvider \
    FusedLocation \
    InputDevices \
    KeyChain \
    Keyguard \
    ManagedProvisioning \
    MtpDocumentsProvider \
    PacProcessor \
    libpac \
    ProxyHandler \
    SecureElement \
    Settings \
    SettingsIntelligence \
    SharedStorageBackup \
    SimAppDialog \
    StorageManager \
    Telecom \
    TeleService \
    VpnDialogs \
    MmsService

# The set of packages whose code can be loaded by the system server.
PRODUCT_SYSTEM_SERVER_APPS += \
    FusedLocation \
    InputDevices \
    KeyChain \
    Telecom

$(call inherit-product-if-exists, frameworks/base/data/sounds/AudioPackage14.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/languages_full.mk)

$(call inherit-product-if-exists, frameworks/base/data/fonts/fonts.mk)
$(call inherit-product-if-exists, external/google-fonts/dancing-script/fonts.mk)
$(call inherit-product-if-exists, external/google-fonts/carrois-gothic-sc/fonts.mk)
$(call inherit-product-if-exists, external/google-fonts/coming-soon/fonts.mk)
$(call inherit-product-if-exists, external/google-fonts/cutive-mono/fonts.mk)
$(call inherit-product-if-exists, external/noto-fonts/fonts.mk)
$(call inherit-product-if-exists, external/roboto-fonts/fonts.mk)
$(call inherit-product-if-exists, external/hyphenation-patterns/patterns.mk)
$(call inherit-product-if-exists, frameworks/base/data/keyboards/keyboards.mk)
$(call inherit-product-if-exists, frameworks/webview/chromium/chromium.mk)

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/telephony.mk)
$(call inherit-product-if-exists, vendor/google/security/adb/vendor_key.mk)
