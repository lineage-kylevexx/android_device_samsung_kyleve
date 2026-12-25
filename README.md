# LineageOS 16.0 device tree for Samsung Galaxy Trend (GT-S7390, kylevess)

GT-S7390 (kylevess), single SIM. Android 9, non-Treble, 32-bit binder,
single-core SoC.

| | |
|---|---|
| SoC | Broadcom BCM21664 "Hawaii" (Kona), 1x Cortex-A9 @ 1.0 GHz |
| RAM | 512 MB |
| GPU | Broadcom VideoCore IV |
| Display | 480x800 HX8369 (TFT), 240 dpi |
| Storage | 4 GB eMMC |
| Connectivity | BCM4330 (Wi-Fi, Bluetooth), HSPA+, GPS (no FM radio) |
| Sensors | BMA2x2 accelerometer |
| PMU | Broadcom BCM59054-series (bcmpmu59xxx) |
| Touch | IST30xx |
| Shipped | Android 4.1.2 (JZO54K.S7390XXUANI1) |

## Repositories

All trees live under https://github.com/benjamin7150 (branch `lineage-16.0`);
see `local_manifest.xml`.

| Repo | Path |
|---|---|
| `android_device_samsung_kylevess` | `device/samsung/kylevess` |
| `android_vendor_samsung_kyleve` | `vendor/samsung/kylevess` |
| `android_kernel_samsung_kylevexx` | `kernel/samsung/kylevess` |

The kernel is the kylevexx `cm-13.0` kernel (Linux 3.4.5) on branch
`lineage-16.0`, with the Broadcom Hawaii Pie patches, binder/seccomp/sdcardfs
backports and a new `bcm21664_hawaii_ss_kylevess_rev00_lineage_defconfig`
(the existing cm-13.0 defconfigs are left unchanged).

Framework patches needed on top of lineage-16.0 (in `patches/`):

| Project | Patch | Needed for |
|---|---|---|
| system/core | legacy f_adb interface | adb: the kernel has no FunctionFS |
| system/core | init permissive boot param | SELinux bring-up on all build variants |
| bionic | text relocations in legacy blobs | KitKat-era vendor libraries |
| frameworks/native | disable ashmem tracking | `libbrcm_ril` allocates `Parcel` with the KitKat size |
| frameworks/native | EGL BGRA workaround (bug 10194508) | VideoCore EGL renders only to its native visual |
| frameworks/native | disable HWC overlays | HWC1 `hwcomposer.hawaii` |
| frameworks/av | Broadcom Hawaii OMX | HW video codecs (YUYV reporting, no operating-rate) |
| hardware/samsung | kylevess RIL token layout | Samsung HIDL libril in front of stock `libbrcm_ril.so` |
| vendor/lineage | soong switches | turns the BoardConfig compatibility switches on |
| packages/apps/Jelly | software rendering / video tabs | legacy Hawaii WebView and video |
| packages/apps/Recorder | MediaStore scan | converted voice recordings |
| packages/apps/Settings | IMEI without SIM / legacy USB role | single-SIM and legacy gadget |

Everything else from the legacy trees is either already upstream, replaced by
a shim in `shims/`, or not needed on Pie.

## Build

```
repo init -u https://github.com/LineageOS/android.git -b lineage-16.0
curl -o .repo/local_manifests/kylevess.xml --create-dirs \
  https://raw.githubusercontent.com/benjamin7150/android_device_samsung_kylevess/lineage-16.0/local_manifest.xml
repo sync -c -j4
bash device/samsung/kylevess/patches/apply.sh
source build/envsetup.sh
lunch lineage_kylevess-eng
mka bacon
```

`breakfast kylevess eng` / `brunch kylevess eng` also work. Re-run
`patches/apply.sh` after every `repo sync` that updates the patched projects;
it is idempotent and skips patches that are already applied. To undo the
patches, run `bash device/samsung/kylevess/patches/revert.sh`. Both scripts
refuse to run while a patched git project has uncommitted changes; commit or
stash them first.

TWRP: export `BUILD_TWRP=true` (and `WITH_TWRP=true` for LineageOS's TWRP
product config) before `lunch` to select `twrp.fstab.hawaii_ss_kylevess`;
there is no separate recovery defconfig, the lineage defconfig is used for
both normal and TWRP builds.

The recovery partition is 8 MiB. The kernel uses XZ compression (as in the
stock firmware) and the recovery ramdisk is LZMA-compressed
(`LZMA_RAMDISK_TARGETS := recovery` in BoardConfig.mk, with
`CONFIG_RD_LZMA=y` in the kernel defconfig) so `recovery.img` fits the
partition.

The system partition is 865 MiB (`BOARD_SYSTEMIMAGE_PARTITION_SIZE :=
907096000`), much smaller than kyleproxx's 1.2 GB partition. On Android 9,
`inherit-product` only records `@inherit` tags, so `PRODUCT_PACKAGES` cannot be
filtered after inheriting `common_full_phone.mk`. Instead, `base.mk` carries a
trimmed copy of the AOSP base package list and `lineage_kylevess.mk` includes
`vendor/lineage/config/common.mk` directly, then filters out optional apps and
command-line tools. When changing the package list, clear the staged system
tree (`make installclean` or remove `out/target/product/kylevess/system` and
`obj/PACKAGING`) so removed files do not linger in the target-files image.

## Notes

- SELinux is permissive (`androidboot.selinux=permissive` in the kernel
  command line and BoardConfig); the policy is loaded but denials are only
  logged during bring-up. `SELINUX_IGNORE_NEVERALLOWS` is enabled only for
  non-`user` builds. The device policy has also been compiled standalone
  against the LineageOS 16.0 platform policy for both `eng` and `user` with
  neverallows enabled; a full build and runtime enforcing check have not
  been done yet.
- `sensors.hawaii_wrapper` presents the stock sensors HAL as API 1.3
  (accelerometer only).
- RIL: AOSP rild + Samsung libril (`hardware/samsung`) + kylevess
  `libbrcm_ril.so` through `libbrcm_ril_wrapper`, single SIM
  (`persist.radio.multisim.config=none`, one `ril-daemon`).
- `audio.primary.kylevess` wraps the stock KitKat `audio.primary.hawaii`.
- Camera is the legacy HAL1 `camera.hawaii` through the legacy provider.
- There is no `sensord` or FM radio support on kylevess.
- Proprietary blobs come from the GT-S7390 stock system, except nine blobs
  taken from the kylevess LineageOS 11 (Android 4.4.4) system; see
  `proprietary-files.txt` and `vendor/samsung/kylevess/README.md`.
- The proprietary Wi-Fi module `dhd.ko` is built from the kernel tree; the
  stock module has an incompatible vermagic.
