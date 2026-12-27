package mini.parsing;

import mini.types.DelimiterType;
import mini.types.Entry;
import mini.parsing.Lexer;
import mini.types.ConfigFlags;
import haxe.extern.EitherType;
import mini.parsing.Lexer;
import mini.IniError;
import mini.Ini;

using StringTools;

@:nullSafety(Strict)
class Parser {
	public var tokens:Array<Token>;
	public var pos:Int = 0;
	
	public var line(get, never):Int;
	@:noCompletion inline function get_line():Int {
		return (pos > 0 && pos <= tokens.length) ? tokens[pos - 1].line : 1;
	}

	public var flags:ConfigFlags;
	public var onError:Null<IniError->Void>;

	public function new(tokens:Array<Token>, ?flags:ConfigFlags) {
		this.flags = flags ?? ConfigFlags.DEFAULT;
		this.tokens = tokens;
	}

	@:access(mini.Ini)
	public function parseIni():Ini {
		final doc = new Ini();
		var current:Section = doc;

		while (peek().token != Eof) {
			switch peek().token {
				case SectionStart:
					final parsed = parseSection();

					if(flags.contains(STRICT)) {
						if(parsed.name == null) {
							error('Section name cannot be null');
						} else if(parsed.name.length == 0) {
							error('Section name cannot be empty');
						}
					}

					final name = parsed.name ?? '<unknown>';
					final existing = doc.section(name);

					if(existing == null) {
						doc.sections.push(parsed);
						current = parsed;
					} else {
						if(flags.contains(UNIQUE_SECTIONS)) { // do we uh yknow merge this?
							error('Duplicate section "$name"');
						}
						current = existing;

						// check and give inline section comments their own line
						switch peek().token {
							case Comment(comment, variant, true):
								next(); // uninline it
								current.entries.push(Comment(comment, variant, false));
							default:
						}
					}
				case Key(_):
					final entry = parseKeyValue();
					if(entry != null) current.entries.push(entry);
				case Delimiter(_):
					if(flags.contains(STRICT)) {
						error(MissingKey, peek().line);
					}
					skipLine();
				case Comment(text, variant, isInline):
					next();
					current.entries.push(Comment(text, variant, isInline));
				case Newline:
					if (pos == 0 || Type.enumEq(tokens[pos - 1].token, Newline)) {
						current.entries.push(Newline);
					}
					next();
				case Eof: break;
				default: throw error(UnexpectedToken(peek().token));
			}
		}

		return doc;
	}

	function parseSection():Section {
		expect(SectionStart);

		final name = switch next().token {
			case SectionName(name): name;
			default: throw error(Expected('section name'));
		}

		//expect(SectionEnd);
		switch peek().token {
			case SectionEnd: next();
			default: if(flags.contains(STRICT)) error('Unclosed section header');
		}

		// non strict mode allows you to define pairs (key=val)
		// on the same line as the header.
		if(flags.contains(STRICT)) switch peek().token {
			case Newline | Eof | Comment(_, _, true):
			default:
				// pairs & non-inline comments shouldn't be defined on the same line as header (inline comments are fine)
				error('Unexpected content after section header', peek().line);
		}

		return new Section(name);
	}

	function parseKeyValue():Null<Entry> {
		final key = switch next().token {
			case Key(s): s;
			default: throw error(Expected('key'));
		}

		final delimiter:Null<DelimiterType> = switch peek().token {
			case Delimiter(type):
				next();
				type;
			default: 
				if(flags.contains(STRICT)) {
					// ? allow custom delimiters?
					final expected = flags.contains(COLON_DELIMITERS) ? "'=' or ':'" : "'='";
					error(Expected(expected));
				}
				skipLine();
				return null;
		}

		final value = switch next().token {
			case Value(s, quoted):
				//quoted ??= false;
				if(!quoted && flags.contains(STRICT) && startsWithQuote(s)) {
					error('Malformed quoted value', peek().line);
				}
				s;
			default: throw error(Expected('value after key $key'));
		}

		return Pair(key, value, delimiter ?? EQUALS);
	}
	
	// as the name suggests, this method checks on whether `s` starts with a `"` or `'`.
	function startsWithQuote(s:String) {
		return s.length > 0 && (s.fastCodeAt(0) == '"'.code || s.fastCodeAt(0) == "'".code);
	}

	function skipLine():Void {
		while (true){
			switch peek().token {
				case Newline | Eof: return;
				default: next();
			}
		}
	}

	// ---

	inline function error(dyn:EitherType<String, ErrorKind>, ?line:Int):IniError {
		final err = new IniError(dyn, line ?? this.line);
		final handle = onError;
		if(handle == null) throw err;
		handle(err);
		return err;
	}

	inline function peek(?offset:Int = 0):Token { // -w-
		offset ??= 0;
		final position:Int = pos + offset;
		if(position >= 0 && position < tokens.length) return tokens[position];
		return new Token(Eof, tokens.length > 0 ? tokens[tokens.length - 1].line : 1);
	}

	inline function next():Token {
		if (pos >= tokens.length) throw error(UnexpectedEof);
		return tokens[pos++];
	}

	inline function expect(expected:TokenType):Void {
		final token:TokenType = next().token;
		if (Type.enumIndex(token) != Type.enumIndex(expected)) { // mrrp~
			final expected = Type.enumConstructor(expected);
			throw error(Expected(expected, Std.string(token)));
		}
	}

	// ---

	public function toString():String { // ? do we keep this?
		// it looks cool i gues....
		return '(Parser: pos: $pos/${tokens.length} line: $line next: ${peek().token})';
	}

	// ---
		
	public static function parse(tokens:EitherType<String, Array<Token>>, ?flags:ConfigFlags, ?onError:IniError->Void):Ini {
		final tokens:Array<Token> = tokens is String ? Lexer.tokenize(tokens, flags) : cast tokens;
		final parser = new Parser(tokens, flags);
		parser.onError = onError;// ?? @:privateAccess Ini.__defaultOnError;
		return parser.parseIni();
	}
}
