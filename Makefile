IYI ?= iyi
PYTHON ?= python3
PREFIX ?= $(HOME)/.local

.PHONY: build release test fmt check bench install clean

build:
	$(IYI) build cmd/dal.iyi -o dal

release:
	$(IYI) build --release cmd/dal.iyi -o dal

test:
	$(IYI) test tests

fmt:
	$(IYI) fmt engine cmd tests version.iyi

check: test
	$(IYI) fmt --check engine cmd tests version.iyi

bench: release
	$(PYTHON) benchmarks/run.py

install: release
	install -Dm755 dal $(DESTDIR)$(PREFIX)/bin/dal

clean:
	rm -f dal dal.exe
