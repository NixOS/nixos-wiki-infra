{

  perSystem =
    { pkgs, ... }:
    {
      treefmt = {
        projectRootFile = "flake.nix";
        settings.global.excludes = [
          "*/nixos-vars.json"
          "*/secrets.yaml"
          "*.lock"
          "*.tfstate"
          ".gitignore"
          "modules/nixos-wiki/favicon.ico"
          "modules/nixos-wiki/nixos.png"
          "modules/nixos-wiki/robots.txt"
          "oauth-permissions.png"
          "targets/nixos-wiki.nixos.org/secrets/*"
          "targets/admins/secrets/*"
          "checks/linkcheck/allowed.links"
        ];
        programs.terraform.enable = true;
        programs.nixfmt.enable = true;
        programs.deadnix.enable = true;
        programs.ruff.format = true;
        programs.ruff.check = true;
        programs.shfmt.enable = true;
        # treefmt-nix stopped setting these by default (numtide/treefmt-nix#561)
        programs.shfmt.indent_size = 2;
        programs.shfmt.simplify = true;
        programs.yamlfmt.enable = true;
        settings.formatter.shfmt.includes = [
          "*.envrc"
          "*.envrc.private-template"
        ];
        programs.shellcheck.enable = true;
        settings.formatter.shellcheck.options = [ "-x" ];
        programs.deno.enable = !pkgs.deno.meta.broken;
      };
      packages = {
        default = pkgs.mkShell {
          packages =
            let
              convert2Tofu =
                provider:
                provider.override (prev: {
                  homepage =
                    builtins.replaceStrings
                      [ "registry.terraform.io/providers" ]
                      [
                        "registry.opentofu.org"
                      ]
                      prev.homepage;
                });
            in
            [
              pkgs.bashInteractive
              pkgs.sops
              # test_make_tmpdir fails in the darwin sandbox (no write access to /tmp)
              (pkgs.nixos-rebuild-ng.overridePythonAttrs (old: {
                disabledTests = (old.disabledTests or [ ]) ++ [ "test_make_tmpdir" ];
              }))
              (pkgs.opentofu.withPlugins (
                p:
                builtins.map convert2Tofu [
                  p.hetznercloud_hcloud
                  p.hashicorp_null
                  p.hashicorp_external
                  p.hashicorp_local
                ]
              ))
            ];
        };
      }
      // (import ./checks/linkcheck/pkgs { inherit pkgs; });
      devShells.linkcheck = pkgs.mkShell {
        packages = [
          pkgs.lychee
          (pkgs.python3.withPackages (pypkgs: [ pypkgs.lxml ]))
        ];
      };
    };
}
