# Copyright 2026 akaelover
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3 udev xdg

DESCRIPTION="Emulador de GameCube y Wii (versión de desarrollo, rama master)"
HOMEPAGE="https://dolphin-emu.org/ https://github.com/dolphin-emu/dolphin"
EGIT_REPO_URI="https://github.com/dolphin-emu/dolphin.git"
# Se bajan todos los submódulos menos los que solo sirven para Windows/macOS/Android
EGIT_SUBMODULES=(
	'*'
	'-Externals/Qt'
	'-Externals/FFmpeg-bin'
	'-Externals/MoltenVK'
	'-Externals/libadrenotools'
	'-Externals/ANGLE'
)

LICENSE="GPL-2+ Apache-2.0 BSD BSD-2 LGPL-2.1+ MIT MPL-2.0 ZLIB"
SLOT="0"
KEYWORDS=""
IUSE="+bluetooth +cubeb discord +evdev +ffmpeg +gui llvm lto +mgba +nls +retroachievements +sdl telemetry +upnp +vulkan"
RESTRICT="test"

RDEPEND="
	dev-libs/hidapi
	media-libs/libglvnd[X]
	net-misc/curl
	virtual/libudev:=
	virtual/libusb:1
	x11-libs/libX11
	x11-libs/libXi
	x11-libs/libXrandr
	bluetooth? ( net-wireless/bluez:= )
	cubeb? ( media-libs/cubeb )
	evdev? ( dev-libs/libevdev )
	ffmpeg? ( media-video/ffmpeg:= )
	gui? (
		dev-qt/qtbase:6[gui,widgets]
		dev-qt/qtsvg:6
	)
	llvm? ( llvm-core/llvm:= )
	sdl? ( media-libs/libsdl3 )
	upnp? ( net-libs/miniupnpc:= )
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-vcs/git
	virtual/pkgconfig
"

# Baja una librería que Dolphin descarga con CMake (FetchContent) al configurar,
# en el mismo repositorio y commit que pide su CMakeLists.txt.
# Uso: baja_fetchcontent <carpeta en Externals> <carpeta de destino>
baja_fetchcontent() {
	local lista="${S}/Externals/${1}/CMakeLists.txt"
	local uri commit
	uri=$(sed -nE 's/^[[:space:]]*GIT_REPOSITORY[[:space:]]+(https:[^[:space:]]+).*/\1/p' "${lista}") || die
	commit=$(sed -nE 's/^[[:space:]]*GIT_TAG[[:space:]]+([0-9a-f]{40}).*/\1/p' "${lista}") || die
	[[ ${uri} == https://* && ${uri} != *$'\n'* ]] \
		|| die "No encuentro el repositorio de ${1} en ${lista}"
	[[ ${commit} =~ ^[0-9a-f]{40}$ ]] \
		|| die "No encuentro el commit de ${1} en ${lista}"

	git-r3_fetch "${uri}" "${commit}"
	git-r3_checkout "${uri}" "${2}"
}

src_unpack() {
	git-r3_src_unpack

	# Dolphin no trae glslang, watcher ni mGBA como submódulos: los baja CMake
	# (FetchContent) al configurar, y ahí el sandbox de Portage no tiene red.
	# Se bajan aquí y en src_configure se le indican las carpetas.
	local dolphin_version=${EGIT_VERSION} dolphin_dir=${EGIT_DIR}

	baja_fetchcontent glslang "${WORKDIR}/glslang"
	baja_fetchcontent watcher "${WORKDIR}/watcher"
	use mgba && baja_fetchcontent mGBA "${WORKDIR}/mgba"

	# git-r3 deja aquí los datos de la última descarga: se restauran los de Dolphin
	export EGIT_VERSION=${dolphin_version} EGIT_DIR=${dolphin_dir}
}

src_configure() {
	local mycmakeargs=(
		# Las librerías internas de Dolphin tienen dependencias cíclicas:
		# solo enlazan si son estáticas (cmake.eclass pone ON por defecto)
		-DBUILD_SHARED_LIBS=OFF
		-DDISTRIBUTOR="akaelover-overlay"
		-DENABLE_AUTOUPDATE=OFF
		-DENABLE_ANALYTICS=$(usex telemetry)
		-DENABLE_TESTS=OFF
		-DENABLE_LLVM=$(usex llvm)
		-DENABLE_LTO=$(usex lto)
		-DENABLE_CCACHE=OFF
		-DENABLE_CLI_TOOL=ON
		-DENABLE_NOGUI=ON
		-DENABLE_QT=$(usex gui)
		-DENABLE_BLUEZ=$(usex bluetooth)
		-DENABLE_CUBEB=$(usex cubeb)
		-DENABLE_LOCALIZATION=$(usex nls)
		-DENABLE_VULKAN=$(usex vulkan)
		-DENABLE_EVDEV=$(usex evdev)
		-DENABLE_SDL=$(usex sdl)
		-DENCODE_FRAMEDUMPS=$(usex ffmpeg)
		-DUSE_UPNP=$(usex upnp)
		-DUSE_DISCORD_PRESENCE=$(usex discord)
		-DUSE_MGBA=$(usex mgba)
		-DUSE_RETRO_ACHIEVEMENTS=$(usex retroachievements)
		# Usa librerías del sistema cuando las encuentra con versión válida
		-DUSE_SYSTEM_LIBS=AUTO
		# ...salvo estas, que en Gentoo suelen ir por delante o por detrás
		# de lo que espera la rama master: mejor las incluidas
		-DUSE_SYSTEM_FMT=OFF
		-DUSE_SYSTEM_GLSLANG=OFF
		-DUSE_SYSTEM_LIBMGBA=OFF
		-DUSE_SYSTEM_MBEDTLS=OFF
		-DUSE_SYSTEM_MINIZIP-NG=OFF
		-DUSE_SYSTEM_SFML=OFF
		# Descargado en src_unpack
		-DFETCHCONTENT_SOURCE_DIR_GLSLANG="${WORKDIR}/glslang"
		-DFETCHCONTENT_SOURCE_DIR_WATCHER="${WORKDIR}/watcher"
	)
	# El LLVM más nuevo instalado: Gentoo lo pone en su propio prefijo
	if use llvm; then
		local llvmcmake
		llvmcmake=$(ls -d "${ESYSROOT}"/usr/lib/llvm/*/$(get_libdir)/cmake/llvm 2>/dev/null \
			| sort -V | tail -n1)
		[[ -n ${llvmcmake} ]] || die "no encuentro LLVM"
		mycmakeargs+=( -DLLVM_DIR="${llvmcmake}" )
	fi
	use mgba && mycmakeargs+=( -DFETCHCONTENT_SOURCE_DIR_MGBA="${WORKDIR}/mgba" )

	cmake_src_configure
}

src_install() {
	cmake_src_install

	# Reglas udev para el adaptador de mandos de GameCube y la Wii Bar:
	# se quitan las que haya puesto CMake y se instalan en su sitio correcto
	rm -rf "${ED}"/usr/lib64/udev "${ED}"/usr/lib/udev || die
	if [[ -f Data/51-usb-device.rules ]]; then
		udev_dorules Data/51-usb-device.rules
	fi
}

pkg_postinst() {
	xdg_pkg_postinst
	udev_reload
}

pkg_postrm() {
	xdg_pkg_postrm
	udev_reload
}
