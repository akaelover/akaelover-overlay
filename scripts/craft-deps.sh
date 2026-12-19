#!/usr/bin/env bash
# Genera y publica el tarball de dependencias (cargo-home) de una app Craft.
#
# Uso:  scripts/craft-deps.sh <dueño/repo> <versión> [nombre-paquete]
# Ej.:  scripts/craft-deps.sh storytold/materialcraft 0.5.0
#       scripts/craft-deps.sh tangency-labs/solidcraft 0.62.0
#
# Ejecutar como tu usuario (con red y con gh autenticado), no como root.
set -euo pipefail

repo=${1:?falta dueño/repo}
pv=${2:?falta versión}
pn=${3:-${repo#*/}}
p="${pn}-${pv}"
src="${CRAFT_SRC:-$HOME/src}/${repo#*/}"
overlay_repo="akaelover/akaelover-overlay"

if [[ -d ${src}/.git ]]; then
	git -C "${src}" fetch --tags --force -q
else
	git clone -q "https://github.com/${repo}" "${src}"
fi
git -C "${src}" checkout -q "v${pv}"

cd "${src}"
rm -rf cargo-home
CARGO_HOME="$PWD/cargo-home" cargo fetch --locked
# Solo lo que exista: hay apps sin dependencias git (p. ej. SolidCraft)
parts=()
for d in cargo-home/registry/cache cargo-home/registry/index cargo-home/git; do
	[[ -d ${d} ]] && parts+=( "${d}" )
done
tar -cJf "${p}-deps.tar.xz" "${parts[@]}"
ls -lh "${p}-deps.tar.xz"

gh release create "${p}-deps" "${p}-deps.tar.xz" \
	-R "${overlay_repo}" -t "${p} deps" -n "" \
	|| gh release upload "${p}-deps" "${p}-deps.tar.xz" -R "${overlay_repo}" --clobber

sudo cp "${p}-deps.tar.xz" "$(portageq distdir)/"

# Limpieza: la única copia que hace falta es la de distfiles
rm -rf cargo-home "${p}-deps.tar.xz"
echo ">>> Listo: ${p}-deps.tar.xz publicado y copiado a distfiles"
