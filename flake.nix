# USAGE
#   nix develop              # enter the default shell
#   nix develop .#full       # enter the shell with heavy Qt Designer tools
#   nix build                # build the project (if outputs.packages is wired)
{
  description = "Rust + Quickshell QML + Python development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # OPTION A — official self-hosted repo (correct URL)
    # Use if you want the flake to manage quickshell version too.
    # quickshell = {
    #   url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      rust-overlay,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ rust-overlay.overlays.default ];
          config.allowUnfree = true;
        };

        rustToolchain =
          if builtins.pathExists ./rust-toolchain.toml then
            pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml
          else
            pkgs.rust-bin.stable.latest.default.override {
              extensions = [
                "rust-src"
                "rust-analyzer"
                "clippy"
                "rustfmt"
              ];
            };

        pythonEnv = pkgs.python312.withPackages (
          ps: with ps; [
            dbus-python
            pyyaml
            toml
            requests
            rich
            click
            watchdog
            pytest
            pytest-asyncio
            black
            mypy
            ruff
          ]
        );

        qt6Packages = with pkgs.qt6; [
          qtbase
          qtdeclarative # includes Quick Controls 2 in Qt6
          qtsvg
          qtwayland
          qt5compat
        ];

        nativeBuildInputs = with pkgs; [
          pkg-config
          cmake
          ninja
          rustToolchain
          maturin
        ];

        buildInputs =
          with pkgs;
          [
            openssl
            openssl.dev
            zlib
            dbus
            dbus.dev
            wayland
            wayland-protocols
            libxkbcommon
          ]
          ++ qt6Packages;
        # NOTE: quickshell is NOT in buildInputs — it's already on your system.
        # The shell just needs to know where its QML plugins live (see shellHook).

        shellHook = ''
          export RUST_LOG=''${RUST_LOG:-debug}
          export RUST_BACKTRACE=''${RUST_BACKTRACE:-1}
          export RUST_SRC_PATH="${rustToolchain}/lib/rustlib/src/rust/library"
          export PKG_CONFIG_PATH="${pkgs.openssl.dev}/lib/pkgconfig:$PKG_CONFIG_PATH"

          export QT_PLUGIN_PATH="${pkgs.qt6.qtbase}/${pkgs.qt6.qtbase.qtPluginPrefix}"
          export QML2_IMPORT_PATH="${pkgs.qt6.qtdeclarative}/lib/qml"
          export QT_QPA_PLATFORM=''${QT_QPA_PLATFORM:-wayland}

          # OPTION B — system-wide quickshell (your case)
          # Find where the system quickshell installed its QML plugins and append.
          # Common paths — uncomment whichever matches your install:
          # export QML2_IMPORT_PATH="$QML2_IMPORT_PATH:/usr/lib/qml"
          # export QML2_IMPORT_PATH="$QML2_IMPORT_PATH:/usr/local/lib/qml"

          # OPTION C — nixpkgs quickshell (no external flake input needed)
          # If pkgs.quickshell exists in nixpkgs-unstable, uncomment these two lines:
          # export QML2_IMPORT_PATH="$QML2_IMPORT_PATH:${pkgs.quickshell}/lib/qml"
          # and add pkgs.quickshell to buildInputs above.

          export CARGO_HOME=''${CARGO_HOME:-$PWD/.cargo}
          export CARGO_TARGET_DIR=''${CARGO_TARGET_DIR:-$PWD/target}
          mkdir -p "$CARGO_HOME"

          echo ""
          echo "╔══════════════════════════════════════════════════════╗"
          echo "║   🦀 Rust + Quickshell QML + 🐍 Python Dev Shell    ║"
          echo "╠══════════════════════════════════════════════════════╣"
          echo "║  rustc  : $(rustc --version)"
          echo "║  cargo  : $(cargo --version)"
          echo "║  python : $(python --version)"
          echo "║  qs     : $(quickshell --version 2>/dev/null || echo 'system install')"
          echo "╚══════════════════════════════════════════════════════╝"
          echo ""
        '';

      in
      {
        devShells.default = pkgs.mkShell {
          inherit nativeBuildInputs buildInputs shellHook;
          packages = [
            pythonEnv
            pkgs.taplo
            pkgs.nil
            pkgs.nixpkgs-fmt
            pkgs.qt6.qttools # qmllint, qmlformat, qmlls
          ];
          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath buildInputs;
          PKG_CONFIG_PATH = pkgs.lib.makeSearchPathOutput "dev" "lib/pkgconfig" buildInputs;
        };

        formatter = pkgs.nixpkgs-fmt;
      }
    );
}
