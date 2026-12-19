{
  description = "evaa: a desktop shell, lock screen, greeter and apps built on morf";

  nixConfig = {
    extra-substituters = [ "https://cache.bresilla.com/bresilla" ];
    extra-trusted-public-keys = [ "bresilla:zsecaZYIrjCJQS4AuGPmEVU5PRkiMmB/Mds3KaCzTvE=" ];
  };

  inputs = {
    # The morf Rust library crate source linked into the evaa binary.
    morf.url = "github:paneworks/morf/develop";
    nixpkgs.follows = "morf/nixpkgs";
    flake-utils.follows = "morf/flake-utils";
    rust-overlay.follows = "morf/rust-overlay";
  };

  outputs =
    { self, nixpkgs, flake-utils, rust-overlay, morf, ... }:
    let
      version = builtins.head (builtins.match ''.*version = "([0-9.]+)".*''
        (builtins.replaceStrings [ "\n" ] [ " " ] (builtins.readFile ./morf.lua)));
    in
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ rust-overlay.overlays.default ];
        };
        rustPlatform = pkgs.makeRustPlatform {
          cargo = pkgs.rust-bin.stable.latest.minimal;
          rustc = pkgs.rust-bin.stable.latest.minimal;
        };
        evaa = pkgs.callPackage ./nix/package.nix {
          inherit version rustPlatform;
          src = self;
          morfSrc = morf;
        };
        machine =
          extra:
          pkgs.writeText "eva-module-eval" (builtins.unsafeDiscardStringContext
            (nixpkgs.lib.nixosSystem {
              inherit system;
              modules = [
                self.nixosModules.default
                ./nix/machine.nix
                extra
              ];
            }).config.system.build.toplevel.drvPath);
      in
      {
        packages = {
          default = evaa;
          inherit evaa;
          eva = evaa;
        };
        vmTests = {
          login-test = pkgs.testers.runNixOSTest (
            import ./nix/tests/login.nix {
              module = self.nixosModules.default;
              wallpaper = ./tests/fixtures/wallpaper.png;
            }
          );
          touch-test = pkgs.testers.runNixOSTest (
            import ./nix/tests/touch.nix {
              module = self.nixosModules.default;
              wallpaper = ./tests/fixtures/wallpaper.png;
            }
          );
          clock-test = pkgs.testers.runNixOSTest (
            import ./nix/tests/clock.nix {
              eva = evaa;
            }
          );
          windows-test = pkgs.testers.runNixOSTest (
            import ./nix/tests/windows.nix {
              module = self.nixosModules.default;
              wallpaper = ./tests/fixtures/wallpaper.png;
              only = builtins.getEnv "EVA_VM_ONLY";
            }
          );
          system-test = pkgs.testers.runNixOSTest (
            import ./nix/tests/system.nix {
              module = self.nixosModules.default;
              wallpaper = ./tests/fixtures/wallpaper.png;
            }
          );
        };
        release = {
          inherit evaa;
          eva = evaa;
        };
        checks = {
          inherit evaa;
          module = machine { };
          module-plain = machine { programs.eva.seamless.enable = false; };
          module-no-touch = machine { programs.eva.touch.enable = false; };
          module-pointer = machine { programs.eva.touch.virtualPointer = true; };
          module-phone = machine {
            programs.eva.phone = {
              enable = true;
              suspendTimeout = 900;
              wakeDevices = [ "/sys/devices/platform/modem" ];
              alwaysOn = true;
            };
          };
          module-hardware = machine {
            programs.eva.hardware = {
              tabletSwitch = { enable = true; name = "Intel HID switches"; };
              chargeLimit = true;
              usbTether = true;
              hotspot = true;
              ddc.enable = true;
            };
          };
          module-remap = machine { programs.eva.remap.enable = true; };
          module-fixed = machine {
            programs.eva.idle = {
              lockTimeout = 300;
              screenOffTimeout = 330;
              suspendTimeout = 900;
            };
            programs.eva.lock.settings.grace_seconds = 0;
            programs.eva.greeter.keyboardLayouts = "us,de";
          };
        };
        devShells.default = pkgs.mkShell {
          packages = [
            evaa
            pkgs.rust-bin.stable.latest.minimal
            pkgs.pkg-config
            pkgs.coreutils
            pkgs.git-cliff
            pkgs.lua5_4
            pkgs.taskwarrior3
            pkgs.sway
            pkgs.grim
            pkgs.wtype
            pkgs.dbus
            pkgs.jq
            pkgs.squashfsTools
            pkgs.wl-clipboard
            pkgs.tesseract
            pkgs.zbar
            pkgs.ffmpeg-headless
            pkgs.curl
            pkgs.python3
            pkgs.zenity
            pkgs.libnotify
          ];
          MORF_FONT_PATH = pkgs.lib.makeSearchPath "share/fonts" evaa.fontPackages;
          EVA_KEYRING_HELPER = "${evaa}/bin/eva-keyring";
        };
      }
    )
    // {
      nixosModules.default = import ./nix/nixos {
        packages = system: {
          inherit (self.packages.${system}) evaa eva;
        };
      };
      nixosModules.eva = self.nixosModules.default;
      nixosModules.evaa = self.nixosModules.default;
    };
}
