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
| High        | Enable at least as many warnings as `Default`.         |
| Extra       | Enable at least as many warnings as `High`.            |
| Everything  | Enable at least as many warnings as `Extra`.           |

### Applies To ###

Project configurations.

### Availability ###

Premake 5.0.0-alpha1 or later.

### Examples ###

```lua
warnings "Extra"
```
