package mini;

import haxe.Exception;
import haxe.extern.EitherType;
import mini.parsing.Lexer.TokenType;

@:nullSafety(Strict)
final class IniError extends Exception {
    public var line:Null<Int>;
    public var kind:Null<ErrorKind>;

    public function new(msgOrKind:EitherType<String, ErrorKind>, ?line:Int) {
        final kind:Null<ErrorKind> = msgOrKind is String ? null : cast msgOrKind;
        final text:String = msgOrKind is String ? cast msgOrKind : normalizeError(cast msgOrKind);

        super(line == null ? text : '$text at line $line');

        this.kind = kind;
        this.line = line;
    }

    static function normalizeError(kind:ErrorKind) return switch kind {
        case Expected(what, null): 'Expected $what';
        case Expected(what, got): 'Expected $what, got $got';
        case UnexpectedEof: 'Unexpected end of input';
        case UnexpectedToken(token): 'Unexpected token: ${Std.string(token)}';
        case MissingKey: 'Missing key';
        case null | _: 'Unknown error';
    }
}

enum ErrorKind {
    UnexpectedEof;
    Expected(what:String, ?got:String);
    UnexpectedToken(token:TokenType);
    MissingKey;
}