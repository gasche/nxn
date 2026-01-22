const std = @import("std");
const lib = @import("lib.zig");

pub fn compile(all: std.mem.Allocator, filename: []const u8) !void {
    const code = try std.fs.cwd().readFileAlloc(all, filename, 10e6);
    defer all.free(code);

    const tokens = try lib.lexer.tokenize(all, code, .Standard);
    defer tokens.deinitConst(all);

    lib.ignore(.{tokens});
}
