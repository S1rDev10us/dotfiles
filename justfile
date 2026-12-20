set shell := ["bash", "-c"]
set quiet

currentUser := `whoami`
currentHost := `hostname`

default:
    just --choose || just --list

switch host=currentHost user=currentUser: (rebuild "switch" host user)

rebuild method="switch" host=currentHost user=currentUser: format check-hm && (rebuild-system method host) (rebuild-home user host)

rebuild-system method="switch" host=currentHost: format
    #!/usr/bin/env bash
    echo "Rebuilding NixOS..."
    
    if command -v "isolate_command" &> /dev/null; then 
        isolate_command "\
            echo 'sudo nixos-rebuild {{method}}';\
            sudo nixos-rebuild {{method}} --flake '.#{{ host }}' \
        "
        exit_code="${PIPESTATUS[0]}"
        mv isolated.log nixos.log
    else
        # Fallback if isolate_command is not present (i.e. on first install)
        echo "sudo nixos-rebuild {{method}}"
        sudo nixos-rebuild {{method}} --flake '.#{{ host }}' 2>&1 | tee nixos.log
        exit_code="${PIPESTATUS[0]}"
    fi

    output=$(cat nixos.log)
    
    if [[ "$output" == *"authentification failed"* ]]; then
        echo "Authentification failed!"
        exit 1
    fi

    if [[ "$output" == *"Exited due to user input"* ]]; then
        # Error message handled by isolate_command
        exit 1
    fi
    
    if [[ $exit_code != 0 ]]; then
        echo "NixOS rebuild failed with exit code \`$exit_code\` (log in nixos.log)"
        echo "$output" | less
        exit $exit_code
    fi

rebuild-home user=currentUser host=currentHost: format
    #!/usr/bin/env bash
    echo "Rebuilding Home Manager..."
    
    if command -v "isolate_command" &> /dev/null; then 
        isolate_command "\
            echo 'home-manager switch';\
            home-manager switch --flake '.#{{ user }}@{{ host }}'\
        "
        exit_code="${PIPESTATUS[0]}"
        mv isolated.log home-manager.log
    else
        # Fallback if isolate_command is not present (i.e. on first install)
        echo 'home-manager switch'
        home-manager switch --flake '.#{{ user }}@{{ host }}' 2>&1 | tee home-manager.log
        exit_code="${PIPESTATUS[0]}"
    fi

    output=$(cat home-manager.log)

    # Check output
    if [[ "$output" == *"Suggested commands:"* ]]; then
        echo "Additional actions may be required"
        echo "$output" | grep -i '^systemctl' | sed 's/^/• /'
    fi

    if [[ "$output" == *"Exited due to user input"* ]]; then
        # Error message handled by isolate_command
        exit 1
    fi
    
    if [[ $exit_code != 0 ]]; then
        echo "Home Manager switch failed with exit code \`$exit_code\` (log in home-manager.log)"
        echo "$output" | less
        exit $exit_code
    fi

# Update specific inputs and rebuild
update: update-all && rebuild

# Update only some specific flake inputs
update-only:
    @nix flake update nixpkgs home-manager nixpkgs-unstable firefox-extensions nixpkgs-xr

# Update all flake inputs
update-all: && update-templates
    @nix flake update

update-templates:
    @cd resources/flake-parts/bevy; nix flake update

format:
    echo "Formatting ..."
    alejandra . &> alejandra.log || (echo "Formatting failed! Error:"; cat alejandra.log | sed 's/^/  /'; exit 1)

check: format && check-hm
    nix flake check 

check-hm host=currentHost user=currentUser:
    #!/usr/bin/env bash
    isolate_command "\
        echo 'ensuring home manager has no issues before switching nixos';\
        echo 'home-manager instantiate';\
        home-manager switch -n --show-trace --flake '.#{{ user }}@{{ host }}'\
    "
    exit_code="${PIPESTATUS[0]}"

    output=$(cat isolated.log)
    mv isolated.log home-manager-instantiate.log

    # Check output
    if [[ "$output" =~ "Suggested commands:" ]]; then
        echo "Additional actions may be required"
        echo "$output" | grep -i '^systemctl' | sed 's/^/• /'
    fi

    if [[ "$output" == *"Exited due to user input"* ]]; then
        # Error message handled by isolate_command
        exit 1
    fi
    
    if [[ $exit_code != 0 ]]; then
        echo "Home Manager switch failed with exit code \`$exit_code\` (log in home-manager-instantiate.log)"
        echo "$output" | less
        exit $exit_code
    fi

# Collect store garbage
clean-light:
    sudo nix-collect-garbage
    nix-collect-garbage
    nix-store --optimise -v

# Delete generations then collect garbage
clean: && clean-light
    nix-env --delete-generations +10
    home-manager expire-generations 5d

trust-dotfiles:
    doas git config --global --add safe.directory $(pwd)
