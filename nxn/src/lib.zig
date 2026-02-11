pub const errorx = @import("core/error.zig");
pub const color = @import("core/color.zig");

pub const ast = @import("ast/ast.zig");
pub const token = @import("lexer/token.zig");
pub const lexer = @import("lexer/lexer.zig");
pub const parser = @import("parser/parser.zig");
pub const xparser = @import("parser/xparser.zig");

pub const Config = @import("root.zig").Config;
pub const ArrayList = @import("core/arrayList.zig").ArrayList;
pub const MultiArrayList = @import("core/multiArrayList.zig").MultiArrayList;

pub fn ignore(x: anytype) void {
    _ = x;
}
