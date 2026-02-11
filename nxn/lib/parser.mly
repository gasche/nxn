%{
  let location (x: Lexing.position) =
    let lnum = x.pos_lnum in
    let cnum = x.pos_cnum - x.pos_bol in
    let loc = Ast.Loc{lnum=lnum; cnum=cnum} in
    loc
  ;;

  let position (startpos: Lexing.position) (endpos: Lexing.position) =
    let start = location startpos in
    let end' = location endpos in
    let pos = Ast.Pos{start=start; end'=end'} in
    pos
  ;;

  let _pos (loc: Lexing.position * Lexing.position) =
    let startpos, endpos = loc in
    position startpos endpos
  ;;
%}

%token <int> INTVAL
%token <float> FLOATVAL
%token <string> IDVAL

%token AS
%token AND
%token CON
%token ELSE
%token FALSE
%token FLOAT
%token FN
%token IF
%token INT
%token LET
%token MUT
%token NOT
%token OR
%token RETURN
%token SET
%token TRUE
%token UNDEFINED

%token EQEQ
%token EQ
%token NE
%token LE
%token GE
%token LT
%token GT

%token SEMICOLON
%token COLON
%token COMMA
%token AT
%token DOTDOT
%token DOT
%token QUESTION
%token TICK
%token EXCLAMATION
%token AMPERSAND
%token HASH
%token TILDE
%token PERCENT
%token DOLLAR
%token LBRACE
%token RBRACE
%token LPAREN
%token RPAREN
%token LBRACK
%token RBRACK
%token LANGLE
%token RANGLE
%token PLUS
%token MINUS
%token STAR
%token SLASH
%token CARET
%token BAR

%token EOF

(* Lowest priority at the top *)
%nonassoc LE GE LT GT
%nonassoc EQ NE
%nonassoc NOT
%left PLUS MINUS
%left STAR SLASH
%left DOT
%nonassoc UPLUS UMINUS
%nonassoc TRY UCONREF UMUTREF UDEREF
(* Highest priority at the bottom *)

(* Start parsing from the file node *)
%start      file
%type       <Ast.file> file

%%

file:
    | EOF {
        Ast.File {entities = []; file = "I DON'T KNOW!"} }
    | e = nonempty_list(entities) EOF {
        Ast.File {entities = []; file = "I DON'T HECCIN' KNOW!"} }

entities:
    | FN n=id; LPAREN a=seplist(COMMA,args); RPAREN t=rtypes; b=blocks; {()}

blocks:
    | LBRACE s=list(stmts); RBRACE {()}

stmts:
    | LET v=seplist(COMMA,vars); EQ e=exprs; SEMICOLON {()}
    | SET e=exprs; SEMICOLON {()}
    | v=seplist(COMMA,primary); EQ e=exprs; SEMICOLON {()}
    | RETURN e=exprs; SEMICOLON {()}
    | x=postfix; SEMICOLON {()}
    | b=blocks; {()}
    | x=ifstmts; {()}

exprs:
    | LPAREN x=exprs; RPAREN {()}
    | x=postfix; {()}
    | x=biops; {()}
    | x=unops; {()}

postfix:
    | x=compound; {()}
    | x=postfix; QUESTION %prec TRY {()}

biops:
    | x=exprs; PLUS  y=exprs; %prec PLUS  {()}
    | x=exprs; MINUS y=exprs; %prec MINUS {()}
    | x=exprs; STAR  y=exprs; %prec STAR  {()}
    | x=exprs; SLASH y=exprs; %prec SLASH {()}
    | x=exprs; DOT y=exprs; %prec DOT {()}
    | x=conds; {()}

unops:
    | PLUS x=exprs; %prec UPLUS {()}
    | MINUS x=exprs; %prec UMINUS {()}
    | NOT x=exprs; %prec NOT {()}
    | AMPERSAND x=exprs; %prec UCONREF {()}
    | MUT AMPERSAND x=exprs; %prec UMUTREF {()}
    | STAR x=exprs; %prec UMUTREF {()}
    | EXCLAMATION x=exprs; %prec UDEREF {()}

conds:
    | x=exprs; EQ y=exprs; %prec EQ {()}
    | x=exprs; NE y=exprs; %prec NE {()}
    | x=exprs; LE y=exprs; %prec LE {()}
    | x=exprs; GE y=exprs; %prec GE {()}
    | x=exprs; LT y=exprs; %prec LT {()}
    | x=exprs; GT y=exprs; %prec GT {()}

compound:
    | x=primary; {()}
    | AT x=ifexprs; {()}
    | AT x=blocks; {()}

primary:
    | x=terms; {()}
    | i=id; LPAREN a=seplist(COMMA,exprs); RPAREN {()}

ifstmts:
    | IF c=conds; b=blocks; o=option(elsebranch); {()}
ifexprs:
    | IF c=conds; b=blocks; o=option(elsebranch); {()}
elseifexprs:
    | ELSE IF c=exprs; b=blocks; o=option(elsebranch); {()}
elseexprs:
    | ELSE b=blocks; {()}
elsebranch:
    | x=elseifexprs; {()}
    | x=elseexprs; {()}

terms:
    | LPAREN RPAREN {()}
    | UNDEFINED {()}
    | x=INTVAL; {()}
    | x=FLOATVAL; {()}
    | x=id; {()}
    | AT LPAREN x=septuple(COMMA,exprs); RPAREN {()}
    | x=bools; {()}

bools:
    | TRUE {()}
    | FALSE {()}

args:
    | s=states; h=shadow; n=id; t=types; {()}

vars:
    | s=states; h=shadow; n=id; t=option(types); {()}

rtypes:
    | {()}
    | t=types; {()}

types:
    | LPAREN RPAREN {()}
    | INT {()}
    | FLOAT {()}
    | LPAREN t=septuple(COMMA,types); RPAREN {()}

states:
    | {()}
    | CON {()}
    | MUT {()}
    | SET {()}

id:
    | i=IDVAL; {()}

shadow:
    | {()}
    | PLUS {()}

seplist(SEP, NODE):
    | {()}
    | x=NODE; {()}
    | x=NODE; SEP y=seplist(SEP,NODE); {()}

septuple(SEP, NODE):
    | x=NODE; SEP y=NODE; {()}
    | x=NODE; SEP y=septuple(SEP,NODE); {()}
