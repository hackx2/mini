package mini.parsing;

import mini.types.DelimiterType;
import mini.types.CommentVariant;
import mini.types.ConfigFlags;

using StringTools;

@:nullSafety(Strict)
class Lexer {
	/** config **/
	public var flags:ConfigFlags;
	var src:String;

	public function new(src:String, flags:Null<ConfigFlags>) {
		this.src = src;
		this.flags = (flags ?? ConfigFlags.DEFAULT);
		pos = _BOMLength();
	}

	// https://en.wikipedia.org/wiki/Byte_order_mark
	@:noCompletion function _BOMLength():Int {
		if(peek(0) == 0xFEFF) return 1;
		if(peek(0) == 0xEF && peek(1) == 0xBB && peek(2) == 0xBF) return 3;
		return 0;
	}

	var tokens:Array<Token> = [];
	var pos:Int = 0;
	var line:Int = 1;
	var pointer:Int = 0;

	public function nextToken():Token {
		while (pointer >= tokens.length) {
			if (tokens.length > 0) {
				#if python @:nullSafety(Off) #end tokens.resize(0);
				pointer = 0;
			}

			if (pos >= src.length) return new Token(Eof, line);
			doLine();
		}
		return tokens[pointer++];
	}

	function doLine() {
		skipSpaces();

		if (isEol()) {
			consumeEol();
			return;
		}

		final c:Int = peek();

		if (isCommentPrefix(c)) {
			emit(readComment());
			consumeEol();
			return;
		}

		if (c == '['.code) {
			doSectionHeader();
			return;
		}

		doKeyValue();
	}

	function readComment(isInline:Bool = false) {
		// again, i don't like hardcoding the comment prefixes like this...
		// todo: come up with a customize alternative to this
		final variant = next() == '#'.code ? HASHTAG : SEMICOLON;
		return Comment(advanceToEol().rtrim(), variant, isInline);
	}

	function doSectionHeader():Void {
		final start:Int = pos;
		final eol:Int = findEol(start);

		// calc close
		var close = -1;
		for(i in start+1...eol) if(src.fastCodeAt(i) == ']'.code) {
			close = i;
			break;
		}

		emit(SectionStart);
		if(close != -1) {
			emit(SectionName(src.substring(start + 1, close).trim()));
			emit(SectionEnd);
			pos = close + 1;
		} else {
			// if theres no `[`, we just emit what is there.
			// malformation detection is the parsers job.
			emit(SectionName(src.substring(start + 1, eol).trim()));
			pos = eol;
		}

		skipSpaces();

		if(isCommentPrefix(peek())) emit(readComment(true));
		else if(!isEol()) return;
		
		consumeEol();
	}

	function findDelimiter(from, eol:Int):Int {
		final allowColon = flags.contains(COLON_DELIMITERS);
		for(i in from...eol) {
			final code = src.fastCodeAt(i);

			// prevents `val ; = false` from being parsed as Key("val"), Delimiter(EQUALS), Value("false")
			if (flags.contains(INLINE_COMMENTS) && i > from && isCommentPrefix(code) && isSpace(src.fastCodeAt(i - 1))) {
				break;
			}
			
			if (code == "=".code || (allowColon && code == ":".code)) {
				return i;
			}
		}
		return -1;
	}

	function doKeyValue():Void {
		final start:Int = pos;
		final eol = findEol(start);
		final eq = findDelimiter(start, eol);

		if (eq == -1) {
			final split = flags.contains(INLINE_COMMENTS) ? findInlineComment(start, eol) : -1;
			
			if(split != -1) {
				emit(Key(src.substring(start, split).trim()));
				pos = split;
				emit(readComment(true));
			} else {
				emit(Key(advanceToEol().trim()));
			}

			consumeEol();
			return;
		}

		final delimiterType:DelimiterType = src.charAt(eq);
		final key:String = src.substring(start, eq).rtrim();
		
		if (key.length > 0) emit(Key(key));
		emit(Delimiter(delimiterType));

		pos = eq + 1;
		doValue();
		consumeEol();
	}

	function doValue():Void {
		skipSpaces();

		final valueStart:Int = pos;
		final valueLine:Int = line;
		final c:Int = peek();

		if (c == '"'.code || c == "'".code) {
			next();
			final s:Null<String> = readString(c);

			if (s != null) {
				skipSpaces();
				if (isEol()) {
					emit(Value(s, true), valueLine);
					return;
				}
				if (isInlineComment()) {
					emit(Value(s, true), valueLine);
					emit(readComment(true));
					return;
				}
			}

			pos = valueStart;
			line = valueLine;
		}

		final raw:String = advanceToEol();
		final endPos:Int = pos;

		if (flags.contains(INLINE_COMMENTS)) {
			final split:Int = findInlineComment(valueStart, endPos);
			if (split != -1) {
				emit(Value(raw.substring(0, split-valueStart).rtrim(), false));
				// back to the comment prefix
				pos = split;
				emit(readComment(true));
				return;
			}
		}

		emit(Value(raw.trim(), false));
	}

