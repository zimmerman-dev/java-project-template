cat > setup.sh <<'EOF'
#!/bin/sh
set -eu

if [ "$#" -ge 1 ]; then
    raw="$1"
else
    printf "Package or path under src/ (e.g. com/example/app or com.example.app): "
    IFS= read -r raw
fi

# Accept dotted package names or slash paths, and strip optional leading src/ or trailing /
pkg_path=$(printf '%s\n' "$raw" | sed 's#^src/##; s#/*$##; s#\.#/#g')

if [ -z "$pkg_path" ]; then
    echo "Error: package path cannot be empty." >&2
    exit 1
fi

pkg_dot=$(printf '%s\n' "$pkg_path" | tr '/' '.')

mkdir -p "src/$pkg_path" classes

cat > compile.sh <<COMPILE_EOF
#!/bin/sh
javac -classpath classes -d classes src/$pkg_path/*.java
COMPILE_EOF

cat > run.sh <<RUN_EOF
#!/bin/sh
java -classpath classes $pkg_dot.\$1
RUN_EOF

chmod +x compile.sh run.sh
rm -- "$0"
EOF
