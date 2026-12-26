package cases;

import mini.IniError;
import mini.types.ConfigFlags;
import mini.parsing.Parser;
import utest.Assert;
import utest.Test;

class ParserTest extends Test {
	@:ignore
	function throws(func:()->Void):Bool {
		try func() catch(e:Dynamic) return true;
		return false;
	}

	function testStrictPairAfterHeader() {
		Assert.isTrue(throws(() -> Parser.parse("[_] a=b\n", ConfigFlags.STRICT)));
	}

	function testStrictInlineCommentAfterHeader() {
		Assert.isFalse(throws(() -> Parser.parse("[_] # hai\n", ConfigFlags.STRICT | ConfigFlags.DEFAULT)));
	}

	function testNonStrictPairAfterHeader() {
		Assert.isFalse(throws(() -> {
			Parser.parse("[c] A=B\n", ConfigFlags.NONE);
		}));
	}

	function testStrictRegularStringSpanningMultipleLinesError() {
		var msg = "";
		try Parser.parse("a=\"x\nb=y\"\n", ConfigFlags.STRICT)
		catch (e:Dynamic) msg = Std.string(e);
		Assert.isTrue(msg.indexOf("line 1") != -1);
	}

	// holy moly
	function testNonStrictModeRegularStringSpanningMultipleLines() {
		Assert.isFalse(throws(() -> Parser.parse("a=\"x\nb=y\"\n", ConfigFlags.NONE)));
	}

	function testUniqueSections() {
		Assert.raises(() -> {
			Parser.parse('[yes]\nhi=false\n[yes]\nhi2=true', ConfigFlags.DEFAULT | UNIQUE_SECTIONS);
		}, IniError);
	}

	function testEmptySectionInStrictMode() {
		Assert.raises(() -> Parser.parse('[]\n'), IniError);
		Assert.raises(() -> Parser.parse('[		]\nval=yo'), IniError);
	}
}