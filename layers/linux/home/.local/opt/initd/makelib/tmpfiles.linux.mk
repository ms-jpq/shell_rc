.PHONY: tmpfiles
all: tmpfiles

tmpfiles: $(CONFIG)/user-tmpfiles.d/gnupg.conf
	systemd-tmpfiles --user --create '$<'
