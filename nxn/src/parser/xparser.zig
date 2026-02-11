const std = @import("std");
const lib = @import("../lib.zig");

const Token = lib.token.Token;
const TokenKind = lib.token.TokenKind;

const Parser = struct {
    text: []const u8,
    state: struct {
        itoken: usize,
        iline: usize,
        iword: usize,
        ichar: usize,
        curr: Token,
        next: Token,
    },

    const Self = @This();

    fn init(text: []const u8) Self {
        return .{
            .text = text,
            .state = .{
                .itoken = 0,
                .iline = 1,
                .iword = 1,
                .ichar = 0,
                .curr = undefined,
                .next = undefined,
            },
        };
    }

    fn deinit(self: Self) void {
        _ = self;
    }

    fn isEof(self: Self) bool {
        if (self.state.ichar < self.text.len) {
            return false;
        } else {
            return true;
        }
    }

    fn isNotEof(self: Self) bool {
        return !self.isEof();
    }

    fn kind(self: Self) TokenKind {
        return self.state.curr.kind;
    }

    fn peekKind(self: Self) TokenKind {
        return self.state.next.kind;
    }

    fn curr(self: Self) Token {
        return self.state.curr;
    }

    fn peek(self: Self) Token {
        return self.state.next;
    }

    fn lexNext(self: *Self) !void {
        if (self.isEof()) {
            return;
        }

        const c = self.text[self.state.ichar];

        // Track new lines
        if (c == '\n') {
            self.state.iline += 1;
            self.state.iword = 1;
        }

        // Tokenize next token
        const token, _ = try lib.lexer.nextToken(
            self.text,
            self.text[self.state.ichar..],
            self.state.iline,
            self.state.ichar,
            .Standard,
        );

        // Report lexer errors
        if (token.kind == .None) {
            var buf1: [128]u8 = undefined;
            try lib.errorx.writeError(
                try std.fmt.bufPrint(
                    &buf1,
                    "Unknown token. (At Line: {}, Token: {})\n",
                    .{ self.state.iline, self.state.iword },
                ),
            );
            try lib.errorx.panic(self.text, self.state.iline, "Unknown token found by lexer.");
        }

        // Update state
        if (token.kind != .None and token.kind != .White) {
            self.state.ichar += token.len();
            self.state.iword += 1;
            self.state.next = token;
        } else {
            self.state.ichar += token.len();
            try self.lexNext();
        }
    }

    fn skip(self: *Self) !void {
        self.state.curr = self.state.next;
        try self.lexNext();
    }

    fn skipComment(self: *Self) !void {
        if (self.isNotEof()) {
            while (self.kind() == .Document or self.kind() == .Comment) {
                try self.skip();
                if (self.isEof()) {
                    break;
                }
            }
        }
    }

    fn matchToken(self: Self, expect: TokenKind) !void {
        if (self.kind() != expect) {
            var buf: [256]u8 = undefined;
            try lib.errorx.panic(
                self.text,
                self.curr().line,
                try std.fmt.bufPrint(
                    &buf,
                    "Expected token {} was not found while parsing. Instead {} token was found.",
                    .{ expect, self.curr().kind },
                ),
            );
        }
    }

    fn skipToken(self: *Parser, expect: TokenKind) !void {
        try self.matchToken(expect);
        try self.skip();
        try self.skipComment();
    }

    fn todo(self: Self) !void {
        var buf: [128]u8 = undefined;
        try lib.errorx.panic(
            self.text,
            self.curr().line,
            try std.fmt.bufPrint(
                &buf,
                "TODO: Yet to parse {} token.",
                .{self.curr().kind},
            ),
        );
    }
};

const Context = struct {
    p: Parser,
};

pub fn parse(mem: std.mem.Allocator, text: []const u8) !void {
    var c = Context{ .p = Parser.init(text) };
    defer c.p.deinit();
    try c.p.lexNext();
    try c.p.skip();
    try parseEntities(mem, &c);
}

