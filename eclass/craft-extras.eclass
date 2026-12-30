# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: craft-extras.eclass
# @MAINTAINER:
# Juan Pedro <juanpedro@tuta.io>
# @SUPPORTED_EAPIS: 8
# @BLURB: Tipografías y traducciones que las apps Craft incluyen al compilar
# @DESCRIPTION:
# Los paquetes oficiales de las Craft se compilan con dos repositorios más:
# craft-fonts (tipografías) y craft-i18n (traducciones). Sin ellos compilan
# igual, pero salen sin esas tipografías y con la interfaz solo en inglés.
#
# El ebuild define los commits antes del inherit, y este eclass pone los USE,
# las descargas (CRAFT_EXTRAS_URI) y las variables que lee cada build.rs
# (craft-extras_export, que hay que llamar en src_configure).

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} no soportado" ;;
esac

if [[ -z ${_CRAFT_EXTRAS_ECLASS} ]]; then
_CRAFT_EXTRAS_ECLASS=1

# @ECLASS_VARIABLE: CRAFT_FONTS_REV
# @PRE_INHERIT
# @DEFAULT_UNSET
# @DESCRIPTION:
# Commit de storytold/craft-fonts (craft-fonts-ref en el release.yml de la app).

# @ECLASS_VARIABLE: CRAFT_I18N_REV
# @PRE_INHERIT
# @DEFAULT_UNSET
# @DESCRIPTION:
# Commit de storytold/craft-i18n (archivo craft-i18n.rev de la app).

# @ECLASS_VARIABLE: CRAFT_EXTRAS_URI
# @OUTPUT_VARIABLE
# @DESCRIPTION:
# Descargas para añadir a SRC_URI.
CRAFT_EXTRAS_URI=""

if [[ -n ${CRAFT_FONTS_REV} ]]; then
	IUSE+=" +fonts"
	CRAFT_EXTRAS_URI+="
		fonts? (
			https://github.com/storytold/craft-fonts/archive/${CRAFT_FONTS_REV}.tar.gz
				-> craft-fonts-${CRAFT_FONTS_REV}.tar.gz
		)
	"
fi

if [[ -n ${CRAFT_I18N_REV} ]]; then
	IUSE+=" +nls"
	CRAFT_EXTRAS_URI+="
		nls? (
			https://github.com/storytold/craft-i18n/archive/${CRAFT_I18N_REV}.tar.gz
				-> craft-i18n-${CRAFT_I18N_REV}.tar.gz
		)
	"
fi

# @FUNCTION: craft-extras_export
# @DESCRIPTION:
# Indica a la compilación dónde están las tipografías y las traducciones. Con
# *_REQUIRED=1, si falta algo la compilación falla en vez de quitarlo en silencio.
craft-extras_export() {
	if [[ -n ${CRAFT_FONTS_REV} ]] && use fonts; then
		export CRAFT_FONTS_DIR="${WORKDIR}/craft-fonts-${CRAFT_FONTS_REV}"
		export CRAFT_FONTS_REQUIRED=1
		[[ -d ${CRAFT_FONTS_DIR}/fonts ]] || die "faltan las tipografías en ${CRAFT_FONTS_DIR}"
	fi
	if [[ -n ${CRAFT_I18N_REV} ]] && use nls; then
		export CRAFT_I18N_DIR="${WORKDIR}/craft-i18n-${CRAFT_I18N_REV}"
		export CRAFT_I18N_REQUIRED=1
		[[ -d ${CRAFT_I18N_DIR}/locales ]] || die "faltan las traducciones en ${CRAFT_I18N_DIR}"
	fi
}

fi
