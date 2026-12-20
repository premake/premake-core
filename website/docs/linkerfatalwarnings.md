Specifies specific linker warnings that should be interpreted as errors.

```lua
linkerfatalwarnings { "warnings" }
```

### Parameters ###

`warnings` is a list of warnings to interpret as errors.

To make a specific linker warning an error in Visual Studio 2022 or later, use its MSVC linker warning number.

Use the special value `All` to treat all linker warnings as errors.

| Value | Description                         |
|-------|-------------------------------------|
| All   | Treat all linker warnings as errors |

### Applies To ###

Project configurations.

### Availability ###

Premake 5.0.0-beta4 or later.

### Examples ###

Treat all linker warnings as errors:

```lua
linkerfatalwarnings { "All" }
```

Treat linker warning LNK4044 as an error in Visual Studio 2022 or later:

```lua
filter { "toolset:msc*" }
	linkerfatalwarnings { "4044" } -- unrecognized option 'option'; ignored

filter {}
```

### See Also ###

* [fatalwarnings](fatalwarnings.md) for compiler warnings.