fn parseEntities(mem: std.mem.Allocator, c: *Context) anyerror!void {
    try c.p.skipComment();
    while (c.p.isNotEof()) {
        switch (c.p.kind()) {
            .Function => {
                try c.p.skipToken(.Function);
                const name = try parseId(mem, c);
                try c.p.skipToken(.LParen);
                const args = try parseArgDefs(mem, c);
                try c.p.skipToken(.RParen);
                const typex = try parseRetType(mem, c);
                const block = try parseBlock(mem, c);
                lib.ignore(.{ name, args, typex, block });
            },
            else => {
                try c.p.todo();
            },
        }
    }
    lib.ignore(.{ mem, &c });
}

fn parseBlock(mem: std.mem.Allocator, c: *Context) anyerror!void {
    try c.p.skipToken(.LBrace);
    while (c.p.kind() != .RBrace) {
        switch (c.p.kind()) {
            .Let => {
                try c.p.skipToken(.Let);
                while (c.p.kind() != .Eq) {
                    const state = try parseState(mem, c);
                    const name = try parseId(mem, c);
                    if (c.p.kind() != .Eq) {
                        try c.p.skipToken(.Comma);
                    }
                    lib.ignore(.{ state, name });
                }
                try c.p.skipToken(.Eq);
                const expr = try parseExpr(mem, c, 0);
                try c.p.skipToken(.Semicolon);
                lib.ignore(.{expr});
            },
            .Set => {
                try c.p.skipToken(.Set);
                const expr = try parseExpr(mem, c, 0);
                try c.p.skipToken(.Semicolon);
                lib.ignore(.{expr});
            },
            .Ice => {
                try c.p.skipToken(.Ice);
                const state = parseState(mem, c);
                while (c.p.kind() != .Semicolon) {
                    const name = parseId(mem, c);
                    if (c.p.kind() != .Semicolon) {
                        try c.p.skipToken(.Comma);
                    }
                    lib.ignore(.{ name, state });
                }
                try c.p.skipToken(.Semicolon);
            },
            .Return => {
                try c.p.skipToken(.Return);
                const expr = try parseExpr(mem, c, 0);
                try c.p.skipToken(.Semicolon);
                lib.ignore(.{expr});
            },
            else => {
                const expr = try parseExpr(mem, c, 0);
                switch (c.p.kind()) {
                    .Semicolon => {
                        try c.p.skipToken(.Semicolon);
                    },
                    .Eq, .Comma => {
                        while (c.p.kind() != .Eq) {
                            const name = try parseExpr(mem, c, 0);
                            if (c.p.kind() != .Eq) {
                                try c.p.skipToken(.Comma);
                            }
                            lib.ignore(.{name});
                        }
                        try c.p.skipToken(.Eq);
                        const expr2 = try parseExpr(mem, c, 0);
                        try c.p.skipToken(.Semicolon);
                        lib.ignore(.{expr2});
                    },
                    else => {
                        unreachable;
                    },
                }
                lib.ignore(.{expr});
            },
        }
    }
    try c.p.skipToken(.RBrace);
    lib.ignore(.{ mem, &c });
}

