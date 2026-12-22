.PHONY: conf conf.posix

conf: conf.posix
conf.posix: $(CONFIG)/git/config

$(CONFIG)/git/config: | pkg
	git config --file '$@' -- include.path user_config
	git config --file '$@' -- commit.gpgSign true
	git config --file '$@' -- tag.gpgSign true
	git config --file '$@' -- push.gpgSign if-asked

	# git config --global -- 'url.git@github.com:ms-jpq/.insteadOf' 'https://github.com/ms-jpq/'