	/** index of comment prefix within the given str **/
	function findInlineComment(from:Int, to:Int):Int {
		for (i in from...to) {
			if(i > 0 && isCommentPrefix(src.fastCodeAt(i)) && isSpace(src.fastCodeAt(i-1))) {
				return i;
			}
		}
		return -1;
	}

	function readString(quote:Int):Null<String> {
		final buf:StringBuf = new StringBuf();

		final isMultiline:Bool = flags.contains(MULTILINE_STRINGS) && peek() == quote && peek(1) == quote;
		final isRawString:Bool = flags.contains(RAW_VALUES) || quote == "'".code;

		// multiline... skip the next 2 quotes
		if (isMultiline) {
			pos += 2;

			// drop the newline after opening multiline quotes
			if(peek() == '\r'.code && peek(1) == '\n'.code) pos++;
			if(peek() == '\n'.code) {
				pos++;
				line++;
			}
		}

		while (true) {
			if (pos >= src.length)
				return null;

			final code:Int = next();

			if (isMultiline && code == quote && peek() == quote && peek(1) == quote) {
				pos += 2;
				break;
			}

			if (!isMultiline && code == quote) break;

			if (!isRawString && code == "\\".code && pos < src.length) {
				final nextCode:Int = next();
				switch nextCode {
					case '"'.code | "'".code | "\\".code: buf.addChar(nextCode);
					case 'n'.code: buf.addChar("\n".code);
					case 'r'.code: buf.addChar("\r".code);
					case 't'.code: buf.addChar("\t".code);
					default:
						buf.addChar("\\".code);
						buf.addChar(nextCode);
						if (nextCode == "\n".code) line++;
				}
				continue;
			}

			// CRLF to just a regular LF
			if(!flags.contains(RAW_VALUES) && code =='\r'.code && peek() == '\n'.code) continue;

			// regular strings (e.g. "...") CANNOT span multiple lines
			if(!isMultiline && code == "\n".code && !flags.contains(QUOTED_NEWLINES)) return null;
			if (code == "\n".code) line++;

			buf.addChar(code);
		}

		return buf.toString();
	}

	inline function emit(t:TokenType, ?line:Int) {
		tokens.push(new Token(t, line ?? this.line));
	}

	inline function next():Int return pos < src.length ? src.fastCodeAt(pos++) : -1;
	inline function peek(?offset:Int = 0):Int {
		final pos = pos + (offset??0);
		return pos < src.length ? src.fastCodeAt(pos) : -1;
	}
	
	inline function isInlineComment():Bool return flags.contains(INLINE_COMMENTS) && isCommentPrefix(peek());
	inline function isSpace(c:Int):Bool return c == " ".code || c == "\t".code;
	inline function isCommentPrefix(c:Int):Bool return (flags.contains(SEMICOLON_COMMENTS) && c == ';'.code) || (flags.contains(HASHTAG_COMMENTS) && c == "#".code);
	inline function skipSpaces():Void while (isSpace(peek())) pos++;
	inline function isEol():Bool {
		final c = peek();
		return c == -1 || c == "\n".code || (c == "\r".code && peek(1) == "\n".code);
	}

	function findEol(from:Int):Int {
		var i:Int = from;
		while (i < src.length && src.fastCodeAt(i) != "\n".code) i++;
		return i;
	}

	function advanceToEol():String {
		final start:Int = pos;
		while (!isEol()) pos++;
		return src.substring(start, pos);
	}

	function consumeEol():Void {
		if (peek() == "\r".code && peek(1) == "\n".code) pos++;
		if (peek() == "\n".code) {
			pos++;
			emit(Newline);
			line++;
		}
	}

	//////////////////////////////////////////////////////////////////////////////////////

	public static function tokenize(data:String, ?flags:Null<ConfigFlags>):Array<Token> {
		final lexer:Lexer = new Lexer(data, flags ?? ConfigFlags.DEFAULT);
		final tokens:Array<Token> = new Array<Token>();

		var token;
		while ((token = lexer.nextToken()).token != Eof) {
			tokens.push(token);
		}

		return tokens;
	}
}

final class Token {
	public final token:TokenType;
	public final line:Int;

	public inline function new(token:TokenType, line:Int) {
		this.token = token;
		this.line = line;
	}

	public function toString():String return '(Token: token: $token line: $line)';
}

enum TokenType {
	SectionStart; // [
	SectionName(name:String); // [ ... ]
	SectionEnd; // ]

	Key(s:String); // ... =
	Delimiter(type:DelimiterType); // =
	Value(s:String, quoted:Bool); // = ...

	Newline; // \n
	Comment(comment:String, variant:CommentVariant, isInline:Bool);
	Eof;
}
