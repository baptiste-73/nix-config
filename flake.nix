{
  description = "Baptiste's nix-darwin system flake";

  inputs = {
    # Branches stables : moins de casse quand on met à jour rarement.
    # Pour passer à la release suivante, changer les deux numéros en même temps.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, ... }:
  let
    configuration = { pkgs, config, ... }: {

      nixpkgs.config.allowUnfree = true;

      environment.systemPackages = [
        pkgs.neovim
        pkgs.git
        pkgs.ollama
        pkgs.iosevka
        pkgs.hackgen-font
        pkgs.fzf
        pkgs.fd
        pkgs.ripgrep
        # python vient de Homebrew (voir brews ci-dessous) pour que pip soit utilisable
        pkgs.go
        pkgs.yarn
        pkgs.iina
        pkgs.exiftool
        pkgs.pkgconf
        pkgs.qemu
        pkgs.postgresql
      ];

      # Homebrew géré par le flake : tout ce qui n'est pas déclaré ici est
      # désinstallé (et ses données supprimées) à chaque `darwin-rebuild switch`.
      homebrew = {
        enable = true;

        onActivation = {
          cleanup = "zap";
          autoUpdate = true;
          upgrade = true;
        };

        brews = [
          # Shell
          "starship"
          "zoxide"
          "eza"
          "bat"
          "zsh-autosuggestions"
          "zsh-completions"
          "zsh-history-substring-search"
          "zsh-syntax-highlighting"

          # Outils CLI
          "arttime"
          "fastfetch"
          "gh"
          "gnupg"
          "htop"
          "mas"
          "mole"
          "rtk"
          "zellij"

          # Dev
          "colima"
          "llvm"
          "maven"
          "node"
          "openssl"
          "rustup" # keg-only, ajouté au PATH plus bas
          "python@3.14"
          "uv" # remplace pipx : `uv tool install <outil>`

          # IA
          "hf"
          "mlx-lm"

          # Réseau
          "cloudflared"
          "openconnect"

          # Médias
          "ffmpeg"
          "flac"
          "yt-dlp"
        ];

        # Installées en cask plutôt que via Nix : chemin fixe dans /Applications,
        # donc l'icône du Dock ne casse plus à chaque mise à jour.
        casks = [
          "activitywatch"
          "anki"
          "db-browser-for-sqlite"
          "espanso"
          "ghostty"
          "legcord"
          "linearmouse"
          "maccy"
          "meld"
          "obsidian"
          "raycast"
          "thaw"
          "the-unarchiver"
          "tradingview"
          "vorssaint"
          "wezterm"
        ];
      };

      # rustup est keg-only dans Homebrew : on ajoute ses proxys (cargo, rustc...)
      # et les binaires `cargo install` au PATH.
      programs.zsh.enable = true;
      programs.zsh.interactiveShellInit = ''
        export PATH="/opt/homebrew/opt/rustup/bin:$HOME/.cargo/bin:$PATH"
      '';

      fonts.packages = [
        pkgs.nerd-fonts.jetbrains-mono
      ];

      # Les apps Nix (IINA...) sont copiées dans /Applications/Nix Apps
      # nativement par nix-darwin : plus besoin du script mkalias.

      system.defaults = {
        dock.autohide = true;
        dock.autohide-time-modifier = 0.4;
        dock.autohide-delay = 0.0;
        dock.expose-animation-duration = 0.05;
        # dock.persistent-apps volontairement absent : nix-darwin ne touche plus
        # à la liste des apps du Dock, tu la ranges à la main et elle reste telle quelle.

        finder.FXPreferredViewStyle = "clmv";
        loginwindow.GuestEnabled = false;
        NSGlobalDomain.AppleICUForce24HourTime = true;
        NSGlobalDomain.AppleInterfaceStyle = "Dark";
        NSGlobalDomain.KeyRepeat = 2;

        # AnkiConnect pour yomitan-anki : empêche macOS de mettre Anki en veille.
        # (L'ancien activationScripts.ankiQtDefaults n'était jamais exécuté.)
        CustomUserPreferences = {
          "net.ankiweb.dtop".NSAppSleepDisabled = true;
          "net.ichi2.anki".NSAppSleepDisabled = true;
          "org.qt-project.Qt.QtWebEngineCore".NSAppSleepDisabled = true;

          # Ne plus rouvrir les apps (ni leurs fenêtres) au redémarrage.
          NSGlobalDomain.NSQuitAlwaysKeepsWindows = false;
          "com.apple.loginwindow" = {
            TALLogoutSavesState = false;
            LoginwindowLaunchesRelaunchApps = false;
          };
        };
      };

      system.primaryUser = "baptiste";
      security.pam.services.sudo_local.touchIdAuth = true;

      # Necessary for using flakes on this system.
      nix.settings.experimental-features = "nix-command flakes";

      # Set Git commit hash for darwin-version.
      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      system.stateVersion = 6;

      # The platform the configuration will be used on.
      nixpkgs.hostPlatform = "aarch64-darwin";
    };
  in
  {
    darwinConfigurations."Baptistes-MacBook-Pro" = nix-darwin.lib.darwinSystem {
      modules = [ configuration ];
    };

    devShells."aarch64-darwin".default =
      let
        pkgs = nixpkgs.legacyPackages."aarch64-darwin";
      in
      pkgs.mkShell {
        packages = [
          pkgs.nixpkgs-fmt
          nix-darwin.packages."aarch64-darwin".darwin-rebuild
        ];
      };
  };
}
