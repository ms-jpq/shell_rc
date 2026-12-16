.PHONY: package.nix
pkg: package.nix

ifneq ($(OS),nt)
export PATH := $(LOCAL)/nix/bin:$(PATH)
NIX_BUILD := $(if $(filter linux,$(OS)),sudo -- )nix-build

helix: | package.nix
package.nix: $(LOCAL)/nix
$(LOCAL)/nix: default.nix $(wildcard libexec/*.nix packages/**/*.nix) | /nix
	$(NIX_BUILD) --out-link '$@' -- '$<'
endif
