ARCH ?= amd64

.PHONY: all check test amd64 i386 clean

all: check
	@echo "Run 'make amd64' or 'make i386' (as root, on Linux) to build an ISO."

check:
	@python3 tools/lint.py
	@sh -n overlay/etc/skel/.xinitrc
	@sh -n overlay/etc/skel/.bash_profile
	@sh -n hooks/0100-slate.hook.chroot
	@sh -n overlay/usr/local/bin/slate-terminal
	@sh -n overlay/usr/local/bin/slate-wifi
	@sh -n overlay/usr/local/bin/slate-off
	@sh -n overlay/usr/local/bin/slate-reboot
	@bash -n build.sh
	@echo "syntax ok"

test:
	@python3 -m unittest discover -s tests -v

amd64:
	@sudo ./build.sh amd64

i386:
	@sudo ./build.sh i386

clean:
	@rm -rf build dist
	@find . -name '__pycache__' -type d -prune -exec rm -rf {} +
	@echo "cleaned"
