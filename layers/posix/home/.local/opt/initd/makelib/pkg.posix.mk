.PHONY: pkg pkg.posix

pkg: pkg.posix

pkg.posix: $(TP)/pkg.posix

$(TP)/pkg.posix: libexec/pkg.sh packages $(wildcard packages/*.txt) | $(TP)
	'libexec/pkg.sh'
	touch -- '$@'
