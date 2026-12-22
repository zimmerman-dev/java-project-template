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

chmod +x compile.sh run.sh
rm -- "$0"
