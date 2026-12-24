# LiteOS — نظام لينكس مصغّر

LiteOS مشروع نظام Live مصغّر مبني على Alpine Linux، مع حساب root افتراضياً، وواجهة رسومية خفيفة اختيارية (Openbox + tint2 + Rofi). يخرج البناء ISO وقرص RAW IMG وFixed VHD.

## المخرجات

- `output/LiteOS.iso`: صورة Live قابلة للإقلاع عبر Ventoy ووسائط USB، باستخدام SquashFS وOverlayFS.
- `output/LiteOS.img`: قرص RAW مثبت عليه Alpine LiteOS وGRUB.
- `output/LiteOS.vhd`: نسخة VHD ثابتة الحجم (Fixed VHD) محوّلة من RAW، وليست VHDX.

## البناء محلياً

المتطلبات: Linux x86_64، Docker، squashfs-tools، xorriso، GRUB BIOS/EFI tools، cpio، qemu-utils، parted، e2fsprogs.

```sh
chmod +x build-iso.sh scripts/*.sh scripts/*
./build-iso.sh
```

أو شغّل GitHub Actions من تبويب Actions ثم Build LiteOS. ستجد الملفات في Artifacts.

## Ventoy و VTOYBOOT

1. انسخ `LiteOS.iso` إلى القسم الأول من فلاش Ventoy وشغّله من القائمة.
2. بالنسبة إلى vDisk: يجب تطبيق سكربت [Ventoy vtoyboot](https://github.com/ventoy/vtoyboot) داخل نظام Linux المثبت على الصورة، ثم إضافة اللاحقة `.vtoy` إلى اسم القرص، مثل `LiteOS.vhd.vtoy` أو `LiteOS.img.vtoy`.
3. لا يكفي تغيير الامتداد وحده. توثيق Ventoy يطلب تشغيل vtoyboot داخل النظام، ويدعم Fixed VHD وRAW Disk Image، ولا يدعم VHDX في Linux vDisk Boot.

**تنبيه توافق مهم:** Alpine/LiteOS ليس مدرجاً بالاسم ضمن قائمة توزيعات Ventoy المختبرة. لذلك فإن إخراج RAW/VHD هنا تجهيز أولي، وليس ادعاءً بأن `vtoyboot.sh` نجح أو أن الإقلاع على كل جهاز مضمون. يجب تشغيل `scripts/apply-vtoyboot.sh` كـ root على قسم نظام LiteOS المركّب، مع تمرير أرشيف الإصدار الرسمي من vtoyboot، ثم اختبار BIOS وUEFI قبل اعتماد إصدار نهائي. خطوة vtoyboot غير منفذة تلقائياً في GitHub Actions لأن توافق سكربت Ventoy مع Alpine لا يمكن افتراضه. صورة القرص تحتوي على GPT وقسم EFI وGRUB لكلا نمطي BIOS/UEFI؛ لكن نجاح مسار Linux vDisk يتوقف أيضاً على توافق vtoyboot مع Alpine وعلى الاختبار الفعلي. ISO الهجين يُبنى عبر `grub-mkrescue`.

## الصلاحيات والأمان

يدخل النظام افتراضياً كمستخدم root لتلبية طلب المشروع. هذا يمنح صلاحيات كاملة لكنه غير مناسب كنظام متعدد المستخدمين أو للاستخدام المتصل بالإنترنت دون ضوابط. لا تشغّل سكربتات أو ملفات مجهولة بصلاحيات root.

## ملاحظات تقنية

- نظام Live يستخدم SquashFS للقراءة وOverlayFS مؤقتاً في RAM؛ التغييرات لا تبقى بعد إعادة التشغيل تلقائياً. يلزم إعداد persistence منفصل على USB إذا أردت حفظاً دائماً.
- حزم Wine وDEB وAppImage ليست ضمن الحد الأدنى الافتراضي؛ Alpine لا يشغّل كل حزم Debian أو Windows تلقائياً، وقد تتطلب توافقاً ومكتبات إضافية.
- لا توجد نتيجة اختبار إقلاع فعلية في بيئة البناء هذه. نجاح GitHub Actions يثبت إنشاء الملفات وفحوصاتها الأساسية فقط، وليس اختبارها على جهاز فعلي.


## المعماريات ودعم الأجهزة

ينشئ GitHub Actions مخرجين منفصلين:
- `LiteOS-x86`: نواة 32-bit لأجهزة x86 القديمة. هذا المسار مخصص أساساً لإقلاع BIOS/Legacy؛ لا تفترض توافقه مع UEFI ذي 64-bit.
- `LiteOS-x86_64`: نواة 64-bit، ويُنتج معها RAW IMG وFixed VHD بالإضافة إلى ISO.

**HP EliteBook 745 G2:** مواصفات هذا الطراز تختلف حسب القطع المركبة. تتضمن عائلة الجهاز معالجات AMD A-series ورسوميات Radeon R4/R5/R6، وEthernet من Realtek، كما توجد خيارات WLAN من Broadcom BCM4352 أو BCM943228HMB أو Qualcomm Atheros AR9485. لذلك لا يمكن اختيار برنامج Broadcom واحد لكل الأجهزة. راجع تقرير العتاد عبر الأمر `hardware-report` بعد الإقلاع، وحدد رقم PCI ID الدقيق.

- الرسوميات المدمجة Radeon R4/R5/R6: يبدأ النظام بتحميل `radeon` وDRM، ويحتوي خيار `nomodeset` للطوارئ. لا نفعّل `amdgpu` قسراً كتعريف وحيد لأن دعم هذا الجيل يعتمد على الشريحة والنواة والـ firmware.
- Broadcom: تُحمّل وحدات `b43` و`bcma` و`brcmsmac` و`brcmfmac` المتاحة في النواة، مع حزم firmware المقسمة إن كانت متاحة لمعمارية البناء. بعض شرائح مثل BCM4352 قد تحتاج تعريف `wl` الخارجي ذي الترخيص المقيّد؛ لا يمكن تضمينه تلقائياً أو ضمان عمله على كل إصدار Kernel.
- الصوت والبلوتوث واللمس وRealtek Ethernet وUSB وSD reader: أضيفت وحدات شائعة، لكن يلزم التحقق من معرفات القطع الفعلية ونتائج `dmesg`.

### استكشاف الشاشة السوداء

من قائمة GRUB اختر **LiteOS Live (safe graphics - nomodeset)**. هذا يعطّل Kernel Mode Setting وقد يخفض الدقة، لكنه يساعد في التشخيص ولا يضمن تشغيل كل بطاقة رسومات. بعد الإقلاع نفّذ:

```sh
hardware-report
lspci -nnk
dmesg | grep -Ei 'drm|radeon|amdgpu|firmware|broadcom|b43|brcm'
```

**حدود الدعم:** لا يوجد نظام Linux واحد يحتوي تعريفاً مضموناً لكل كروت الشاشة أو كل أجهزة اللابتوب. كما أن `x86` و`x86_64` معماريتان مختلفتان ويحتاج كل منهما نواة وحزم بناء مستقلة. نجاح إنشاء ISO لا يثبت توافق جميع الأجهزة؛ يلزم اختبار الإقلاع على HP EliteBook 745 G2 فعلياً، والتحقق من نسخة WLAN المثبتة.

مراجع العتاد: [HP EliteBook 745 G2 specifications](https://support.hp.com/in-en/document/c04700513). مرجع تحديد تعريف Broadcom حسب PCI ID: [ArchWiki Broadcom wireless](https://wiki.archlinux.org/title/Broadcom_wireless).


> ملاحظة: لم أضف دعماً باسم Zenos لأن الاسم غير واضح كمنصة أو جهاز أو نظام. يلزم تحديد المقصود به قبل إضافة ملفات أو تعريفات خاصة به.


### Broadcom STA `wl` driver (optional proprietary module)

For x86_64 builds, the image build now attempts to compile the external Broadcom STA `wl` kernel module against the exact `linux-lts` kernel headers installed in the root filesystem. The build uses the archived `antoineco/broadcom-wl` source tree and installs `wl.ko` under `/lib/modules/<kernel>/extra/` only if compilation succeeds. If the source cannot be fetched or does not compile against the selected kernel, LiteOS keeps the in-kernel Broadcom drivers and continues building. The 32-bit x86 image skips this source tree because that archived port is 64-bit-only.

At early boot, `scripts/liteos-broadcom` checks the actual Broadcom PCI vendor/device ID. It attempts `wl` only for IDs listed by Broadcom STA, unloading conflicting `b43`/`bcma`/`ssb`/`brcmsmac` modules first; other chipsets continue using the in-kernel drivers. This avoids forcing `wl` on unrelated Broadcom adapters.

**License and compatibility:** `wl` is a proprietary Broadcom driver, not part of the Linux kernel. Review the upstream driver's license and source terms before redistributing an ISO containing the compiled module. The upstream port is archived and not maintained; successful compilation is not proof that the wireless card works. The `wl` driver supports selected chipsets such as BCM4352 (PCI ID `14e4:43b1`), not every Broadcom card. Confirm the laptop's actual PCI ID with `lspci -nn -d 14e4:`.


### AzureWave AW-CE123H / BCM94352HMB (HP EliteBook 745 G2)

The image build now installs the controller-specific Bluetooth firmware:
`/lib/firmware/brcm/BCM20702A1-13d3-3404.hcd` for USB ID `13d3:3404`.
The build downloads the firmware from the `winterheart/broadcom-bt-firmware`
repository and verifies MD5 `1d19be7ef0761c381e687d4deeccb488` before installing.
It is included in both the SquashFS root filesystem and the generated initramfs
firmware tree. The kernel's `btusb` driver loads this HCD patch when the matching
USB Bluetooth controller is enumerated.

For Wi-Fi, the BCM4352 PCI ID is `14e4:43b1`; LiteOS attempts the proprietary
Broadcom STA `wl` module on x86_64 only. This is the Linux equivalent of the
`bcmwl-kernel-source` / `broadcom-wl-dkms` package family; those package names
are distribution-specific and are not Alpine package names. The external module
must successfully compile against the exact LiteOS kernel before it is present.
Review the firmware and driver redistribution terms before publishing images.

After boot, verify with:

```sh
lspci -nnk -d 14e4:43b1
lsusb -d 13d3:3404
modinfo wl
dmesg | grep -Ei 'wl|brcm|BCM20702|firmware Patch'
bluetoothctl list
```

A successful Bluetooth firmware load should show the BCM20702A1 patch being
applied and a non-zero firmware build version in the kernel log. Merely having
the HCD file on disk does not prove the Bluetooth controller initialized.
