# Copyright 2026 akaelover
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic git-r3 toolchain-funcs udev xdg

DESCRIPTION="Emulador experimental de Nintendo Switch y Switch 2 (fork de Eglantine/Eden)"
HOMEPAGE="https://lichii.zortos.me https://github.com/zortos293/Lichii"
EGIT_REPO_URI="https://github.com/zortos293/Lichii.git"

if [[ ${PV} != 9999 ]]; then
	# Las versiones siguen las etiquetas build-N del repositorio
	EGIT_COMMIT="build-${PV}"
	KEYWORDS="~amd64"
fi

# zstd va siempre empaquetado y cpmfile.json lo fija con un SHA corto (33618c8) que
# GitHub no sirve como tarball: se descarga aquí con el SHA completo
ZSTD_COMMIT="33618c89e511637f8a6ef955b3501766d71feb53"
SRC_URI="https://github.com/facebook/zstd/archive/${ZSTD_COMMIT}.tar.gz -> zstd-${ZSTD_COMMIT}.tar.gz"

LICENSE="GPL-3+ GPL-2+ LGPL-3+ MIT BSD Boost-1.0"
SLOT="0"
IUSE="camera +cubeb discord +framegen llvm lto pgo +reshade +room +sdl udev +usb web-applet +web-service wifi"

# CPM descarga en la configuración las dependencias que no encuentra en el sistema
# (sirit, frozen, ReShade, Streamline, tzdb…), así que necesita red.
RESTRICT="network-sandbox test"

RDEPEND="
	app-arch/lz4:=
	app-arch/zstd:=
	dev-libs/boost:=[context]
	dev-libs/libfmt:=
	dev-libs/openssl:=
	dev-libs/quazip[qt6(+)]
	dev-qt/qtbase:6[concurrent,dbus,gui,network,widgets]
	dev-qt/qtcharts:6
	media-libs/libsdl3[haptic(+),joystick(+),sound(+),video(+)]
	media-libs/libva
	media-libs/opus
	media-libs/vulkan-loader
	media-libs/libpulse
	media-video/ffmpeg:=
	net-libs/enet:1.3=
	virtual/libudev:=
	camera? ( dev-qt/qtmultimedia:6 )
	cubeb? ( media-libs/cubeb )
	discord? ( dev-libs/discord-rpc )
	llvm? ( llvm-core/llvm:= )
	usb? ( dev-libs/libusb:1 )
	web-applet? ( dev-qt/qtwebengine:6[widgets] )
	wifi? ( net-wireless/wireless-tools )
"
DEPEND="${RDEPEND}
	dev-cpp/nlohmann_json
	dev-util/spirv-headers
	dev-util/vulkan-headers
	amd64? ( dev-libs/xbyak )
"
BDEPEND="
	dev-qt/qttools:6[linguist]
	dev-util/glslang
	dev-util/spirv-tools
	virtual/pkgconfig
	pgo? (
		llvm-core/clang
		llvm-core/lld
		llvm-core/llvm
	)
	lto? ( llvm-core/lld )
"

src_unpack() {
	git-r3_src_unpack
	default
}

src_prepare() {
	cmake_src_prepare

	# cpp-httplib nuevo: Request::params es httplib::Params, un contenedor propio
	# (antes era std::multimap). ParseCallback sigue esperando un std::multimap,
	# así que se convierte en la llamada; vale para la versión vieja y la nueva
	grep -rlF 'ParseCallback(request.params' src \
		| xargs -r sed -i 's/ParseCallback(request\.params/ParseCallback(std::multimap<std::string, std::string>(request.params.begin(), request.params.end())/' \
		|| die
}

