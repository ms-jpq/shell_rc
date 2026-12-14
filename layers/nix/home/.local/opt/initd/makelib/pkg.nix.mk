.PHONY: package.nix
pkg: package.nix

ifneq ($(OS),nt)
export PATH := $(LOCAL)/nix/bin:$(PATH)
NIX_BUILD   := $(if $(filter linux,$(OS)),sudo -- )nix-build
NIX_REFRESH := $(if $(filter pkg package.nix,$(MAKECMDGOALS)),noop)

package.nix: $(LOCAL)/nix
$(LOCAL)/nix: default.nix libexec/channels.nix packages/posix.nix packages/$(OS).nix $(NIX_REFRESH) | /nix
	$(NIX_BUILD) --out-link '$@' -- '$<'
endif
