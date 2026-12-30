# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_REPO="AlienTechSoftware/notecraft"
inherit craft-cargohome systemd

DESCRIPTION="Notes app with local dictation, written in Rust (community Craft app)"
KEYWORDS="~amd64"
IUSE+=" cups +demo +voice"

# Modelo multilingüe de Whisper, el mismo que lleva el paquete oficial
WHISPER_REV="5359861c739e955e79d9a303bcbc70fb988958b1"
SRC_URI+="
	voice? (
		https://huggingface.co/ggerganov/whisper.cpp/resolve/${WHISPER_REV}/ggml-base-q5_1.bin
			-> whisper.cpp-ggml-base-q5_1-${WHISPER_REV:0:12}.bin
	)
"
LICENSE+=" voice? ( MIT )"
# app-accessibility/whisper-cpp está en GURU
RDEPEND+="
	cups? ( net-print/cups )
	voice? ( app-accessibility/whisper-cpp )
"

CRAFT_PKGS=( notecraft notecraft-cli )

src_compile() {
	# Todas las opciones de la app tienen su USE
	local CRAFT_NO_DEFAULT_FEATURES=1
	local CRAFT_FEATURES=(
		$(usev voice notecraft/voice)
	)
	craft-cargohome_src_compile
}

src_install() {
	craft-cargohome_src_install

	local size
	for size in 32 64 128 256 512; do
		newicon -s ${size} assets/brand/notecraft-${size}.png com.alientechsoftware.notecraft.png
	done

	if use demo; then
		# Cuaderno de bienvenida, en HTML y en CommonMark
		insinto /usr/share/notecraft/demo/welcome-to-notecraft
		doins -r docs/demo/DemoNotebook/.
	fi

	if use voice; then
		insinto /usr/share/notecraft/voice
		newins "${DISTDIR}/whisper.cpp-ggml-base-q5_1-${WHISPER_REV:0:12}.bin" ggml-base-q5_1.bin
		dosym -r /usr/bin/whisper-cli /usr/share/notecraft/voice/whisper-cli
	fi

	if use cups; then
		# Impresora virtual «Send to NoteCraft». El backend corre como root: 0700
		exeinto /usr/libexec/cups/backend
		exeopts -m0700
		doexe packaging/linux/cups/notecraft
		exeopts -m0755
		exeinto /usr/lib/notecraft
		doexe packaging/linux/cups/notecraft-print-deliver
		insinto /usr/share/notecraft/cups
		doins packaging/linux/cups/send-to-notecraft.ppd
		systemd_douserunit packaging/linux/cups/notecraft-print.{path,service}
	fi
}

pkg_postinst() {
	xdg_pkg_postinst

	if use voice; then
		elog "Para dictar, elige una vez en Configuración del dictado:"
		elog "  Programa: ${EPREFIX}/usr/share/notecraft/voice/whisper-cli"
		elog "  Modelo:   ${EPREFIX}/usr/share/notecraft/voice/ggml-base-q5_1.bin"
	fi
	if use cups; then
		elog "Para añadir la impresora «Send to NoteCraft»:"
		elog "  lpadmin -p Send_to_NoteCraft -E -v notecraft:/ \\"
		elog "    -P ${EPREFIX}/usr/share/notecraft/cups/send-to-notecraft.ppd"
		elog "  systemctl --user enable --now notecraft-print.path"
	fi
}