src_configure() {
	# El eclass añade su propio -DCMAKE_BUILD_TYPE al final; así se respeta Release
	CMAKE_BUILD_TYPE=Release

	if use pgo; then
		# El perfil es de clang: con PGO se fuerza clang aunque el sistema use GCC
		export CC="${CHOST}-clang" CXX="${CHOST}-clang++"
		strip-unsupported-flags

		# El perfil lo genera upstream con LLVM 23; un clang más viejo no puede leerlo
		local llvmbin
		llvmbin="$(dirname "$(readlink -f "$(type -P "${CC}")")")" || die
		if [[ -x ${llvmbin}/llvm-profdata ]]; then
			"${llvmbin}/llvm-profdata" show "${S}/eglantine.profdata" >/dev/null 2>&1 ||
				die "El clang de ${llvmbin} no entiende eglantine.profdata (hace falta un LLVM más nuevo; upstream usa LLVM 23)"
		fi

		append-flags "-fprofile-use=${S}/eglantine.profdata" \
			-Wno-backend-plugin -Wno-profile-instr-unprofiled -Wno-profile-instr-out-of-date
	fi

	# El LTO lo controla ENABLE_LTO (CMake pone -flto, ThinLTO con clang);
	# se quitan los -flto que vengan de make.conf para no duplicarlos
	filter-lto
	if tc-is-clang; then
		# Con clang: lld (como upstream; mold necesitaría el plugin LLVMgold para LTO)
		# y las herramientas de LLVM, porque el ar de binutils no entiende el bitcode de LTO
		append-ldflags -fuse-ld=lld
		local llvmbin
		llvmbin="$(dirname "$(readlink -f "$(type -P "${CC:-clang}")")")" || die
		export AR="${llvmbin}/llvm-ar" NM="${llvmbin}/llvm-nm" RANLIB="${llvmbin}/llvm-ranlib"
	fi

	# Upstream renombró las opciones YUZU_* a LICHII_*: con el nombre viejo CMake las
	# ignoraba (entre otras cosas, instalaba eden-room, que choca con Eden)
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DLICHII_TESTS=OFF
		-DENABLE_WERROR=OFF
		-DENABLE_QT=ON
		-DENABLE_QT_TRANSLATION=ON
		-DLICHII_USE_BUNDLED_QT=OFF
		-DLICHII_USE_BUNDLED_SDL3=OFF
		-DLICHII_USE_BUNDLED_FFMPEG=OFF
		-DLICHII_USE_BUNDLED_OPENSSL=OFF
		-DLICHII_CMD=$(usex sdl)
		-DLICHII_ROOM=$(usex room)
		-DLICHII_ROOM_STANDALONE=$(usex room)
		-DLICHII_USE_QT_MULTIMEDIA=$(usex camera)
		-DLICHII_USE_QT_WEB_ENGINE=$(usex web-applet)
		-DLICHII_DISABLE_LLVM=$(usex !llvm)
		-DDYNARMIC_USE_LLVM=$(usex llvm)
		-DENABLE_CUBEB=$(usex cubeb)
		-DENABLE_LIBUSB=$(usex usb)
		-DENABLE_LSFG=$(usex framegen)
		-DENABLE_RESHADE=$(usex reshade)
		-DENABLE_WEB_SERVICE=$(usex web-service)
		-DENABLE_WIFI_SCAN=$(usex wifi)
		-DLICHII_INSTALL_UDEV_RULES=OFF
		-DENABLE_UPDATE_CHECKER=OFF
		-Dhttplib_FORCE_BUNDLED=ON
		-DVulkanHeaders_FORCE_BUNDLED=ON
		-DVulkanUtilityLibraries_FORCE_BUNDLED=ON
		-DUSE_CCACHE=OFF
		-DUSE_DISCORD_PRESENCE=$(usex discord)
		-DENABLE_LTO=$(usex lto)
		-DLICHII_BUILD_PLATFORM=gentoo
		-Dzstd_CUSTOM_DIR="${WORKDIR}/zstd-${ZSTD_COMMIT}"
	)
	[[ ${PV} != 9999 ]] && mycmakeargs+=( -DLICHII_BUILD_TAG="build-${PV}" )

	# El LLVM más nuevo instalado: Gentoo lo pone en su propio prefijo
	if use llvm; then
		local llvmcmake
		llvmcmake=$(ls -d "${ESYSROOT}"/usr/lib/llvm/*/$(get_libdir)/cmake/llvm 2>/dev/null \
			| sort -V | tail -n1)
		[[ -n ${llvmcmake} ]] || die "no encuentro LLVM"
		mycmakeargs+=( -DLLVM_DIR="${llvmcmake}" )
	fi

	# Para LTO CMake usa CMAKE_<LANG>_COMPILER_AR/RANLIB y los busca con el prefijo del
	# compilador (x86_64-pc-linux-gnu-llvm-ar), que LLVM no instala: se le dan a mano
	if tc-is-clang; then
		mycmakeargs+=(
			-DCMAKE_C_COMPILER_AR="${AR}"
			-DCMAKE_CXX_COMPILER_AR="${AR}"
			-DCMAKE_C_COMPILER_RANLIB="${RANLIB}"
			-DCMAKE_CXX_COMPILER_RANLIB="${RANLIB}"
		)
	fi

	cmake_src_configure
}

src_install() {
	cmake_src_install

	# El ejecutable de línea de comandos sigue llamándose eden-cli y choca con Eden
	if use sdl; then
		mv "${ED}"/usr/bin/{eden-cli,lichii-cli} || die
	fi
	# El servidor de salas se llama igual en Eden y en sus forks
	if use room; then
		mv "${ED}"/usr/bin/{eden,lichii}-room || die
	fi

	# Con nombre propio para no chocar con las reglas que instala Eden
	if use udev; then
		newudevrules dist/72-eden-input.rules 72-lichii-input.rules
	fi
}

pkg_postinst() {
	xdg_pkg_postinst
	use udev && udev_reload
	elog "Lichii comparte las carpetas de datos y la configuración de Eden/Eglantine."
	elog "Haz copia de tus partidas antes de probar builds experimentales."
}

pkg_postrm() {
	xdg_pkg_postrm
	use udev && udev_reload
}
