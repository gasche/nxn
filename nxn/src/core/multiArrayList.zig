const std = @import("std");

pub fn MultiArrayList(comptime T: type) type {
    return struct {
        array: std.MultiArrayList(T),

        const Self = @This();

        pub fn items(self: Self) []const T {
            return self.array.items;
        }

        pub fn initCapacity(mem: std.mem.Allocator, n: usize) !Self {
            var array = std.MultiArrayList(T){};
            errdefer array.deinit(mem);
            try array.ensureTotalCapacity(mem, n);
            return Self{ .array = array };
        }

        pub fn deinitConst(self: Self, mem: std.mem.Allocator) void {
            @constCast(&self).deinit(mem);
        }

        pub fn deinit(self: *Self, mem: std.mem.Allocator) void {
            self.array.deinit(mem);
        }

        pub fn len(self: Self) usize {
            return self.array.len;
        }

        pub fn capacity(self: Self) usize {
            return self.array.capacity;
        }

        pub fn append(self: *Self, mem: std.mem.Allocator, x: T) !void {
            try self.array.append(mem, x);
        }
    };
}
