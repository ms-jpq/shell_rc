.PHONY: init

init: $(VAR)/nix

INITD := layers/nix/home/.local/opt/initd

$(VAR)/nix: shell.nix default.nix $(INITD)/libexec/*.nix $(INITD)/packages/*/*.nix | $(VAR)
	$${NIX_BUILD:-nix-build} --attr nix --out-link '$@' -- '$<'
