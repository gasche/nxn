const std = @import("std");
const lib = @import("../lib.zig");

const Token = lib.token.Token;
const TokenKind = lib.token.TokenKind;

pub const Mode = enum {
    Standard,
};

pub fn tokenize(mem: std.mem.Allocator, cfg: lib.Config, text: []const u8) !lib.MultiArrayList(Token) {
    var tokens = try lib.MultiArrayList(Token).initCapacity(mem, text.len / 3);
    const allocated = tokens.capacity();
    errdefer tokens.deinit(mem);

    var iline: usize = 1;
    var iword: usize = 1;
    var ichar: usize = 0;
    var code = text;

    while (ichar < text.len) {
        if (code[0] == '\n') {
            iline += 1;
            iword = 1;
        }

        // Tokenize next token
        const token, const rest = try nextToken(text, code, iline, ichar, cfg.mode);
        if (token.kind != TokenKind.None and token.kind != TokenKind.White) {
            try tokens.append(mem, token);
            iword += 1;
        }

        // Report lexer errors
        if (token.kind == TokenKind.None) {
            var buf1: [128]u8 = undefined;
            try lib.errorx.writeError(
                try std.fmt.bufPrint(
                    &buf1,
                    "Unknown token. (At Line: {}, Token: {})\n",
                    .{ iline, iword },
                ),
            );
            try lib.errorx.panic(text, iline, "Unknown token found by lexer.");
        }

        // Update state
        ichar += token.len();
        code = rest;
    }

    // Append End of File token to the end
    const eof = Token{
        .kind = .Eof,
        .span = [2]u32{ @truncate(text.len), @truncate(text.len + 1) },
        .line = @truncate(iline),
    };
    try tokens.append(mem, eof);

    // Verify that memory was not reallocated while lexing.
    if (cfg.debug) {
        if (allocated != tokens.capacity()) {
            @panic("Memory allocated was not enough for lexer.");
        }
    }

    return tokens;
}

