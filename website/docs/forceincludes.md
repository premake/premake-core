Applies one or more "forced include" files to the project; these includes behave as it they had been injected into the first line of each source file in the project.

```lua
forceincludes  { "files" }
```

### Parameters ###

`files` specifies a list of files to be force included. Paths should be specified relative to the currently running script file. A bare filename such as `config.h` is looked up on the compiler's include search path.

### Applies To ###

Project configurations.

### Availability ###

Premake 5.0.0-alpha1 or later.

### Examples ###

```lua
forceincludes { "stdafx.h" }
```

Force-include `include/config.h`:

```lua
includedirs { "include" }
forceincludes { "config.h" }
```
