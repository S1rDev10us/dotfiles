{
  opts,
  lib,
  user,
  inputs,
  pkgs,
  config,
  ...
}: {
  programs.firefox = {
    enable = true;
    configPath = ".mozilla/firefox";
    profiles = let
      extensions = with inputs.firefox-extensions.packages.${pkgs.stdenv.hostPlatform.system}; [
        noscript
        redirector
        keepassxc-browser
        ublock-origin
        facebook-container
        multi-account-containers
        # google containers # Uh, I might need to add this one manually or raise an issue for it
      ];
      baseSettings = {
        extensions.packages = extensions;
        settings = {
          "extensions.autoDisableScopes" = 0;
          "browser.urlbar.suggest.quicksuggest.sponsored" = false;
          "browser.newtabpage.activity-stream.showSponsored" = false;
          "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;
          "browser.newtabpage.activity-stream.system.showSponsored" = false;
          "browser.newtabpage.activity-stream.system.showSponsoredCheckboxes" = false;
        };
        search = {
          default = "ddg";
          force = true;
          engines = {
            bing.metaData.hidden = true;
            google.metaData.hidden = true;
            ebay.metaData.hidden = true;
            ebay-uk.metaData.hidden = true;
            perplexity.metaData.hidden = true;
            github = {
              urls = [
                {
                  template = "https://github.com/search";
                  params = [
                    {
                      name = "q";
                      value = "{searchTerms}";
                    }
                  ];
                }
              ];
              iconMapObj."16" = "https://github.com/favicon.ico";
              aliases = ["@gh"];
            };
          };
        };
      };
      settingsFrom = extraSettings: let
        result = lib.recursiveUpdate baseSettings extraSettings;
        hasName = builtins.hasAttr "name" result;
      in
        lib.throwIf (!hasName) "All firefox profiles MUST have a name assigned" result;
    in {
      default = settingsFrom {
        name = user;
        isDefault = true;
      };
      business = settingsFrom {
        id = 1;
        name = "business";
      };
      comms = settingsFrom {
        id = 2;
        name = "comms";
      };
      banking = settingsFrom {
        id = 3;
        name = "banking";
      };
    };
    policies = {
      CaptivePortal = false;
      DisableAppUpdate = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      DisableSetDesktopBackground = true;
      DisableTelemetry = true;
      FirefoxHome = {
        TopSites = false;
        Highlights = false;
        Pocket = false;
        Snippets = false;
      };
      AIControls = {
        Default.Value = "blocked";
      };
      GenerativeAI = {
        Enabled = false;
        Locked = true;
      };
      HttpsOnlyMode = "force_enabled";
      NetworkPrediction = false;
      NoDefaultBookmarks = true;
      OfferToSaveLogins = false;
    };
  };
  home.sessionVariables.BROWSER = "firefox";
  home.sessionVariables.DEFAULT_BROWSER = "firefox";

  home.packages = lib.map ({
    name,
    value,
  }: let
    profile = name;
    windowTitle = "firefox-${value.name}";
  in
    pkgs.writeShellScriptBin "firefox-${name}"
    ''
      exec firefox -P ${lib.escapeShellArg profile} --name ${lib.escapeShellArg windowTitle} "$@"
    '')
  (lib.attrsToList (lib.removeAttrs config.programs.firefox.profiles ["default"]));
  xdg = {
    desktopEntries = lib.mapAttrs' (id: config:
      lib.nameValuePair "firefox_${id}" {
        name = "Firefox (${config.name})";
        genericName = "Web Browser";
        icon = "firefox";
        exec = "firefox-${id} %U";
        terminal = false;
        categories = ["Network" "WebBrowser"];
        mimeType = [
          "text/html"
          "text/xml"
          "application/xhtml+xml"
          "application/vnd.mozilla.xul+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
        ];
      })
    (lib.removeAttrs config.programs.firefox.profiles ["default"]);
  };
}
