package mini;

import mini.types.DelimiterType;
import mini.types.ConfigFlags;
import mini.Section;

using StringTools;

@:nullSafety(Strict)
class Printer {	
	@:access(mini.Ini)
	public static function print(ini:Ini, quoteStrings:Bool = false, ?flags:ConfigFlags) {
		final buf = printSection(ini, null, quoteStrings, flags);
		for(section in ini.sections) printSection(section, buf, quoteStrings, flags);
		return buf.toString().ltrim();
	}

	public static function printSection(section:Section, ?buf:StringBuf, quoteStrings:Bool = false, ?flags:ConfigFlags):StringBuf {
		buf ??= new StringBuf();
		flags ??= ConfigFlags.DEFAULT; // heh

		final name = section.name;
		if(name != null) buf.add('\n[${name}]');

		for(entry in section.entries) switch entry {
			case Pair(key, val, delimiter):
				final delimit:DelimiterType = flags.contains(COLON_DELIMITERS) ? delimiter : EQUALS;
				final doQuote:Bool = needsQuotes(val) || (quoteStrings && isPlainString(val));
				buf.add('\n$key$delimit${doQuote ? quoteValue(val, flags) : val}');
			case Comment(text, variant, isInline):
				final lines = text.replace('\r\n', '\n').replace('\r', '\n').split('\n');
				for(i => line in lines) {
					final isInlineAllowed = flags.contains(INLINE_COMMENTS);
					buf.add(isInlineAllowed && isInline && i == 0 ? ' $variant$line' : '\n$variant$line');
				}
			case Newline: buf.add('\n');
		}

		return buf;
	}

	static function validateSectionName() {
		// TODO: implement
	}

	static function validateKey() {
		// TODO: implement
	}

	static function isPlainString(val:String):Bool {
		final float = Std.parseFloat(val);
		return Math.isNaN(float) || Std.string(float) != val;
	}

	/**
	 * Whether `val` would parser differently if printed as-is...
	 */
	static function needsQuotes(val:String):Bool {
		if(val.length == 0) return false;

		final first = val.fastCodeAt(0);
		return first == '"'.code || first == "'".code
		|| val.contains('\n') || val.contains('\r') || val != val.trim()
		|| val.contains(' ;') || val.contains(' #')
		|| val.contains('\t;') || val.contains('\t#');
	}

	static function quoteValue(val:String, flags:ConfigFlags):String {
		final hasNewline = val.contains('\n') || val.contains('\r');
		final isRaw = flags.contains(RAW_VALUES);
		final safeBackslash = isRaw || !val.contains('\\');

		final hasCr:Bool = !isRaw && val.contains('\r');
		final prefix:String = val.startsWith('\n') || val.startsWith('\r\n') ? '\n' : '';
		if(!hasNewline) {
			if(safeBackslash && !val.contains('"')) return '"$val"';
			if(!val.contains("'")) return "'"+val+"'";
		} else if(!hasCr && flags.contains(MULTILINE_STRINGS)) {
			if(safeBackslash && !val.contains('"""') && !val.endsWith('"')) return '"""$prefix$val"""';
			if(!val.contains("'''") && !val.endsWith("'")) return "'''"+prefix+val+"'''";
		}

		// the val can only be written with escapes now, but raw mode
		// reads them LITERALLY (lol), so error instead of printing
		// something that cannot be fed back into the parser.
		if(isRaw) throw new IniError('Value cannot be printed with these flags');
		
		final result = val.replace('\\', '\\\\').replace('"', '\\"')
		.replace('\n', '\\n').replace('\r', '\\r').replace('\t', '\\t');

		return '"' + result + '"';
	}
}
