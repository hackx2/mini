package;

// Both Linux and Windows open executable files differently, so for the CPP target
// having some kind of class (such as this) that correctly opens the compiled executable
// is necessary for our workflows to work, like, y'know, workflows. ^w0
function main() {
    final exe:String = Sys.systemName() == "Windows" ? "export\\cpp\\Suite.exe" : "./export/cpp/Suite";
    Sys.exit(Sys.command(exe));
}