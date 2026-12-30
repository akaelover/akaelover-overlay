# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="4020ae98fbfe32e0e45938a65efa232d89bf7d03"
DESCRIPTION="Collection of slang shaders for RetroArch, ares and other emulators"
HOMEPAGE="https://github.com/libretro/slang-shaders"
SRC_URI="https://github.com/libretro/slang-shaders/archive/${COMMIT}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-${COMMIT}"

# Cada shader indica la suya
LICENSE="GPL-2+ GPL-3+ LGPL-2.1+ MIT BSD public-domain"
SLOT="0"
KEYWORDS="~amd64"

src_compile() { :; }

src_install() {
	# La carpeta donde los buscan RetroArch y ares
	insinto /usr/share/libretro/shaders/shaders_slang
	doins -r .
}
