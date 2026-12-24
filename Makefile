# Targets marked * need the private original in .cache/original (tools/fetch_original.sh).
# Expanded when a recipe runs, so `make bootstrap test` uses the environment it has just made.
PY = $(shell if [ -x .venv/bin/python ]; then echo .venv/bin/python; else echo python3; fi)
RUN = $(PY) -m opengoal2

.PHONY: help bootstrap fetch compiler unpack analyze compile build verify test progress play play-shifted scenarios clean
help:
	@echo "bootstrap  Python packages in .venv; checks nasm"
	@echo "fetch      copy the private original from Drive (rclone, read-only)"
	@echo "compiler   ARCHIVE=file: take Turbo Pascal 5.5 from your own copy into .cache/tp55"
	@echo "unpack*    check image, relocations and entry state against the original's own LZEXE stub"
	@echo "analyze*   disassemble into src/units and build/gen (private), refresh inventory/"
	@echo "compile    build/COMPILED.EXE from src/pascal, with Turbo Pascal 5.5 (.cache/tp55); the original is not used"
	@echo "build      build/GOAL.EXE from the disassembly in src/units and the library of Turbo Pascal 5.5, likewise"
	@echo "verify*    compare both with the unpacked original"
	@echo "test       public tests; private ones are skipped without the original"
	@echo "progress   print inventory/progress.json"
	@echo "play*      original and rebuilt in DOSBox, screens compared (play-shifted: every segment moved)"
	@echo "scenarios* a watched match, two seasons, saving and loading: memory of both programs compared at every key"
	@echo "clean      remove build/"
bootstrap:
	@command -v nasm >/dev/null || { echo "install nasm 2.16 (apt-get install nasm)"; exit 1; }
	@nasm -v
	python3 -m venv .venv
	.venv/bin/python -m pip install -q -r requirements.txt
compiler:
	tools/unpack_compiler.sh "$(ARCHIVE)"
fetch:
	tools/fetch_original.sh
unpack analyze compile build verify progress play scenarios:
	$(RUN) $@
play-shifted:
	$(RUN) play shifted
test:
	$(PY) -m unittest
clean:
	rm -rf build
