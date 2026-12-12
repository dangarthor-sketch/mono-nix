# niri-settings: panel de ajustes gráfico (PyQt6) para niri.
# https://github.com/stefonarch/niri-settings
# Solo escribe ~/.config/niri/basicsettings.kdl y keybinds.kdl; config.kdl lo
# sigue generando home-manager (home/niri.nix), que los incluye al final.
{ lib, stdenv, fetchFromGitHub, python3, qt6, xkeyboard_config, makeWrapper }:

let
  python = python3.withPackages (ps: [ ps.pyqt6 ]);
in
stdenv.mkDerivation {
  pname = "niri-settings";
  version = "0-unstable-2026-12-03";

  src = fetchFromGitHub {
    owner = "stefonarch";
    repo = "niri-settings";
    rev = "1c5cfe15c5c41dc94c5bbeb3edda2da0562f8552";
    hash = "sha256-Z0A+W+ya6G9iuseYrULx+uMmny89MhUgvC0nQu0L0V4=";
  };

  nativeBuildInputs = [ qt6.wrapQtAppsHook makeWrapper ];
  buildInputs = [ qt6.qtbase qt6.qtwayland ];
  dontWrapQtApps = true;

  # La app no leía el redondeo de ventanas del archivo y lo volvía a 8 px.
  patches = [ ./niri-settings-corner-radius.patch ];

  postPatch = ''
    substituteInPlace ui/keyboard_tab.py \
      --replace-fail /usr/share/X11/xkb "${xkeyboard_config}/share/X11/xkb"
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/niri-settings/ui $out/share/niri-settings/translations
    cp niri_settings.py $out/lib/niri-settings/
    cp ui/*.py $out/lib/niri-settings/ui/
    cp translations/*.qm $out/share/niri-settings/translations/
    install -Dm644 niri-settings.desktop $out/share/applications/niri-settings.desktop
    install -Dm644 niri-settings.svg $out/share/icons/hicolor/scalable/apps/niri-settings.svg
    makeWrapper ${python}/bin/python3 $out/bin/niri-settings \
      --add-flags $out/lib/niri-settings/niri_settings.py \
      --set PYTHONDONTWRITEBYTECODE 1 \
      --prefix XDG_DATA_DIRS : $out/share \
      "''${qtWrapperArgs[@]}"
    runHook postInstall
  '';

  meta = {
    description = "Configuration GUI for the niri Wayland compositor";
    homepage = "https://github.com/stefonarch/niri-settings";
    license = lib.licenses.gpl2Only;
    mainProgram = "niri-settings";
  };
}
