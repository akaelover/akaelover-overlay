# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_FONTS_REV="b076417b5880bd4154bd22f00695b1d28c6bea83"
CRAFT_I18N_REV="5b5958faedbf7a4ea240511d67cdfad45fde2e30"
inherit craft-cargohome udev

DESCRIPTION="Stencil and cut preparation for laser, vinyl and blade cutters, in pure Rust"
LICENSE+=" fonts? ( OFL-1.1 )"
KEYWORDS="~amd64"
IUSE+=" +bluetooth +serial +usb"
DEPEND+=" bluetooth? ( sys-apps/dbus )"
RDEPEND+=" bluetooth? ( sys-apps/dbus )"

CRAFT_PKGS=( stencilcraft stencilcraft-cli )

src_compile() {
	# Todas las opciones de la app tienen su USE
	local CRAFT_NO_DEFAULT_FEATURES=1
	local CRAFT_FEATURES=(
		$(usev bluetooth stencilcraft/bluetooth)
		$(usev serial stencilcraft-cli/serial)
		$(usev usb stencilcraft/usb)
		$(usev usb stencilcraft-cli/usb)
	)
	craft-cargohome_src_compile
}

src_install() {
	craft-cargohome_src_install

	# Permiso para usar las cortadoras USB sin ser root. El proyecto genera las
	# reglas a partir de su lista de máquinas
	if use usb; then
		bash packaging/linux/grant-cutter-access.sh --print \
			> "${T}"/70-stencilcraft-cutters.rules || die
		udev_dorules "${T}"/70-stencilcraft-cutters.rules
	fi
}

pkg_postinst() {
	xdg_pkg_postinst
	use usb && udev_reload
}

pkg_postrm() {
	xdg_pkg_postrm
	use usb && udev_reload
}
