const std = @import("std");

pub const Color = enum {
    Black,
    Red,
    Green,
    Yellow,
    Blue,
    Magenta,
    Cyan,
    White,
    FaintGray,
    BrightBlack,
    BrightRed,
    BrightGreen,
    BrightYellow,
    BrightBlue,
    BrightMagenta,
    BrightCyan,
    BrightWhite,
    Reset,
};

pub fn ansiColorCode(comptime color: Color) []const u8 {
    const code = switch (color) {
        .Black => "\x1b[30m",
        .Red => "\x1b[31m",
        .Green => "\x1b[32m",
        .Yellow => "\x1b[33m",
        .Blue => "\x1b[34m",
        .Magenta => "\x1b[35m",
        .Cyan => "\x1b[36m",
        .White => "\x1b[37m",
        .FaintGray => "\x1b[2m",
        .BrightBlack => "\x1b[90m",
        .BrightRed => "\x1b[91m",
        .BrightGreen => "\x1b[92m",
        .BrightYellow => "\x1b[93m",
        .BrightBlue => "\x1b[94m",
        .BrightMagenta => "\x1b[95m",
        .BrightCyan => "\x1b[96m",
        .BrightWhite => "\x1b[97m",
        .Reset => "\x1b[0m",
    };
    return code;
}

/// Color string with ANSI codes
pub fn ansiColorString(comptime color: Color, text: []const u8, buf: []u8) ![]const u8 {
    const prefix = ansiColorCode(color);
    const reset = if (color == .Reset) "" else "\x1b[0m";
    return try std.fmt.bufPrint(buf, "{s}{s}{s}", .{ prefix, text, reset });
}
