package cases;

import mini.types.ConfigFlags;
import utest.Assert;
import mini.parsing.Lexer;
import utest.Test;

class LexerTest extends Test {
	function testHeaderComment() {
		final sure = "
		[hi] # sure
		yo=y
		";
		final e = Lexer.tokenize(sure).map(t -> t.token);
		final tokens:Array<TokenType> = [
			Newline,
			SectionStart,
			SectionName("hi"),
			SectionEnd,
			Comment(" sure", HASHTAG, true),
			Newline,
			Key("yo"),
			Delimiter(EQUALS),
			Value("y", false),
			Newline
		];
		Assert.same(tokens,e);
	}

	function testIntegrity() {
		final flags = ConfigFlags.DEFAULT | COLON_DELIMITERS;
		final tokens = Lexer.tokenize("a=b\nc:d # meow\n e=\n", flags).map(t -> t.token);
		Assert.same([
			Key("a"), Delimiter(EQUALS), Value("b",false), Newline,
			Key("c"), Delimiter(COLON), Value("d",false), Comment(" meow", HASHTAG, true), Newline,
			Key("e"), Delimiter(EQUALS), Value("",false), Newline
		], tokens);
	}

	function testCommentAsValue() {
		// should result in an empty value, plus a comment
		final tokens = Lexer.tokenize('val = ; yo').map(t->t.token);
		Assert.same([
			Key("val"),
			Delimiter(EQUALS),
			Value("", false),
			Comment(" yo", SEMICOLON, true)
		], tokens);
	}

	function testWeirdValueGlitch() { // can't think of a good unit name QwQ
		final tokens = Lexer.tokenize('val ; = false').map(t -> t.token);
		trace(tokens);
		Assert.same([
			Key('val'),
			Comment(' = false', SEMICOLON, true)
		], tokens);
	}

	// should parse correctly. lexer shouldn't complain about syntax
	function testPairAfterHeader() {
		final tokens = Lexer.tokenize("[_] meow=yes\n");
		Assert.same([
			SectionStart, SectionName("_"), SectionEnd,
			Key("meow"), Delimiter(EQUALS), Value("yes", false), Newline
		], tokens.map(t -> t.token));

		// ensure lines are being tracked correctly...
		Assert.same([1,1,1,1,1,1,1], tokens.map(l -> l.line));
	}

	function testNothing() {
		final tokens = Lexer.tokenize("");
		Assert.same([], tokens.map(t -> t.token));
	}

	function testLonesomeSection() {
		final tokens = Lexer.tokenize("[section]");
		Assert.same([
			SectionStart, SectionName("section"), SectionEnd
		], tokens.map(t -> t.token));
	}

	function testRegularStringSpanningMultipleLines() {
		final tokens = Lexer.tokenize("a=\"x\nb=y\"\n", ConfigFlags.DEFAULT).map(t -> t.token);
		Assert.same([
			Key("a"), Delimiter(EQUALS), Value("\"x", false), Newline,
			Key("b"), Delimiter(EQUALS), Value("y\"", false), Newline
		], tokens);
	}

	function testSection2() {
		final tokens = Lexer.tokenize("[twin\n]", ConfigFlags.DEFAULT).map(t -> t.token);
		Assert.same([
			SectionStart, SectionName("twin"), Newline, Key("]")
		], tokens);
	}
}
