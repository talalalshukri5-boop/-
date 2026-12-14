# Alpine "lite" desktop profile: Limbo (QEMU) + HP EliteBook
profile_lite() {
	profile_base
	title="Alpine Lite Desktop"
	desc="Lightweight Alpine, Win11-style desktop, VESA/VGA + RTL8139"
	profile_abbrev="lite"
	image_ext="iso"
	arch="x86_64"
	output_format="iso"
	kernel_flavors="lts"
	kernel_addons=""
	apkovl="genapkovl-lite.sh"
	kernel_cmdline="console=tty0 modules=loop,squashfs,sd-mod,usb-storage,8139too,8139cp,mii nomodeset quiet"
	apks="$apks $LITE_PKGS"
}
