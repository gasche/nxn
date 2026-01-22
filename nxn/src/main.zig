const std = @import("std");
const nxn = @import("nxn");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{ .safety = true }){};
    const all = gpa.allocator();

    try nxn.compile(all, "wtf.nxn");

    const leaked = gpa.detectLeaks();
    if (leaked) {
        std.debug.print("Has memory leaks!\n", .{});
    }
}
