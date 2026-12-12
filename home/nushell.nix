{
  config,
  pkgs,
  lib,
  flakeDir,
  ...
}:
{
  programs.nushell = {
    enable = true;

    # `configFile.source` / `envFile.source` do NOT symlink: home-manager's
    # nushell module runs `builtins.readFile` on them at eval time and inlines
    # the text into the generated config.nu/env.nu, so mkOutOfStoreSymlink there
    # still produces a frozen store copy. Emit a one-line `source` instead —
    # the repo file is loaded at runtime (edits apply without a rebuild) and
    # home-manager's integrations (zoxide, starship, fzf, direnv, aliases) are
    # still appended after it, exactly as before.
    configFile.text = "source ${flakeDir}/nushell/config.nu";
    envFile.text = "source ${flakeDir}/nushell/env.nu";
  };

  # aliases.nu is sourced from config.nu; symlink it alongside the main files.
  xdg.configFile."nushell/aliases.nu".source =
    config.lib.file.mkOutOfStoreSymlink "${flakeDir}/nushell/aliases.nu";

  # Nord color theme for nushell — sourced from config.nu via $nu.data-dir/vendor.
  # nu_scripts ships many themes; swap "nord" for gruvbox, catppuccin, etc.
  xdg.configFile."nushell/themes/nord.nu".source =
    let
      nu_scripts = pkgs.fetchFromGitHub {
        owner = "nushell";
        repo = "nu_scripts";
        rev = "main";
        sha256 = "sha256-t8OCSDI7MqA9Q9Tv4mjd/yRac2SZvhX2x8rfcbIUT9o=";
      };
    in
    "${nu_scripts}/themes/nu-themes/nord.nu";

  # Generate zoxide init file for nushell.
  home.activation.zoxideNushell = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${pkgs.zoxide}/bin/zoxide init nushell > "$HOME/.zoxide.nu"
  '';

  # Nushell's `source` is parsed at startup — the file must exist even when empty.
  # This creates local.nu on first bootstrap; the user can add machine-specific
  # overrides (proxy, aliases, etc.) there without touching the repo.
  home.activation.nushellLocalConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    local_nu="$HOME/.config/nushell/local.nu"
    if [ ! -f "$local_nu" ]; then
      mkdir -p "$(dirname "$local_nu")"
      touch "$local_nu"
    fi
  '';
}