pub fn nextToken(text: []const u8, code: []const u8, iline: usize, ichar: usize, mode: Mode) !struct { Token, []const u8 } {
    const span1 = [2]u32{ @truncate(ichar), @truncate(ichar + 1) };
    const span2 = [2]u32{ @truncate(ichar), @truncate(ichar + 2) };
    const span3 = [2]u32{ @truncate(ichar), @truncate(ichar + 3) };
    const span4 = [2]u32{ @truncate(ichar), @truncate(ichar + 4) };
    const span6 = [2]u32{ @truncate(ichar), @truncate(ichar + 6) };

    const a = nextChar(code, 0);
    const b = nextChar(code, 1);
    const c = nextChar(code, 2);
    const d = nextChar(code, 3);
    const e = nextChar(code, 4);
    const f = nextChar(code, 5);
    const g = nextChar(code, 6);

    var token = Token{ .kind = TokenKind.None, .span = span1, .line = @truncate(iline) };

    switch (a) {
        ' ' => {
            token.kind = TokenKind.White;
        },
        '\r' => {
            // Ensure only LF are used. Not CR or CRLF!
            try lib.errorx.panic(text, iline, "Carraige Returns (\\r) can not be used for new lines. Use Line Feeds (\\n)!");
        },
        '\n' => {
            // Ensure only tabs are used for indentation!
            // NOTE: We will advance tokens to skip past all indentation (whitespace)!
            // NOTE: We NEVER tokenize more than one line at a time!
            if (mode == .Standard) {
                for (code, 0..) |x, i| {
                    if (x == '\n') {
                        token.kind = TokenKind.White;
                        if (i == 0) {
                            continue;
                        }
                        break; // Never tokenize more than one line!
                    } else if (x == '\t') {
                        token.kind = TokenKind.White;
                        continue;
                    } else if (x == ' ') {
                        try lib.errorx.panic(text, iline, "Spaces can not be used for indentation. Use Tabs (\\t)!");
                    } else {
                        token.span[1] = @truncate(ichar + i); // Advance and skip tokens
                        token.kind = TokenKind.White;
                        break;
                    }
                }
            } else {
                token.kind = TokenKind.White;
            }
        },
        '\t' => {
            // Ensure only spaces are used for allignment!
            if (mode == .Standard) {
                try lib.errorx.panic(text, iline, "Tabs can not be used for allignment. Use Spaces!");
            }
            token.kind = TokenKind.White;
        },
        'f' => {
            if (a == 'f' and b == 'n' and isdel(c)) {
                token.kind = TokenKind.Function;
                token.span = span2;
            }
        },
        'i' => {
            if (a == 'i' and b == 'c' and c == 'e' and isdel(d)) {
                token.kind = TokenKind.Ice;
                token.span = span3;
            } else if (a == 'i' and b == 'n' and c == 't' and isdel(d)) {
                token.kind = TokenKind.Int;
                token.span = span3;
            }
        },
        'l' => {
            if (a == 'l' and b == 'e' and c == 't' and isdel(d)) {
                token.kind = TokenKind.Let;
                token.span = span3;
            }
        },
        'm' => {
            if (a == 'm' and b == 'u' and c == 't' and d == '&') {
                token.kind = TokenKind.MutAmpersand;
                token.span = span4;
            } else if (a == 'm' and b == 'u' and c == 't' and isdel(d)) {
                token.kind = TokenKind.Mut;
                token.span = span3;
            }
        },
        's' => {
            if (a == 's' and b == 'e' and c == 't' and isdel(d)) {
                token.kind = TokenKind.Set;
                token.span = span3;
            }
        },
        'r' => {
            if (a == 'r' and b == 'e' and c == 't' and d == 'u' and e == 'r' and f == 'n' and isdel(g)) {
                token.kind = TokenKind.Return;
                token.span = span6;
            }
        },

        '!' => {
            token.kind = TokenKind.Exclamation;
        },
        ';' => {
            token.kind = TokenKind.Semicolon;
        },
        '&' => {
            token.kind = TokenKind.Ampersand;
        },
        '\\' => {
            token.kind = TokenKind.BackSlash;
        },
        '?' => {
            token.kind = TokenKind.Question;
        },
        ',' => {
            token.kind = TokenKind.Comma;
        },
        '#' => {
            token.kind = TokenKind.Hash;
        },
        '.' => {
            if (a == '.' and b == '.' and c == '=') {
                token.kind = TokenKind.DotDotEq;
                token.span = span3;
            } else if (a == '.' and b == '.') {
                token.kind = TokenKind.DotDot;
                token.span = span2;
            } else {
                token.kind = TokenKind.Dot;
            }
        },
        '=' => {
            if (a == '=' and b == '=') {
                token.kind = TokenKind.EqEq;
                token.span = span2;
            } else {
                token.kind = TokenKind.Eq;
            }
        },
        '@' => {
            token.kind = TokenKind.At;
        },

        '+' => {
            token.kind = TokenKind.Plus;
        },
        '-' => {
            token.kind = TokenKind.Minus;
        },
        '*' => {
            token.kind = TokenKind.Star;
        },
        '/' => {
            if (a == '/' and b == '/' and c == '/') {
                const iend = std.mem.indexOfScalar(u8, code, '\n') orelse code.len;
                token.kind = TokenKind.Document;
                token.span[1] = @truncate(ichar + iend);
            } else if (a == '/' and b == '/') {
                const iend = std.mem.indexOfScalar(u8, code, '\n') orelse code.len;
                token.kind = TokenKind.Comment;
                token.span[1] = @truncate(ichar + iend);
            } else {
                token.kind = TokenKind.Slash;
            }
        },

        '(' => {
            token.kind = TokenKind.LParen;
        },
        ')' => {
            token.kind = TokenKind.RParen;
        },
        '{' => {
            token.kind = TokenKind.LBrace;
        },
        '}' => {
            token.kind = TokenKind.RBrace;
        },

        else => {},
    }

    // Parse identifiers and numbers
    if (token.kind == TokenKind.None) {
        if (std.ascii.isAlphabetic(a) or a == '_') {
            var iend: usize = 0;
            for (code) |x| {
                if (std.ascii.isAlphanumeric(x) or x == '_') {
                    iend += 1;
                } else {
                    break;
                }
            }
            token.kind = TokenKind.IdVal;
            token.span[1] = @truncate(ichar + iend);
        } else if (std.ascii.isDigit(a)) {
            var iend: usize = 0;
            for (code) |x| {
                if (std.ascii.isDigit(x)) {
                    iend += 1;
                } else {
                    break;
                }
            }
            token.kind = TokenKind.IntVal;
            token.span[1] = @truncate(ichar + iend);
        }
    }

    return .{ token, code[token.len()..] };
}

fn nextChar(code: []const u8, i: usize) u8 {
    if (i < code.len) {
        return code[i];
    } else {
        return ' ';
    }
}

fn isdel(c: u8) bool {
    return switch (c) {
        '0'...'9', 'a'...'z', 'A'...'Z' => false,
        else => true,
    };
}
