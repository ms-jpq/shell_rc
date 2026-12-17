.PHONY: sudo

PAM_REATTACH := /nix/var/nix/profiles/pam-reattach
$(PAM_REATTACH): libexec/channels.nix | /nix
	sudo -- /nix/var/nix/profiles/default/bin/nix build --file '$<' --out-link '$@' -- stable.pam-reattach

sudo: /etc/pam.d/sudo_local
/etc/pam.d/sudo_local: ./sudo_local | $(PAM_REATTACH)
	sudo -- cp -v -f -- '$<' '$@'

all: /etc/resolver
/etc/resolver:
	sudo -- mkdir -p -- '$@'
