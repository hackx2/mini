package mini;

#if sys
import sys.io.File;
import sys.FileSystem;
#end

import mini.parsing.Parser;
import mini.types.ConfigFlags;
import haxe.extern.EitherType;

using StringTools;

@:nullSafety(Strict)
class Ini extends Section {
	public var sections:Array<Section> = [];

	public function new() super(null);

	/** Returns the section with the given `name` **/
	public function section(name:String):Null<Section> {
		for (i in sections) if (i.name == name) return i;
		return null;
	}

	/** Add a section with the `name` **/
	public function addSection(name:String):Section {
		final exists = section(name);
		if(exists != null) return exists;

		final s = new Section(name);
		sections.push(s);
		return s;
	}

	/** Remove a section using `name` **/
	public function removeSection(name:String):Bool {
		final s = section(name);
		return s != null && sections.remove(s);
	}

	/** Check if a section exists **/
	public function hasSection(name:String):Bool {
		return section(name) != null;
	}

	// Parsing and printing...

	override public function toString():String return Printer.print(this);

	public static function parse(text:String, ?flags:ConfigFlags, ?onError:Null<IniError->Void>) {
		return Parser.parse(text, flags, onError);
	}

	public static function stringify(ini:Ini, quoteStrings:Bool = false, ?flags:ConfigFlags):String {
		return Printer.print(ini, quoteStrings,flags);
	}

	#if sys
	// Sys stuff
	public static function load(path:String, ?flags:ConfigFlags, ?onError:Null<IniError->Void>):Null<Ini> {
		if(!FileSystem.exists(path)) return null;

		final content = File.getContent(path);
		return Ini.parse(content, flags, onError);
	}

	public static function save(path:String, ini:Ini, quoteStrings:Bool = false, ?flags:ConfigFlags):Void {
		final content = Ini.stringify(ini, quoteStrings, flags);
		File.saveContent(path, content);
	}
	#end
}
