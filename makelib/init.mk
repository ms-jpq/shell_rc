.PHONY: init

init: $(BIN)

INITD := layers/nix/home/.local/opt/initd
NIX_FLAKES := $(NIX) --extra-experimental-features 'nix-command flakes'

flake.lock: flake.nix
	$(NIX_FLAKES) flake lock --output-lock-file '$@'

$(BIN): | $(VAR)/nix
$(VAR)/nix: flake.lock flake.nix default.nix $(INITD)/libexec/*.nix $(INITD)/packages/*/*.nix | $(VAR)
	$(NIX_FLAKES) build --impure --reference-lock-file '$<' --no-link --profile '$@' -- .
	$(NIX)-env --profile '$@' --delete-generations +2
