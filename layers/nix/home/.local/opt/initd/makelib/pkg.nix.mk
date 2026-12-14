.PHONY: package.nix

pkg: package.nix

ifeq ($(OS),linux)
NIX_BUILD := sudo -- nix-build
else ifeq ($(OS),darwin)
NIX_BUILD := nix-build
endif

ifneq ($(OS),nt)
package.nix: default.nix | /nix
	export -- PATH="/nix/var/nix/profiles/default/bin:$$PATH"
	$(NIX_BUILD) --out-link '$(LOCAL)/nix' '$<'
endif
