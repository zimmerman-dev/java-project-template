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

Short description of what this project does.

- **Package:** \`$pkg_dot\`
- **Source folder:** \`src/$pkg_path/\`
- **Template:** Initialized from \`java-project-template\`

For compiling, running, external JARs, and Javadoc instructions, see [BUILDING.md](BUILDING.md).
README_EOF

cat > BUILDING.md <<BUILDING_EOF
# Building and Running $project_name

This project compiles directly with \`javac\` and runs with \`java\`. No Maven or Gradle setup is required.

## 1. First-Time Smoke Test

Right after running \`setup.sh\`, a temporary \`Main.java\` file is ready inside \`src/$pkg_path/\`.

1. Compile and run it to confirm everything works:

\`\`\`sh
./compile.sh
./run.sh Main
\`\`\`

2. Delete both the temporary source file and its compiled bytecode before adding your real classes:

\`\`\`sh
rm -f src/$pkg_path/Main.java
rm -f classes/$pkg_path/Main.class
\`\`\`

Removing the \`.class\` file matters because \`./run.sh\` executes bytecode from \`classes/\`, not the \`.java\` file.

## 2. Compiling

Compile all \`.java\` files in \`src/$pkg_path/\`:

\`\`\`sh
./compile.sh
\`\`\`

Any \`.jar\` files you drop into \`lib/\` are picked up automatically on the classpath (\`classes:lib/*\`).

## 3. Running a Class

Pass the class name by itself—leave off both the \`$pkg_dot.\` package prefix and the \`.java\` extension:

\`\`\`sh
./run.sh ClassName
\`\`\`

If your \`main\` method accepts command-line arguments, add them after the class name:

\`\`\`sh
./run.sh ClassName arg1 arg2
\`\`\`

## 4. Where Compiled Files Go

Compiled \`.class\` files are placed under \`classes/$pkg_path/\`, mirroring \`src/$pkg_path/\`.

Git ignores \`classes/\`, so build output stays out of your commits.

## 5. Generating Javadoc

Build HTML API documentation for \`$pkg_dot\` into \`docs/\`:

\`\`\`sh
javadoc -d docs -classpath "classes:lib/*" -sourcepath src $pkg_dot
\`\`\`

Git ignores \`docs/\` as well, so generated HTML files stay local unless you choose to publish them.
BUILDING_EOF

chmod +x compile.sh run.sh
rm -- "$0"