/// Parse expression using pratt's operator precedence.
/// See the article link shared below to understand this better.
/// 1. https://matklad.github.io/2020/04/13/simple-but-powerful-pratt-parsing.html (https://ghostarchive.org/archive/BDR6F)
fn parseExpr(mem: std.mem.Allocator, c: *Context, bp: u8) anyerror!void {
    var lexpr = x: switch (c.p.kind()) {
        .LParen => {
            try c.p.skipToken(.LParen);
            const expr = try parseExpr(mem, c, 0);
            try c.p.skipToken(.RParen);
            break :x expr;
        },
        else => {
            const expr = try parseCompoundExpr(mem, c, bp);
            break :x expr;
        },
    };

    switch (c.p.kind()) {
        .Plus, .Minus, .Star, .Slash, .Dot, .Question, .BackSlash => {
            loop: while (true) {
                // Identify the postifx or infix operator
                const op = switch (c.p.kind()) {
                    .Plus, .Minus, .Star, .Slash, .Dot => c.p.kind(), // Infix
                    .Question, .BackSlash => c.p.kind(), // Postfix
                    .Comma, .Semicolon, .Eq => break :loop,
                    .RParen, .RBrace => break :loop,
                    else => {
                        try c.p.todo();
                        unreachable;
                    },
                };

                // Calculate binding power of postfix operator
                if (postfixBind(op)) |x| {
                    const lbp, _ = x;
                    if (lbp < bp) {
                        break :loop;
                    }
                    try c.p.skipToken(op);

                    // Debug operator precedence
                    if (0 != 0) {
                        std.debug.print("{}\t{:>2} {:>2}\t\t<< (FOUND POSTFIX EXPRESSION)\n", .{ op, bp, lbp });
                    }

                    lexpr = lexpr; // TODO: lexpr = Ast.Unop(lexpr, op);
                    continue :loop;
                }

                // Calculate binding power of infix operator
                const lbp, const rbp = infixBind(op);
                if (lbp < bp) {
                    break :loop;
                }
                try c.p.skipToken(op);

                // Recurse until we find the highest precedence expression
                const rexpr = try parseExpr(mem, c, rbp);

                // Debug operator precedence
                if (0 != 0) {
                    std.debug.print("{}\t\t{:>2} {:>2} {:>2}\t<< (FOUND INFIX   EXPRESSION)\n", .{ op, bp, lbp, rbp });
                }

                lexpr = lexpr; // TODO: Use lexpr = Ast.Binop(lexpr, op, rexpr);
                lib.ignore(.{ lexpr, op, rexpr });
            }
        },
        else => {},
    }
    lib.ignore(.{ mem, &c });
    // TODO: return lexpr;
}

fn parseCompoundExpr(mem: std.mem.Allocator, c: *Context, bp: u8) anyerror!void {
    switch (c.p.kind()) {
        // Unary operators
        .Plus, .Minus, .Exclamation, .MutAmpersand, .Ampersand, .Star => {
            const op = c.p.kind();
            try c.p.skipToken(op);
            const expr = try parseExpr(mem, c, bp);
            lib.ignore(.{ op, expr }); // TODO: Unary operators
        },
        .Mut => {
            switch (c.p.peekKind()) {
                .Ampersand => {
                    try lib.errorx.panic(c.p.text, c.p.curr().line, //
                        "Incorrect use of mut in expression. Did you mean to use mut&? If so, remove space between mut and &.");
                },
                else => {
                    try lib.errorx.panic(c.p.text, c.p.curr().line, //
                        "Incorrect use of mut in expression.");
                },
            }
        },
        // Structs and tuples
        .Dot => {
            try c.p.skipToken(.Dot);
            try c.p.skipToken(.LBrace);
            while (c.p.kind() != .RBrace) {
                const expr = try parseExpr(mem, c, 0);
                if (c.p.kind() != .RBrace) {
                    try c.p.skipToken(.Comma);
                }
                lib.ignore(.{expr});
            }
            try c.p.skipToken(.RBrace);
        },
        // Blocks
        .At => {
            try c.p.skipToken(.At);
            switch (c.p.kind()) {
                .LBrace => {
                    const block = try parseBlock(mem, c);
                    lib.ignore(block);
                },
                else => {
                    try c.p.todo();
                },
            }
        },
        // Functions, Slices, or identifiers
        .IdVal => {
            const name = try parseId(mem, c);
            switch (c.p.kind()) {
                // Functions
                .LParen => {
                    try c.p.skipToken(.LParen);
                    while (c.p.kind() != .RParen) {
                        const expr = try parseExpr(mem, c, 0);
                        if (c.p.kind() != .RParen) {
                            try c.p.skipToken(.Comma);
                        }
                        lib.ignore(.{expr});
                    }
                    try c.p.skipToken(.RParen);
                },
                // Slices
                .LBrack => {
                    try c.p.skipToken(.LBrack);
                    const expr = try parseExpr(mem, c, 0);
                    try c.p.skipToken(.RBrack);
                    lib.ignore(.{expr});
                },
                else => {
                    lib.ignore(.{name}); // TODO: Identifier
                },
            }
        },
        // Floats
        .FloatVal => {
            try c.p.skipToken(.FloatVal);
        },
        // Ints
        .IntVal => {
            try c.p.skipToken(.IntVal);
        },
        else => {},
    }
    lib.ignore(.{ mem, &c });
}

