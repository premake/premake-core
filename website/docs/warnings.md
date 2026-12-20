Controls the level of warnings that are shown by the compiler.

```lua
warnings ("value")
```

If no value is set for a configuration, the toolset's default warning level will be used.

### Parameters ###

`value` specifies the desired level of warning:

| Value       | Description                                            |
|-------------|--------------------------------------------------------|
| Off         | Do not show any warning messages.                      |
| Default     | Use the toolset's default warning level.               |
| Extra       | Enable extra warnings (MSVC: `/W4`).                   |
| High        | Enable a high warning level (MSVC: `/W4`).             |
| Everything  | Enable all warnings where supported (MSVC: `/Wall`).   |

### Applies To ###

Project configurations.

### Availability ###

Premake 5.0.0-alpha1 or later.

### Examples ###

```lua
warnings "Extra"
```
