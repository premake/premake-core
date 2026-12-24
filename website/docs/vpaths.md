Places files into groups or "virtual paths", rather than the default behavior of mirroring the filesystem in IDE-based projects. So you could, for instance, put all header files in a group called "Headers", no matter where they appeared in the source tree.

```lua
vpaths { ["group"] = "pattern(s)" }
```

Premake uses the first matching rule. Inherited workspace rules are tried before rules added by a project, and separate calls to `vpaths` are tried in order. Lua tables do not maintain any ordering between key-value pairs, however, so overlapping rules supplied as keys in the same table have no guaranteed precedence.

### Parameters ###

A list of key/value pairs, specified with Lua's standard syntax, which map file patterns to the group in which they should appear. See the examples below for a more complete explanation.

### Applies To ###

Project configurations. [Not all exporters currently support](Feature-Matrix.md) per-configuration file lists however.

### Availability ###

Premake 4.4 or later.

### Examples ###

Place all header files into a virtual path called "Headers". Any directory information is removed, so a path such as `src/lua/lua.h` will appear in the IDE as `Headers/lua.h`.

```lua
vpaths { ["Headers"] = "**.h" }
```

You may also specify multiple file patterns using the table syntax.

```lua
vpaths {
   ["Headers"] = { "**.h", "**.hxx", "**.hpp" }
}
```

It is also possible to include the file's path in the virtual group. Using the same example as above, this rule will appear in the IDE as `Headers/src/lua/lua.h`.

```lua
vpaths { ["Headers/*"] = "**.h" }
```

Any directory information explicitly provided in the pattern will be removed from the replacement. This rule will appear in the IDE as `Headers/lua/lua.h`.

```lua
vpaths { ["Headers/*"] = "src/**.h" }
```

You can also use virtual paths to remove extra directories from the IDE. For instance, this rule will cause the previous example to appear as `lua/lua.h`, removing the `src` part of the path from *all* files.

```lua
vpaths { ["*"] = "src" }
```

And of course, you can specify more than one rule at a time.

```lua
vpaths {
   ["Headers"] = "**.h",
   ["Sources/*"] = {"**.c", "**.cpp"},
   ["Docs"] = "**.txt"
}
```

When patterns overlap, use separate calls with the more specific rule first. Relative patterns are resolved from the directory of the script declaring them.

For example, given this directory layout:

```text
premake5.lua
app/
   premake5.lua
   include/some_header.h
   other.h
public/
   public.h
```

The workspace script (`premake5.lua` at the root) includes the project script:

```lua
workspace "Demo"
   configurations { "Debug" }
   include "app"
```

In `app/premake5.lua`:

```lua
project "DemoApp"
   kind "StaticLib"
   language "C++"
   files { "../public/**.h", "**.h" }
   vpaths { ["Public API"] = "../public/**.h" }
   vpaths { ["Specific headers"] = "include/**.h" }
   vpaths { ["Headers"] = "**.h" }
```

Assuming no inherited rule already matches these files, `public/public.h` appears in "Public API", `app/include/some_header.h` in "Specific headers", and `app/other.h` in "Headers". From the root script, the same specific pattern would instead be `app/include/**.h`.

An inherited workspace catch-all can match before these project rules, preventing the specific mappings from taking effect. To give a project-specific mapping priority, place the default mapping in the project after the specific mapping instead of inheriting it from the workspace.
