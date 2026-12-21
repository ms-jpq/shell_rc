.PHONY: pkg pkg.posix

pkg: pkg.posix

ifeq ($(wildcard packages/*.txt),)
pkg.posix: package.nix
else
pkg.posix: $(TP)/pkg.posix

$(TP)/pkg.posix: libexec/pkg.sh packages $(wildcard packages/*.txt) | $(TP)
	'libexec/pkg.sh'
	touch -- '$@'
endif
