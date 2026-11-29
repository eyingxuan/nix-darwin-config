{
  description = "yxeng nix-darwin config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # nixpkgs.url = "github:NixOS/nixpkgs/8809585e6937d0b07fc066792c8c9abf9c3fe5c4";
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      home-manager,
      nixpkgs,
    }:
    let
      configuration =
        { pkgs, ... }:
        {
          # List packages installed in system profile. To search by name, run:
          # $ nix-env -qaP | grep wget
          environment.systemPackages = with pkgs; [
            ispell
            nixfmt-rfc-style
            ripgrep
            aerospace
            wabt
            go-grip
          ];

          environment.interactiveShellInit = ''
            if [ -n "$REX_BIN_DIR" ]; then
              export PATH="$REX_BIN_DIR:$PATH"
            fi
          '';

          environment.systemPath = [ "/opt/homebrew/bin" ];

          homebrew = {
            enable = true;
            enableZshIntegration = true;

            onActivation.autoUpdate = true;
            onActivation.upgrade = true;
            # Bundle cleanup also removes App Store apps absent from masApps.
            onActivation.cleanup = "uninstall";

            masApps = {
              "1Password for Safari" = 1569813296;
              "Fill Window for Video" = 6788161965;
              "WireGuard" = 1451685025;
              "Xcode" = 497799835;
            };

            taps = [
              {
                name = "yxeng/vibes";
                clone_target = "https://forgejo.apps.lab.home.arpa/yxeng/vibes.git";
                trusted = true;
              }
              {
                name = "d12frosted/emacs-plus";
                trusted = true;
              }
              {
                name = "withgraphite/tap";
                trusted = true;
              }
            ];

            brews = [
              "codex-acp"
              "withgraphite/tap/graphite"
              "pi-coding-agent"
              "iperf3"
              "fio"
              "git-town"
              "deepanshumishraa/tap/leaf"
            ];

            casks = [
              {
                name = "yxeng/vibes/alcove";
                args.appdir = "/Applications";
              }
              "1password-cli"
              "chatgpt" # Codex desktop (replaces the deprecated codex-app cask).
              "claude-code"
              "codex"
              "tailscale-app"
              "legcord"
              "d12frosted/emacs-plus/emacs-plus-app"
              "kitty"
              "appcleaner"
              "spotify"
              "istat-menus@6"
              "whatsapp"
            ];
          };

          # Match the saved Dock preferences; leave unspecified macOS defaults alone.
          system.defaults.dock = {
            tilesize = 33;
            show-recents = false;
            expose-group-apps = true;
            showAppExposeGestureEnabled = true;

            persistent-apps = [
              # Use the app directly; /Applications/Safari.app is a symlink with a shortcut badge.
              "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
              "/System/Applications/Messages.app"
              "/System/Applications/Reminders.app"
              "/System/Applications/Notes.app"
              "/System/Applications/System Settings.app"
              "/System/Applications/Music.app"
              "/Applications/kitty.app"
              "/Applications/Rex.app"
            ];

            persistent-others = [
              {
                folder = {
                  path = "/Users/yingxuan/Downloads";
                  arrangement = "date-added";
                  displayas = "stack";
                  showas = "automatic";
                };
              }
            ];

            wvous-tl-corner = 13; # Lock Screen (with Command held; see modifier below).
            wvous-br-corner = 1; # Disabled.
          };

          # Applies to both built-in and Bluetooth trackpads.
          system.defaults.trackpad.TrackpadThreeFingerDrag = true;

          system.defaults.CustomUserPreferences = {
            "com.apple.HIToolbox" = {
              # U.S. English plus Pinyin - Simplified; keep macOS helper input sources.
              AppleEnabledInputSources = [
                {
                  InputSourceKind = "Keyboard Layout";
                  "KeyboardLayout ID" = 0;
                  "KeyboardLayout Name" = "U.S.";
                }
                {
                  # Enable the parent method as well as its Pinyin mode.
                  InputSourceKind = "Keyboard Input Method";
                  "Bundle ID" = "com.apple.inputmethod.SCIM";
                }
                {
                  # Pinyin is a mode within SCIM, not the input method itself.
                  InputSourceKind = "Input Mode";
                  "Bundle ID" = "com.apple.inputmethod.SCIM";
                  "Input Mode" = "com.apple.inputmethod.SCIM.ITABC";
                }
                {
                  InputSourceKind = "Non Keyboard Input Method";
                  "Bundle ID" = "com.apple.CharacterPaletteIM";
                }
                {
                  InputSourceKind = "Non Keyboard Input Method";
                  "Bundle ID" = "com.apple.PressAndHold";
                }
              ];
            };

            "com.apple.dock" = {
              # Hot corner modifiers have no typed nix-darwin option.
              "wvous-tl-modifier" = 1048576; # Command.
              "wvous-br-modifier" = 0;
            };

            "com.apple.spaces" = {
              "spans-displays" = true;
            };

            "NSGlobalDomain" = {
              "NSWindowShouldDragOnGesture" = true;
            };
          };

          system.primaryUser = "yingxuan";

          users.users.yingxuan = {
            name = "yingxuan";
            home = "/Users/yingxuan";
          };

          nix.settings.trusted-users = [ "yingxuan" ];

          nix.gc = {
            automatic = true;
          };

          # use touch id for sudo
          # security.pam.enableSudoTouchIdAuth = true;
          security.pam.services.sudo_local.touchIdAuth = true;

          security.pki.certificateFiles = [ ./certs/knossos-root-ca.pem ];

          # Auto upgrade nix package and the daemon service.
          # services.nix-daemon.enable = true;
          # nix.package = pkgs.nix;

          # Necessary for using flakes on this system.
          nix.settings.experimental-features = "nix-command flakes";

          # Create /etc/zshrc that loads the nix-darwin environment.
          programs.zsh.enable = true; # default shell on catalina
          # programs.fish.enable = true;

          # Set Git commit hash for darwin-version.
          system.configurationRevision = self.rev or self.dirtyRev or null;

          # Used for backwards compatibility, please read the changelog before changing.
          # $ darwin-rebuild changelog
          system.stateVersion = 5;

          # The platform the configuration will be used on.
          nixpkgs.hostPlatform = "aarch64-darwin";
        };
      mkHost =
        hostConfiguration:
        nix-darwin.lib.darwinSystem {
          modules = [
            configuration
            hostConfiguration
            ./nfs.nix
            home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.yingxuan = import ./home-manager.nix;

              # Optionally, use home-manager.extraSpecialArgs to pass
              # arguments to home.nix
            }
          ];
        };
    in
    {
      # Without a #host suffix, darwin-rebuild uses scutil --get LocalHostName.
      # $ darwin-rebuild build --flake .
      darwinConfigurations = {
        "yxeng-macbook" = mkHost { };
        "yxeng-mac-studio" = mkHost {
          # Reapply the GPU wired memory limit at boot.
          launchd.daemons.iogpu-wired-limit.serviceConfig = {
            ProgramArguments = [
              "/usr/sbin/sysctl"
              "iogpu.wired_limit_mb=124518"
            ];
            RunAtLoad = true;
          };

          homebrew.taps = [
            {
              name = "jundot/omlx";
              clone_target = "https://github.com/jundot/omlx";
              trusted = true;
            }
            {
              name = "openai/tools";
              trusted = true;
            }
          ];
          homebrew.brews = [
            "jundot/omlx/omlx"
            "openai/tools/tart"
            "libvirt"
            "qemu"
            "cdrtools"
          ];
          homebrew.casks = [
            "yxeng/vibes/bakery"
            "appcleaner"
            "freefilesync"
            "monitorcontrol"
            "ltx-desktop"
          ];
        };
      };

      # Expose the package set, including overlays, for convenience.
      darwinPackages = self.darwinConfigurations."yxeng-macbook".pkgs;
    };
}
