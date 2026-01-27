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
    Continue,
    Float,
    Function,
    Ice,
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
    MutAmpersand,
    Ampersand,
    BackSlash,
    Question,
    Colon,
    Comma,
    Hash,
    DotDotEq,
    DotDot,
    Dot,

    LtEq,
    GtEq,
    Lt,
    Gt,
    NoEq,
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

    Document,
    Comment,
    White,
    None,
    Eof,
};
