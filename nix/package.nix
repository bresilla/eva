{
  lib,
  rustPlatform,
  pkg-config,
  makeWrapper,
  wayland,
  libxkbcommon,
  vulkan-loader,
  libglvnd,
  pipewire,
  pam,
  udev,
  gcr_4,
  glib,
  json-glib,
  adwaita-fonts,
  victor-mono,
  roboto,
  material-symbols,
  ibm-plex,
  nerd-fonts,
  noto-fonts-color-emoji,
  coreutils,
  gnugrep,
  gnused,
  runtimeShell,
  src,
  version,
  morfSrc,
}:
let
  fonts = [
    { package = roboto; name = "Roboto-Regular.ttf"; }
    { package = material-symbols; name = "MaterialSymbolsRounded*.ttf"; }
    { package = ibm-plex; name = "IBMPlexMono-Regular.otf"; }
    { package = nerd-fonts."m+"; name = "M+1NerdFont-Regular.ttf"; }
    { package = nerd-fonts.caskaydia-cove; name = "CaskaydiaCoveNerdFont-Regular.ttf"; }
    { package = noto-fonts-color-emoji; name = "NotoColorEmoji.ttf"; }
  ];

  skinFonts = lib.makeSearchPath "share/fonts" (
    (map (font: font.package) fonts)
    ++ [
      adwaita-fonts
      (ibm-plex.override { families = [ "mono" "sans" "sans-jp" ]; })
      victor-mono
    ]
  );

  runtimeLibs = [
    vulkan-loader
    libglvnd
    pipewire
    pam
    udev
    wayland
    libxkbcommon
  ];
in
rustPlatform.buildRustPackage {
  pname = "evaa";
  inherit version;

  src = lib.cleanSourceWith {
    inherit src;
    filter = path: _type:
      let name = baseNameOf path; in
      name != "target" && name != "result";
  };

  cargoLock = {
    lockFile = ../Cargo.lock;
    outputHashes."luna-0.5.1" = "sha256-EhvZkQ5QKMh8o/tR6y46LARN2SOsv2FF3hU49oX7Mbg=";
  };

  postPatch = ''
    substituteInPlace Cargo.toml \
      --replace-fail '/home/bresilla/data/code/paneworks/morf/crates/frontend/morf' '${morfSrc}/crates/frontend/morf'
  '';

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = [
    wayland
    libxkbcommon
    gcr_4
    glib
    json-glib
  ];

  preCheck = ''
    export EVA_FAKE_AUDIO=1
    export HOME=$(mktemp -d)
    export XDG_RUNTIME_DIR="$HOME/run"
    mkdir -p "$XDG_RUNTIME_DIR"
  '';

  postInstall = ''
    tree="$out/share/eva"
    mkdir -p "$tree"
    for part in shell lock greet themes skins models lib apps; do
      cp -R ${src}/$part "$tree/"
    done
    cp ${src}/morf.lua "$tree/morf.lua"
    chmod -R u+w "$tree"

    mkdir -p "$tree/library"
    cp -R ${morfSrc}/library/lib "$tree/library/"
    cp -R ${morfSrc}/library/skins "$tree/library/"
    chmod -R u+w "$tree/library"

    mkdir -p "$tree/fonts" "$out/share/fonts"
    for part in shell lock greet; do
      if [ -d "$tree/$part/fonts" ] && [ ! -L "$tree/$part/fonts" ]; then
        cp -R "$tree/$part/fonts/." "$tree/fonts/"
      fi
      rm -rf "$tree/$part/fonts"
      ln -s ../fonts "$tree/$part/fonts"
      cat > "$tree/$part/appearance-default.json" <<'JSON'
    { "theme": "tsugumori", "font": "" }
    JSON
    done
    ${lib.concatMapStringsSep "\n" (font: ''
      found=$(find ${font.package}/share/fonts -name ${lib.escapeShellArg font.name} | sort | head -n 1)
      if [ -z "$found" ]; then
        echo "no ${font.name} in ${font.package}" >&2
        exit 1
      fi
      ln -s "$found" "$tree/fonts/"
      mkdir -p "$out/share/fonts/${font.package.pname or font.package.name}"
      cp -rs ${font.package}/share/fonts/. "$out/share/fonts/${font.package.pname or font.package.name}/"
    '') fonts}

    $CC -std=gnu11 -O2 -Wall -Wextra -Werror ${src}/helpers/keyring/eva-keyring.c \
      $(pkg-config --cflags --libs gcr-4 gio-unix-2.0 json-glib-1.0) \
      -o "$out/bin/eva-keyring"
    $CC -std=gnu11 -O2 -Wall -Wextra -Werror ${src}/helpers/pointer/eva-virtual-pointer.c \
      -o "$out/bin/eva-virtual-pointer"

    wrapProgram "$out/bin/evaa" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --set-default EVAA_ROOT "$out/share/eva" \
      --set-default EVA_KEYRING_HELPER "$out/bin/eva-keyring" \
      --set-default EVA_SCREENSHOT_TOOL "$out/bin/eva-screenshot" \
      --suffix MORF_FONT_PATH : ${skinFonts}

    launcher() {
      printf '#!%s\nexport EVAA="''${EVAA:-%s}"\nexport MORF="''${MORF:-%s}"\nexport PATH="$PATH:%s"\nexec %s %s "$@"\n' \
        ${runtimeShell} "$out/bin/evaa" "$out/bin/evaa" ${lib.makeBinPath [ coreutils gnugrep gnused ]} \
        ${runtimeShell} "$2" > "$out/bin/$1"
      chmod +x "$out/bin/$1"
    }

    mkdir -p "$out/share/applications"
    for folder in "$tree"/apps/*/; do
      tool=$(basename "$folder")
      for entry in "$folder"/*.desktop; do
        if [ -e "$entry" ]; then cp "$entry" "$out/share/applications/"; fi
      done
      [ -f "$folder/app.lua" ] || [ -f "$folder/cli" ] || continue
      printf '{ "theme": "tsugumori", "font": "" }\n' > "$folder/appearance-default.json"
      if [ -f "$folder/cli" ]; then
        launcher "eva-$tool" "$folder/cli"
      else
        launcher "eva-$tool" "$tree/apps/launch $tool"
      fi
    done
    for command in "$tree"/apps/bin/*; do
      launcher "$(basename "$command")" "$command"
    done

    cp -RL ${src}/nix/nixos "$out/nixos"
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME=$(mktemp -d)
    export XDG_RUNTIME_DIR="$HOME/run"
    export EVA_FAKE_AUDIO=1
    mkdir -p "$XDG_RUNTIME_DIR"
    "$out/bin/evaa" --version | grep -q "evaa ${version}"
    "$out/bin/evaa" skins | grep -q "eva_tsugumori"
    "$out/bin/evaa" apps | grep -q "clipboard"
    "$out/bin/evaa" check shell
    "$out/bin/evaa" check lock -- window preview
    "$out/bin/evaa" check greet -- preview
    runHook postInstallCheck
  '';

  passthru.fontPackages = map (font: font.package) fonts;

  meta = {
    description = "Evaa desktop shell, lock screen, greeter and apps built on Morf";
    homepage = "https://github.com/bresilla/eva";
    license = lib.licenses.mit;
    mainProgram = "evaa";
    platforms = lib.platforms.linux;
  };
}
