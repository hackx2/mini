package mini.types;

enum Entry {
	// key-value pair (e.g. key(=/:)value)
	Pair(key:String, val:String, ?delimiter:DelimiterType);
	// (;/#) comment!!!
	Comment(text:String, variant:CommentVariant, isInline:Bool);
	Newline;
}