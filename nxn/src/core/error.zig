const std = @import("std");
const lib = @import("../lib.zig");

pub fn writeError(msg: []const u8) !void {
    var buf1: [32]u8 = undefined;
    var buf2: [512]u8 = undefined;
    std.debug.print("{s}", .{try lib.color.ansiColorString(.BrightRed, "Error + ", &buf1)});
    std.debug.print("{s}", .{try lib.color.ansiColorString(.Reset, msg, &buf2)});
}

pub fn report(code: []const u8, iline: usize, msg: []const u8) !void {
    var kline: usize = 1;
    var kchar: usize = 1;
    var buf1: [32]u8 = undefined;
    var buf2: [512]u8 = undefined;

    const kmin: usize = @as(usize, @intCast(@max(0, @as(i32, @intCast(iline)) - 2)));
    const kmax: usize = @as(usize, @intCast(@max(5, @as(i32, @intCast(iline)) + 2)));

    for (code) |c| {
        if (kline >= kmin and kline <= kmax) {
            if (kchar == 1) {
                std.debug.print("{:>5} ┊ ", .{kline});
            }

            if (c != '\n') {
                std.debug.print("{c}", .{c});
            }

            if (iline == kline and c == '\n') {
                std.debug.print(
                    "  {s}{s}\n",
                    .{
                        try lib.color.ansiColorString(.BrightRed, "<<< Error: ", &buf1),
                        try lib.color.ansiColorString(.FaintGray, msg, &buf2),
                    },
                );
            } else if (c == '\n') {
                std.debug.print("\n", .{});
            }

            kchar += 1;
        }

        if (c == '\n') {
            kline += 1;
            kchar = 1;
        }
    }

    while (kline <= kmax) {
        std.debug.print("    ~ ┊\n", .{});
        kline += 1;
    }
}

pub fn panic(code: []const u8, iline: usize, msg: []const u8) !void {
    try report(code, iline, msg);
    @panic(msg);
}
