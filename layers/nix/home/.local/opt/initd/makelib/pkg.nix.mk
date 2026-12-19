.PHONY: package.nix
pkg: package.nix

ifneq ($(OS),nt)
export PATH := $(LOCAL)/nix/bin:$(PATH)
NIX := $(if $(filter linux,$(OS)),sudo -- )nix

helix: | package.nix
package.nix: $(LOCAL)/nix
$(LOCAL)/nix: flake.nix libexec/*.nix packages/*/*.nix | /nix
	$(NIX) build --impure --no-write-lock-file --no-link --profile '$@' -- .
	$(NIX)-env --profile '$@' --delete-generations +2
endif
