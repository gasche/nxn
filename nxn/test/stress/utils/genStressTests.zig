const std = @import("std");

fn usage() void {
    std.debug.print(
        \\ Usage: genStressTests [N] [M]
        \\
        \\ N: Number of functions to generate.
        \\ M: Number of statements to generate in each function.
        \\
        \\ Provide the correct arguments.
        \\
        \\
    , .{});
}

pub fn main() !void {
    const N, const M = switch (std.os.argv.len) {
        1 => .{ 1, 10 },
        3 => .{
            try std.fmt.parseUnsigned(usize, std.mem.span(std.os.argv[1]), 10),
            try std.fmt.parseUnsigned(usize, std.mem.span(std.os.argv[2]), 10),
        },
        else => {
            usage();
            @panic("Incorrect use.");
        },
    };
    try genStressTest(N, M);
}

fn genStressTest(NFUNC: usize, NSTMT: usize) !void {
    var stdout = std.fs.File.stdout();
    var buffer: [8192]u8 = undefined;
    var writer = stdout.writer(&buffer);
    var line: [256]u8 = undefined;
    const w = &writer.interface;

    const rand = std.crypto.random;

    for (0..NFUNC) |ifunc| {
        try w.print("fn f{d}( ) {{\n", .{ifunc});
        for (0..NSTMT) |istmt| {
            const choice = rand.enumValue(StmtKind);
            const stmt = x: switch (choice) {
                .Let => {
                    break :x switch (rand.intRangeAtMost(u8, 1, 4)) {
                        1 => try genLetStmt1(&line, istmt),
                        else => try genLetStmt2(&line, istmt),
                    };
                },
            };
            try w.print("\t{s}\n", .{stmt});
        }
        try w.print("}}\n\n", .{});
    }

    try w.flush();
}

fn genLetStmt1(line: []u8, istmt: usize) ![]const u8 {
    return try std.fmt.bufPrint(line, "let x{d} = {d};", .{ istmt, istmt });
}

fn genLetStmt2(line: []u8, istmt: usize) ![]const u8 {
    const n = std.crypto.random.intRangeAtMost(u8, 1, 70);
    var expr: [128]u8 = undefined;

    var i: usize = 1;
    expr[0] = '0';

    while (i < n) {
        const num = std.crypto.random.intRangeAtMost(u8, 0, 9);
        const op = genMathOp();

        expr[i + 0] = ' ';
        expr[i + 1] = op;
        expr[i + 2] = ' ';
        i += 3;

        if (num < istmt and (@mod(num, 5) == 0)) {
            expr[i + 0] = 'x';
            i += 1;
        }

        expr[i + 0] = '0' + num;
        i += 1;
    }

    return try std.fmt.bufPrint(line, "let x{d} = {s};", .{ istmt, expr[0..i] });
}

fn genMathOp() u8 {
    return switch (std.crypto.random.enumValue(MathOPKind)) {
        .Plus => '+',
        .Minus => '-',
        .Star => '*',
        .Slash => '/',
    };
}

const StmtKind = enum {
    Let,
};

const MathOPKind = enum {
    Plus,
    Minus,
    Star,
    Slash,
};
