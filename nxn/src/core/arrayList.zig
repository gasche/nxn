const std = @import("std");

pub fn ArrayList(comptime T: type) type {
    return struct {
        array: std.ArrayList(T),

        const Self = @This();

        pub fn items(self: Self) []const T {
            return self.array.items;
        }

        pub fn init(allocator: std.mem.Allocator) Self {
            return Self{ .array = std.ArrayList(T).init(allocator) };
        }

        pub fn initCapacity(allocator: std.mem.Allocator, n: usize) !Self {
            return Self{ .array = try std.ArrayList(T).initCapacity(allocator, n) };
        }

        pub fn deinitConst(self: Self, allocator: std.mem.Allocator) void {
            @constCast(&self).deinit(allocator);
        }

        pub fn deinit(self: *Self, allocator: std.mem.Allocator) void {
            self.array.deinit(allocator);
        }

        pub fn len(self: Self) usize {
            return self.array.items.len;
        }

        pub fn capacity(self: Self) usize {
            return self.array.capacity;
        }

        pub fn append(self: *Self, allocator: std.mem.Allocator, x: T) !void {
            try self.array.append(allocator, x);
        }

        pub fn getLast(self: Self) T {
            return self.array.getLast();
        }

        pub fn at(self: Self, i: usize) T {
            return self.array.items[i];
        }

        pub fn in(self: *Self, i: usize) *T {
            return &self.array.items[i];
        }

        pub fn iterator(self: *const Self) []const T {
            return self.array.items[0..];
        }
    };
}
