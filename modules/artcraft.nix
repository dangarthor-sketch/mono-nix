# Ofimática ArtCraft (https://github.com/storytold): WordCraft (textos),
# GridCraft (hojas de cálculo), DeckCraft (presentaciones), PdfCraft (leer y
# editar PDF) y DesignCraft (maquetación y diseño de páginas). Sustituyen a
# LibreOffice. No están en nixpkgs, así que se usan los AppImage oficiales de
# cada versión estable, envueltos con appimageTools para que funcionen en NixOS.
#
# Actualizar: cambia `version` y `hash` (el sha256 de la release de GitHub,
# o `nix store prefetch-file <url>`) y reconstruye.
# Ojo: todas están en fase alfa.
{ pkgs, ... }:
let
  mkCraft = { pname, version, hash, name }:
    let
      src = pkgs.fetchurl {
        url = "https://github.com/storytold/${pname}/releases/download/v${version}/${pname}-${version}-linux-x86_64.AppImage";
        inherit hash;
      };
      contents = pkgs.appimageTools.extract { inherit pname version src; };
    in
    pkgs.appimageTools.wrapType2 {
      inherit pname version src;
      # Fuentes y traducciones compartidas de la suite (están en nixpkgs)
      extraPkgs = p: [ p.craft-fonts p.craft-i18n p.hunspell p.hunspellDicts.es_ES p.hunspellDicts.en_US ];
      # Menú de apps: el .desktop y los iconos que trae el AppImage
      extraInstallCommands = ''
        for d in ${contents}/*.desktop ${contents}/usr/share/applications/*.desktop; do
          [ -f "$d" ] || continue
          install -Dm444 "$d" "$out/share/applications/$(basename "$d")"
          sed -i "s|^Exec=[^ ]*|Exec=$out/bin/${pname}|; s|^TryExec=.*||" "$out/share/applications/$(basename "$d")"
        done
        if [ -d ${contents}/usr/share/icons ]; then
          mkdir -p $out/share
          cp -r ${contents}/usr/share/icons $out/share/
        fi
        for i in ${contents}/*.png ${contents}/*.svg; do
          [ -f "$i" ] && install -Dm444 "$i" "$out/share/pixmaps/$(basename "$i")"
        done
        # Si el AppImage no trae .desktop, crear uno
        if ! ls $out/share/applications/*.desktop >/dev/null 2>&1; then
          install -Dm444 /dev/stdin $out/share/applications/${pname}.desktop <<EOF
        [Desktop Entry]
        Type=Application
        Name=${name}
        Exec=$out/bin/${pname} %F
        Icon=${pname}
        Categories=Office;
        EOF
        fi
      '';
      meta = {
        description = "${name} (ArtCraft)";
        homepage = "https://github.com/storytold/${pname}";
        license = with pkgs.lib.licenses; [ mit asl20 ];
        platforms = [ "x86_64-linux" ];
        mainProgram = pname;
      };
    };

  wordcraft = mkCraft {
    pname = "wordcraft"; version = "0.21.0"; name = "WordCraft";
    hash = "sha256:caeeab2eb38eb289b556670c565f792bad98ffe587dba045f7a7c281e107f863";
  };
  gridcraft = mkCraft {
    pname = "gridcraft"; version = "0.20.0"; name = "GridCraft";
    hash = "sha256:1dbbf8f11a7a3af6dff2b7d094107a26e2ff2a5014d5fb9a9553707c0f1d2235";
  };
  deckcraft = mkCraft {
    pname = "deckcraft"; version = "0.20.0"; name = "DeckCraft";
    hash = "sha256:55343fb3b2dcb1ffca35623b0f8321cdee59639edfad2c66a30bfba960058ed0";
  };
  pdfcraft = mkCraft {
    pname = "pdfcraft"; version = "0.23.2"; name = "PdfCraft";
    hash = "sha256:8d92fda7d2f6d0c61cb753f025454197a5f4b6d0fe90fa6ce887fd2a0a7a5459";
  };
  designcraft = mkCraft {
    pname = "designcraft"; version = "0.22.0"; name = "DesignCraft";
    hash = "sha256:f848d467e462c408dcab166d70f4c1b4a847cc0d2975e593441f03d752a7efa4";
  };
in
{
  environment.systemPackages = [ wordcraft gridcraft deckcraft pdfcraft designcraft ];
}
