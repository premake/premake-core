Specifies specific linker warnings that should be interpreted as errors.

```lua
linkerfatalwarnings { "warnings" }
```

### Parameters ###

`warnings` is a list of warnings to interpret as errors.

Use the MSVC linker warning number to specify an individual warning.

Use the special value `All` to treat all linker warnings as errors.

| Value | Description                         |
|-------|-------------------------------------|
| All   | Treat all linker warnings as errors |

### Applies To ###

Project configurations.

### Availability ###

Premake 5.0.0-beta4 or later. Specifying individual linker warning numbers requires Visual Studio 2022 or later.

### Examples ###

Treat all linker warnings as errors:

```lua
linkerfatalwarnings { "All" }
```

Treat linker warning LNK4044 as an error:

```lua
filter { "toolset:msc*" }
	linkerfatalwarnings { "4044" } -- unrecognized option 'option'; ignored

filter {}
```

### See Also ###

* [fatalwarnings](fatalwarnings.md) for compiler warnings.
