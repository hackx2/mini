package cases;

import mini.parsing.Parser;
import mini.IniError;
import mini.Ini;
import utest.Assert;
import mini.types.ConfigFlags;
import utest.Test;

class PrinterTest extends Test {
	@:ignore
	function assertRoundTrip(value:String, flags:ConfigFlags) {
		final ini = new Ini();
		ini.set("val", value);

		final out = Ini.stringify(ini, false, flags);
		// trace(out);
		Assert.equals(value, Ini.parse(out, flags).get("val"), 'flags $flags ~ $out');
	}

	static final TEST_VALS = ["a\nb", " a'\\b ", "a\r\n\"b'\\"];

	function testRoundTripWithEscapesAllowed() {
		for (value in TEST_VALS) {
			assertRoundTrip(value, ConfigFlags.DEFAULT);
			assertRoundTrip(value, STRICT);// no multiline strs
		}
	}

	function testRoundTripRaw() {
		for (val in TEST_VALS) {
			assertRoundTrip(val, ConfigFlags.DEFAULT | RAW_VALUES);
		}

		assertRoundTrip(" a'\\b ", ConfigFlags.STRICT | RAW_VALUES);
	}

	function testRawWithoutMultilineThrows() {
		final ini = new Ini();
		ini.set("val", "a\nb");
		Assert.raises(() -> Ini.stringify(ini, false, ConfigFlags.STRICT | RAW_VALUES), IniError);
	}

	function testNoTriQuotesWithoutMultiline() {
		final ini = new Ini(); ini.set("val", "a\nb");
		Assert.equals('val="a\\nb"', Ini.stringify(ini, false, STRICT));
	}
}