fn parseRetType(mem: std.mem.Allocator, c: *Context) anyerror!void {
    switch (c.p.kind()) {
        .LBrace => {
            // TODO: Unit type
        },
        else => {
            try parseType(mem, c);
        },
    }
    lib.ignore(.{ mem, &c });
}

fn parseType(mem: std.mem.Allocator, c: *Context) anyerror!void {
    switch (c.p.kind()) {
        .Exclamation => {
            try c.p.skipToken(.Exclamation);
            _ = try parseRetType(mem, c);
        },
        .Ampersand => {
            try c.p.skipToken(.Ampersand);
            _ = try parseRetType(mem, c);
        },
        .MutAmpersand => {
            try c.p.skipToken(.MutAmpersand);
            _ = try parseRetType(mem, c);
        },
        .LParen => {
            try c.p.skipToken(.LParen);
            switch (c.p.kind()) {
                .RParen => {
                    try c.p.skipToken(.RParen); // TODO: Unit type
                },
                else => {
                    try c.p.todo(); // TODO: Tuple type
                },
            }
        },
        .Float => {
            try c.p.skipToken(.Float);
        },
        .Int => {
            try c.p.skipToken(.Int);
        },
        else => {
            try c.p.todo();
        },
    }
    lib.ignore(.{ mem, &c });
}

fn parseArgDefs(mem: std.mem.Allocator, c: *Context) anyerror!void {
    while (c.p.kind() != .RParen) {
        try c.p.skipToken(.IdVal);
        _ = try parseRetType(mem, c);
        if (c.p.kind() != .RParen) {
            try c.p.skipToken(.Comma);
        }
    }
    lib.ignore(.{ mem, &c });
}

fn parseState(mem: std.mem.Allocator, c: *Context) anyerror!void {
    switch (c.p.kind()) {
        .Mut => {
            try c.p.skipToken(.Mut); // TODO: Mutable variable
        },
        .Set => {
            try c.p.skipToken(.Set); // TODO: Assign variable
        },
        else => {
            // TODO: Immutable variable
        },
    }
    lib.ignore(.{ mem, &c });
}

fn parseId(mem: std.mem.Allocator, c: *Context) anyerror!void {
    const t = c.p.curr();
    try c.p.skipToken(.IdVal);
    lib.ignore(.{ mem, &c, t });
}

/// Postfix binding power for Pratt parsing
fn postfixBind(kind: TokenKind) ?struct { u8, void } {
    return switch (kind) {
        .Question, .BackSlash => .{ 90, {} },
        else => null,
    };
}

/// Prefix binding power for Pratt parsing
fn prefixBind(kind: TokenKind) ?struct { void, u8 } {
    return switch (kind) {
        .Plus, .Minus, .Exclamation, .MutAmpersand, .Ampersand, .Star => .{ {}, 80 },
        else => null,
    };
}

/// Infix binding power for Pratt parsing
fn infixBind(kind: TokenKind) [2]u8 {
    return switch (kind) {
        .Dot => .{ 90, 91 },
        .Star, .Slash => .{ 70, 71 },
        .Plus, .Minus => .{ 60, 61 },
        .LtEq, .GtEq, .Lt, .Gt => .{ 50, 51 },
        .NoEq, .EqEq => .{ 40, 41 },
        else => unreachable,
    };
}
