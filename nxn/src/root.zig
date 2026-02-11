const std = @import("std");
const lib = @import("lib.zig");

pub const Config = struct {
    mode: lib.lexer.Mode,
    debug: bool,
    parser_kind: enum { Standard, Fused },
    max_file_size: usize,
};

pub fn usage() void {
    std.debug.print(
        \\ NxN: An elegant systems programming language.
        \\
        \\ Usage: nxn [OPTIONS] FILE.nxn
        \\
        \\ FILE:
        \\    An ASCII file with .nxn extension.
        \\
        \\ OPTIONS:
        \\    Nothing for now.
        \\
    , .{});
}

pub fn compile(mem: std.mem.Allocator, cfg: Config, filename: []const u8) !void {
    const code = try std.fs.cwd().readFileAlloc(mem, filename, cfg.max_file_size);
    defer mem.free(code);

    if (cfg.parser_kind == .Standard) {
        const tokens = try lib.lexer.tokenize(mem, cfg, code);
        defer tokens.deinitConst(mem);
        const ast = try lib.parser.parse(mem, code, tokens);
        lib.ignore(.{ tokens, ast });
    } else if (cfg.parser_kind == .Fused) {
        const ast = try lib.xparser.parse(mem, code);
        lib.ignore(.{ast});
    }
}
