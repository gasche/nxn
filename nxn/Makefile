all:
	zig build
run:
	zig build run -- wtf.nxn
test:
	zig build test
bench:
	time zig build run -- test/stress/tests/001.nxn
clean:
	rm zig-out/ .zig-cache/ -rf
