# Targets marked * need the private original in .cache/original (tools/fetch_original.sh).
# Expanded when a recipe runs, so `make bootstrap test` uses the environment it has just made.
PY = $(shell if [ -x .venv/bin/python ]; then echo .venv/bin/python; else echo python3; fi)
RUN = $(PY) -m opengoal2

.PHONY: help bootstrap fetch unpack analyze build verify test progress play play-shifted clean
help:
	@echo "bootstrap  Python packages in .venv; checks nasm"
	@echo "fetch      copy the private original from Drive (rclone, read-only)"
	@echo "unpack*    check image, relocations and entry state against the original's own LZEXE stub"
	@echo "analyze*   disassemble into src/units and build/gen (private), refresh inventory/"
	@echo "build      assemble src + build/gen into build/GOAL.EXE (needs an earlier analyze)"
	@echo "verify*    compare build/GOAL.EXE with the unpacked original"
	@echo "test       public tests; private ones are skipped without the original"
	@echo "progress   print inventory/progress.json"
	@echo "play*      original and rebuilt in DOSBox, screens compared (play-shifted: every segment moved)"
	@echo "clean      remove build/"
bootstrap:
	@command -v nasm >/dev/null || { echo "install nasm 2.16 (apt-get install nasm)"; exit 1; }
	@nasm -v
	python3 -m venv .venv
	.venv/bin/python -m pip install -q -r requirements.txt
fetch:
	tools/fetch_original.sh
unpack analyze build verify progress play:
	$(RUN) $@
play-shifted:
	$(RUN) play shifted
test:
	$(PY) -m unittest
clean:
	rm -rf build
