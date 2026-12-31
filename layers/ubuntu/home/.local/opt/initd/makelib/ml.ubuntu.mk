/etc/apt/trusted.gpg.d/docker.asc:
	sudo -- $(CURL) --output '$@' -- 'https://download.docker.com/linux/ubuntu/gpg'

pkg: /etc/apt/sources.list.d/docker.list
/etc/apt/sources.list.d/docker.list: /etc/apt/trusted.gpg.d/docker.asc
	sudo -- tee -- '$@' <<-'EOF'
	deb https://download.docker.com/linux/ubuntu $(VERSION_CODENAME) stable
	EOF

pkg: /etc/docker/daemon.json
/etc/docker/daemon.json: | /etc/docker/daemon2.json
	sudo -- cp -v -- '$|' '$@'

ifeq (x86_64, $(HOSTTYPE))
CUDA := http://developer.download.nvidia.com/compute/cuda/repos/ubuntu$(subst .,,$(VERSION_ID))/$(HOSTTYPE)/

/etc/apt/trusted.gpg.d/cuda.gpg:
	sudo -- $(CURL) --output '$@' -- '$(CUDA)cuda-archive-keyring.gpg'

# pkg: /etc/apt/sources.list.d/cuda.list
/etc/apt/sources.list.d/cuda.list: /etc/apt/trusted.gpg.d/cuda.gpg
	sudo -- tee -- '$@' <<-'EOF'
	deb $(CUDA) /
	EOF

/etc/apt/trusted.gpg.d/nvidia-container-toolkit.asc:
	sudo -- $(CURL) --output '$@' -- 'https://nvidia.github.io/libnvidia-container/gpgkey'

pkg: /etc/apt/sources.list.d/nvidia-container-toolkit.list
/etc/apt/sources.list.d/nvidia-container-toolkit.list: /etc/apt/trusted.gpg.d/nvidia-container-toolkit.asc
	sudo -- tee -- '$@' <<-'EOF'
	deb https://nvidia.github.io/libnvidia-container/stable/deb/$$(ARCH) /
	EOF
endif
