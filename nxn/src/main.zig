const std = @import("std");
const nxn = @import("nxn");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{ .safety = true }){};
    const mem = gpa.allocator();

    const cfg, const file = x: {
        if (@import("builtin").os.tag == .windows) {
            @compileError(
                \\ Windows sucks!
                \\
                \\ Even for parsing command line arguments, we need heap allocation!
                \\ Since NxN is being primarily developed on Linux with no way for
                \\ us to reliably test this nonsense on Windows, we unfortunately
                \\ have to disable this for Windows.
                \\
                \\ In near future, we wll fix this.
                \\
            );
        }
        const file = std.mem.span(std.os.argv[1]);
        const cfg = nxn.Config{
            .mode = .Standard,
            .debug = true,
            .parser_kind = .Fused,
            .max_file_size = 100e6,
        };
        break :x .{ cfg, file };
    };

    try nxn.compile(mem, cfg, file);

    const leaked = gpa.detectLeaks();
    if (leaked) {
        std.debug.print("Has memory leaks!\n", .{});
    }
}
