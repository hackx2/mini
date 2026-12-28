package mini.types;

enum abstract ConfigFlags(Int) to Int from Int { // i love numbers <3
	var NONE = 0x00;

	var STRICT = 1 << 0;

	/**
	 * Multiline strings.
	 *
	 * e.g.:
	 * ```ini
	 * val = """
	 * string here!!
	 * """
	 * ```
	 */
	var MULTILINE_STRINGS = 1 << 1;

	/**
	 * Inline comments
	 *
	 * e.g.:
	 * ```ini
	 * [section] ; hi
	 * key=value # yo
	 * ```
	 */
	var INLINE_COMMENTS = 1 << 2;

	/**
	 * Semicolon (;) comments
	 *
	 * e.g.:
	 * ```ini
	 * [section]
	 * key=value
	 * ; Hewwwo!!!
	 * ```
	 */
	var SEMICOLON_COMMENTS = 1 << 3;

	/**
	 * Allow hashtag comments.
	 *
	 * e.g.:
	 * ```ini
	 * [section]
	 * key=value
	 * # Hewwo!!!
	 * ```
	 */
	var HASHTAG_COMMENTS = 1 << 4;

	/**
	 * Also allow colon delimiters (like Python)
	 *
	 * e.g.:
	 * ```ini
	 * [section]
	 * val: "waves"
	 * ```
	 */
	var COLON_DELIMITERS = 1 << 5;

	/**
	 * Stores values as written (doesn't escape anything).
	 *
	 * e.g.:
	 * ```ini
	 * [section]
	 * val = "C:\new\tab\or\something"
	 * ```
	 */
	var RAW_VALUES = 1 << 6;

	/** 
	 * Throw on a duplicate section header instead of merging. \
	 * Without this flag, duplicate sections merge together (last pair with the same key wins). 
	 */
	var UNIQUE_SECTIONS = 1 << 7;

	/** Legacy Support: `"..."` & `'...'` strings can span multiple lines. **/
	var QUOTED_NEWLINES = 1 << 8; // for cne


	//todo: more flags n' stuff... give ppl more control over this ^w^
	// ? do we make flag groups? e.g. comment-based flags, section-based, delimiter-based, etc
	
	public static final DEFAULT:ConfigFlags = STRICT | MULTILINE_STRINGS | SEMICOLON_COMMENTS | HASHTAG_COMMENTS | INLINE_COMMENTS | UNIQUE_SECTIONS; // make a macro do all dis

	@:op(A | B) static function or(a:ConfigFlags, b:ConfigFlags):ConfigFlags;
	@:op(A & B) static function and(a:ConfigFlags, b:ConfigFlags):ConfigFlags;
	@:op(~A) static function not(a:ConfigFlags):ConfigFlags;

	public inline function contains(val:ConfigFlags) {
		return (this & val) == val;
	}

	public inline function remove(flag:ConfigFlags):ConfigFlags {
		return this & ~flag;
	}
}