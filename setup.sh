#!/bin/sh
set -eu

if [ "$#" -ge 1 ]; then
    raw="$1"
    shift
else
    printf "Package (e.g. dev.handle.project): "
    IFS= read -r raw
fi

# Normalize slashes/dots and strip optional leading src/, trailing /, or spaces
pkg_path=$(printf '%s\n' "$raw" | tr -d ' \t\r' | sed 's#^src/##; s#/*$##; s#\.#/#g; s#//*#/#g')

case "$pkg_path" in
    ""|*..*|/*)
        echo "Error: invalid package path '$raw'." >&2
        exit 1
        ;;
esac

pkg_dot=$(printf '%s\n' "$pkg_path" | tr '/' '.')
project_name=$(basename "$PWD")

mkdir -p "src/$pkg_path" classes lib

# Create any extra directories passed after the package name
for dir in "$@"; do
    clean_dir=$(printf '%s\n' "$dir" | tr -d '\r' | sed 's#^/*##; s#/*$##')
    case "$clean_dir" in
        ""|*..*|"src"|"classes"|"lib")
            continue
            ;;
        *)
            mkdir -p "$clean_dir"
            ;;
    esac
done

cat > compile.sh <<COMPILE_EOF
#!/bin/sh
set -eu
javac -classpath "classes:lib/*" -d classes src/$pkg_path/*.java
COMPILE_EOF

cat > run.sh <<RUN_EOF
#!/bin/sh
set -eu
if [ "\$#" -lt 1 ]; then
    echo "Usage: ./run.sh <ClassName> [args...]" >&2
    exit 1
fi
class_name="\$1"
shift
java -classpath "classes:lib/*" "$pkg_dot.\$class_name" "\$@"
RUN_EOF

if [ ! -f "src/$pkg_path/Main.java" ]; then
    cat > "src/$pkg_path/Main.java" <<MAIN_EOF
package $pkg_dot;

public class Main {
    public static void main(String[] args) {
        System.out.println("Hello from $pkg_dot");
    }
}
MAIN_EOF
fi

cat > README.md <<README_EOF
# $project_name

Initialized from the \`java-project-template\` repository for package \`$pkg_dot\` (\`src/$pkg_path/\`).

## Build and Run

Compile all Java source files in \`src/$pkg_path/\` (external JARs placed in \`lib/\` are included automatically):

\`\`\`sh
./compile.sh
\`\`\`

Run any compiled class in \`$pkg_dot\` by passing its simple class name (without \`.java\` or the package prefix):

\`\`\`sh
./run.sh <ClassName> [args...]
\`\`\`

To verify the initial setup, run \`./compile.sh && ./run.sh Main\`, then remove the throwaway starter files when you add your own classes:

\`\`\`sh
rm -f src/$pkg_path/Main.java classes/$pkg_path/Main.class
\`\`\`

## Classes

Compiled \`.class\` bytecode is written to \`classes/\` mirroring the package folder structure (\`classes/$pkg_path/\`). The \`classes/\` directory is ignored by Git so build output stays out of commits.

## Javadoc

Generate HTML API documentation for \`$pkg_dot\` into \`docs/\`:

\`\`\`sh
javadoc -d docs -classpath "classes:lib/*" -sourcepath src $pkg_dot
\`\`\`
README_EOF

chmod +x compile.sh run.sh
rm -- "$0"
