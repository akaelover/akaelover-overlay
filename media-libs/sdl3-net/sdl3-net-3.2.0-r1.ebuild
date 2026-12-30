# Copyright 2026 akaelover
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

MY_P="SDL_net-release-${PV}"
DESCRIPTION="Simple, cross-platform networking library for SDL3"
HOMEPAGE="https://www.libsdl.org/projects/SDL_net/ https://github.com/libsdl-org/SDL_net"
SRC_URI="https://github.com/libsdl-org/SDL_net/archive/refs/tags/release-${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${MY_P}"

LICENSE="ZLIB"
SLOT="0"
KEYWORDS="~amd64"
IUSE="doc examples"

RDEPEND=">=media-libs/libsdl3-3.0.0"
DEPEND="${RDEPEND}"
BDEPEND="doc? ( dev-lang/perl )"

src_configure() {
	local mycmakeargs=(
		-DSDLNET_INSTALL=ON
		-DSDLNET_INSTALL_MAN=$(usex doc)
		-DSDLNET_SAMPLES=$(usex examples)
		-DSDLNET_SAMPLES_INSTALL=$(usex examples)
		-DSDLNET_WERROR=OFF
	)

	cmake_src_configure
}
