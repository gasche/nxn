pub const Token = struct {
    kind: TokenKind,
    span: [2]u32,
    line: u32,

    pub fn len(self: Self) usize {
        return self.span[1] - self.span[0];
    }

    const Self = @This();
};

pub const TokenKind = enum {
    As,
    Break,
    Comment,
    Continue,
    Document,
    Float,
    Function,
    Int,
    Let,
    Macro,
    Mut,
    Return,
    Set,
    Struct,
    Type,

    Exclamation,
    Semicolon,
    Question,
    Colon,
    Comma,
    Hash,
    DotDot,
    Dot,
    EqEq,
    Eq,
    At,

    Plus,
    Minus,
    Star,
    Slash,

    LParen,
    RParen,
    LBrace,
    RBrace,
    LBrack,
    RBrack,

    IdVal,
    IntVal,
    FloatVal,

    White,
    None,
};
