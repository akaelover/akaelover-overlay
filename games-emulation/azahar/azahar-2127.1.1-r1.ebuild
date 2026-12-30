# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic git-r3 multilib xdg

DESCRIPTION="Nintendo 3DS emulator (unified fork of Citra and PabloMK7's Citra)"
HOMEPAGE="https://azahar-emu.org/ https://github.com/azahar-emu/azahar"
EGIT_REPO_URI="https://github.com/azahar-emu/azahar.git"
if [[ ${PV} != 9999 ]]; then
	EGIT_COMMIT="${PV}"
	KEYWORDS="~amd64"
fi

LICENSE="GPL-2+"
SLOT="0"
IUSE="+cubeb discord ffmpeg +gdb libretro lto +openal room +scripting +usb +vulkan +web-service"

# El resto de librerias (boost, fmt, dynarmic, cryptopp, SDL2, libressl,
# glslang, sirit...) van empaquetadas como submodulos, que es como lo
# compilan y prueban los desarrolladores.
RDEPEND="
	dev-qt/qtbase:6[concurrent,dbus,gui,opengl,widgets]
	dev-qt/qtmultimedia:6
	media-libs/alsa-lib
	media-libs/libpulse
	virtual/libudev:=
	virtual/opengl
	x11-libs/libX11
	ffmpeg? ( media-video/ffmpeg-compat:7= )
	vulkan? ( media-libs/vulkan-loader )
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_prepare() {
	# Sin esto la version sale como "0" / "UNKNOWN" en la ventana.
	if [[ ${PV} != 9999 ]]; then
		echo "${EGIT_VERSION}" > GIT-COMMIT || die
		echo "${PV}" > GIT-TAG || die
	fi
	cmake_src_prepare
}

src_configure() {
	# Desde la 2127.0 el volcado de video enlaza FFmpeg y exige la 7.x exacta
	# (libavutil 59); en Gentoo esa es ffmpeg-compat:7, que va en su propio
	# prefijo, fuera de la ruta normal de pkg-config y del enlazador.
	if use ffmpeg; then
		local ffdir="${ESYSROOT}/usr/lib/ffmpeg7/$(get_libdir)"
		export PKG_CONFIG_PATH="${ffdir}/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"
		append-ldflags "-Wl,-rpath,${EPREFIX}/usr/lib/ffmpeg7/$(get_libdir)"
	fi

	local mycmakeargs=(
		# Sin esto intenta descargar Qt con aqt en plena compilacion.
		-DUSE_SYSTEM_QT=ON
		-DENABLE_QT=ON
		-DENABLE_QT_TRANSLATION=ON
		-DENABLE_QT_UPDATE_CHECKER=OFF
		-DENABLE_SDL2=ON
		-DENABLE_TESTS=OFF
		-DENABLE_LIBRETRO=OFF
		-DENABLE_DISCORD_RPC=$(usex discord)
		-DENABLE_GDBSTUB=$(usex gdb)
		-DENABLE_LIBUSB=$(usex usb)
		-DENABLE_SCRIPTING=$(usex scripting)
		-DENABLE_WEB_SERVICE=$(usex web-service)
		-DENABLE_CCACHE=OFF
		-DENABLE_FFMPEG=$(usex ffmpeg)
		-DENABLE_CUBEB=$(usex cubeb)
		-DENABLE_OPENAL=$(usex openal)
		-DENABLE_VULKAN=$(usex vulkan)
		-DENABLE_OPENGL=ON
		-DENABLE_ROOM=$(usex room)
		-DENABLE_ROOM_STANDALONE=$(usex room)
		-DENABLE_LTO=$(usex lto)
		-DENABLE_NATIVE_OPTIMIZATION=OFF
		-DCITRA_WARNINGS_AS_ERRORS=OFF
	)
	cmake_src_configure

	# El núcleo de RetroArch no se puede compilar a la vez que el programa: va en
	# otra carpeta, sin interfaz ni audio propios (los pone RetroArch)
	if use libretro; then
		mycmakeargs=(
			-DENABLE_LIBRETRO=ON
			-DENABLE_TESTS=OFF
			-DENABLE_CCACHE=OFF
			-DENABLE_VULKAN=$(usex vulkan)
			-DENABLE_LTO=$(usex lto)
			-DENABLE_NATIVE_OPTIMIZATION=OFF
			-DCITRA_WARNINGS_AS_ERRORS=OFF
		)
		BUILD_DIR="${WORKDIR}/${P}_libretro" cmake_src_configure
	fi
}

src_compile() {
	cmake_src_compile
	use libretro && BUILD_DIR="${WORKDIR}/${P}_libretro" cmake_src_compile citra_libretro
}

src_install() {
	cmake_src_install

	if use libretro; then
		local core
		core=$(find "${WORKDIR}/${P}_libretro" -name azahar_libretro.so -print -quit)
		[[ -n ${core} ]] || die "no encuentro azahar_libretro.so"
		exeinto /usr/$(get_libdir)/libretro
		doexe "${core}"
	fi
}
