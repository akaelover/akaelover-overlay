# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v3

EAPI=8

inherit cmake flag-o-matic git-r3 toolchain-funcs

DESCRIPTION="Nintendo Switch emulator forked from yuzu"
HOMEPAGE="https://eden-emulator.github.io/"
EGIT_REPO_URI="https://git.eden-emu.dev/eden-emu/eden.git"

LICENSE="GPL-3+"
SLOT="0"
IUSE="+camera +cubeb discord +game-devices-udev llvm lto +opengl +qt6 +room +sdl sdl3 +usb +web-applet +web-service wifi"
REQUIRED_USE="!qt6? ( !camera !discord !web-applet )"
# El proyecto descarga dependencias durante la compilación
RESTRICT="network-sandbox"

RDEPEND="
	dev-libs/boost:=
	app-arch/brotli
	dev-libs/libfmt
	dev-cpp/nlohmann_json
	dev-libs/openssl:=
	dev-libs/quazip
	virtual/zlib
	app-arch/zstd
	media-libs/alsa-lib
	media-libs/opus
	media-video/ffmpeg
	net-libs/enet
	sys-libs/glibc
	media-libs/zita-alsa-pcmi
	virtual/opengl
	camera? ( dev-qt/qtmultimedia:6 )
	cubeb? ( media-libs/cubeb )
	llvm? ( llvm-core/llvm:= )
	usb? ( dev-libs/libusb:1 )
	web-applet? ( dev-qt/qtwebengine:6[widgets] )
	wifi? ( net-wireless/wireless-tools )
	x11-themes/hicolor-icon-theme
	sdl3? ( media-libs/libsdl3 )
	qt6? (
		dev-qt/qtbase:6[gui,widgets]
		dev-qt/qtcharts:6
		dev-qt/qttools:6
	)
	game-devices-udev? ( games-util/game-device-udev-rules )
"

DEPEND="
	${RDEPEND}
	dev-cpp/catch
	dev-util/spirv-headers
	dev-util/vulkan-headers
	dev-util/vulkan-utility-libraries
	dev-lang/nasm
	dev-build/cmake
	dev-build/ninja
	dev-util/opencl-headers
	app-text/doxygen
"

BDEPEND="
	dev-vcs/git
	dev-build/ninja
	llvm-core/clang
"

src_configure() {
	# Eden usa módulos de C++ y con GCC 16 no compila: siempre con Clang
	if ! tc-is-clang; then
		export CC=clang CXX=clang++
		strip-unsupported-flags
	fi

	local mycmakeargs=(
		-Dhttplib_FORCE_BUNDLED=ON
		-DCMAKE_BUILD_TYPE=Release
		-DUSE_DISCORD_PRESENCE=$(usex discord ON OFF)
		-DYUZU_USE_BUNDLED_FFMPEG=OFF
		-DYUZU_USE_BUNDLED_SDL3=OFF
		-DDiscordRPC_FORCE_BUNDLED=ON
		-DYUZU_USE_BUNDLED_QT=OFF
		-Dxbyak_FORCE_BUNDLED=ON
		-DENABLE_QT_TRANSLATION=$(usex qt6 ON OFF)
		-DYUZU_USE_QT_MULTIMEDIA=$(usex camera ON OFF)
		-DYUZU_USE_QT_WEB_ENGINE=$(usex web-applet ON OFF)
		-DENABLE_QT=$(usex qt6 ON OFF)
		-DENABLE_CUBEB=$(usex cubeb ON OFF)
		-DENABLE_LIBUSB=$(usex usb ON OFF)
		-DENABLE_LTO=$(usex lto ON OFF)
		-DENABLE_OPENGL=$(usex opengl ON OFF)
		-DENABLE_WEB_SERVICE=$(usex web-service ON OFF)
		-DENABLE_WIFI_SCAN=$(usex wifi ON OFF)
		-DYUZU_CMD=$(usex sdl ON OFF)
		-DYUZU_ROOM=$(usex room ON OFF)
		-DYUZU_ROOM_STANDALONE=$(usex room ON OFF)
		-DYUZU_DISABLE_LLVM=$(usex llvm OFF ON)
		-DDYNARMIC_USE_LLVM=$(usex llvm ON OFF)
		-DYUZU_TESTS=OFF
		-DDYNARMIC_TESTS=OFF
		-DBUILD_TESTING=OFF
		-Wno-dev
	)
	# El LLVM más nuevo instalado: Gentoo lo pone en su propio prefijo
	if use llvm; then
		local llvmcmake
		llvmcmake=$(ls -d "${ESYSROOT}"/usr/lib/llvm/*/$(get_libdir)/cmake/llvm 2>/dev/null \
			| sort -V | tail -n1)
		[[ -n ${llvmcmake} ]] || die "no encuentro LLVM"
		mycmakeargs+=( -DLLVM_DIR="${llvmcmake}" )
	fi
	cmake_src_configure
}

src_install() {
	cmake_src_install

	if [[ -d "${S}/LICENSES" ]]; then
		local file
		for file in "${S}"/LICENSES/*.txt; do
			[[ -f "$file" ]] && insinto /usr/share/licenses/${PN} && doins "$file"
		done
	fi
}
