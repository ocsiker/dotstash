#!/bin/bash

NAME=$1

mkdir -p "$NAME/src" "$NAME/bin"

cat >"$NAME/.project" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<projectDescription>
    <name>$NAME</name>

    <buildSpec>
        <buildCommand>
            <name>org.eclipse.jdt.core.javabuilder</name>
        </buildCommand>
    </buildSpec>

    <natures>
        <nature>org.eclipse.jdt.core.javanature</nature>
    </natures>

</projectDescription>
EOF

cat >"$NAME/.classpath" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<classpath>

    <classpathentry
        kind="src"
        path="src"/>

    <classpathentry
        kind="con"
        path="org.eclipse.jdt.launching.JRE_CONTAINER"/>

    <classpathentry
        kind="output"
        path="bin"/>

</classpath>
EOF
