EXE=./zig-out/bin/nxn

# Number of functions and statements to generate for stress tests
N ?= 1
M ?= 10

all:
	zig build
safe:
	zig build --release=safe

run:
	zig build run -- wtf.nxn
clean:
	rm zig-out/ .zig-cache/ -rf

test:
	zig build test
bench:
	@zig run test/stress/utils/genStressTests.zig -- $(N) $(M)
stress:
	time ${EXE} test/stress/tests/million.nxn
