# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Multi-system emulator focused on accuracy (successor to higan)"
HOMEPAGE="https://ares-emu.net/ https://github.com/ares-emulator/ares"
SRC_URI="https://github.com/ares-emulator/ares/releases/download/v${PV}/ares-source.tar.gz -> ${P}-source.tar.gz"
# El tarball se genera con "git archive" sin prefijo: no lleva carpeta raiz.
S="${WORKDIR}"

LICENSE="ISC"
SLOT="0"
KEYWORDS="~amd64"
IUSE="accuracy +chd +librashader lto qt6"

RDEPEND="
	virtual/opengl
	x11-libs/libX11
	x11-libs/libXrandr
	librashader? (
		media-libs/librashader
		media-libs/slang-shaders
	)
	qt6? ( dev-qt/qtbase:6[gui,widgets] )
	!qt6? ( x11-libs/gtk+:3[X] )
	media-libs/libsdl3
"
DEPEND="${RDEPEND}"
BDEPEND="virtual/pkgconfig"

src_configure() {
	local mycmakeargs=(
		# Sin esto descarga dependencias precompiladas de ares-deps.
		-DARES_SKIP_DEPS=ON
		-DARES_VERSION_OVERRIDE="v${PV}"
		# Respetar CFLAGS de make.conf en vez de forzar -march=native.
		-DARES_BUILD_LOCAL=OFF
		-DARES_ENABLE_MINIMUM_CPU=OFF
		-DENABLE_CCACHE=OFF
		-DENABLE_IPO=$(usex lto)
		-DARES_BUILD_OPTIONAL_TARGETS=OFF
		-DARES_ENABLE_LIBRASHADER=$(usex librashader)
		# Los shaders van en su paquete (media-libs/slang-shaders); ares los
		# busca en /usr/share/libretro/shaders/shaders_slang si no trae copia.
		-DARES_BUNDLE_SHADERS=OFF
		-DARES_ENABLE_CHD=$(usex chd)
		-DARES_PROFILE_ACCURACY=$(usex accuracy)
		-DUSE_QT6=$(usex qt6)
		-DARES_ENABLE_SDL=ON
	)
	cmake_src_configure
}
