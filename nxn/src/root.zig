const std = @import("std");

pub fn compile(all: std.mem.Allocator, filename: []const u8) !void {
    _ = .{ all, filename };
}
