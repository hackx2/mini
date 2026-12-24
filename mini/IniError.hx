package mini;

import mini.parsing.Lexer.TokenType;
import haxe.extern.EitherType;

@:nullSafety(Strict)
final class IniError {
    public var line:Null<Int>;
    public var msg:Null<String>;
    public var kind:Null<ErrorKind>;

    public function new(msgOrKind:EitherType<String, ErrorKind>, ?line:Int) {
        if(msgOrKind is String) this.msg = msgOrKind;
        if(msgOrKind is ErrorKind) this.kind = msgOrKind;
        this.line = line;
    }

    public function toString():String {
        final txt:String = msg != null ? msg : switch kind {
            case Expected(what, null): 'Expected $what';
            case Expected(what, got): 'Expected $what, got $got';
            case UnexpectedEof: 'Unexpected end of input';
            case UnexpectedToken(token): 'Unexpected token: ${Std.string(token)}';
            case MissingKey: 'Missing key';
            case null | _: 'Unknown error';
        }

        return line == null ? txt : '$txt at line $line';
    }
}

enum ErrorKind {
    UnexpectedEof;
    Expected(what:String, ?got:String);
    UnexpectedToken(token:TokenType);
    MissingKey;
}