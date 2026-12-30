# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_FONTS_REV="b076417b5880bd4154bd22f00695b1d28c6bea83"
CRAFT_I18N_REV="866aff71dd63d8369eb100b9c432b5af1400c22a"
inherit craft-cargohome

DESCRIPTION="Read, organize and protect PDFs; written from scratch in pure Rust"
LICENSE+=" fonts? ( OFL-1.1 )"
KEYWORDS="~amd64"
IUSE+=" +mcp +ocr"
LICENSE+=" ocr? ( CC-BY-SA-4.0 )"
# Modelos de reconocimiento de texto: los mismos que lleva el paquete oficial.
# Las direcciones no llevan versión; si un día cambian, el Manifest avisará.
SRC_URI+="
	ocr? (
		https://ocrs-models.s3-accelerate.amazonaws.com/text-detection.onnx
			-> ocrs-text-detection-a917b23dbd95.onnx
		https://ocrs-models.s3-accelerate.amazonaws.com/text-recognition.onnx
			-> ocrs-text-recognition-86c145c2edb9.onnx
	)
"

CRAFT_PKGS=( pdfcraft pdfcraft-cli )

src_compile() {
	# Todas las opciones de la app tienen su USE
	local CRAFT_NO_DEFAULT_FEATURES=1
	local CRAFT_FEATURES=(
		$(usev mcp pdfcraft-cli/mcp)
	)
	craft-cargohome_src_compile
}

src_install() {
	craft-cargohome_src_install

	if use ocr; then
		insinto /usr/share/pdfcraft/models
		newins "${DISTDIR}"/ocrs-text-detection-a917b23dbd95.onnx text-detection.onnx
		newins "${DISTDIR}"/ocrs-text-recognition-86c145c2edb9.onnx text-recognition.onnx
	fi
}
