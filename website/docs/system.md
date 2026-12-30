Specifies the target operating system.

```lua
system ("value")
```

If no system is specified, Premake will identify and target the current operating system. This can be overridden with the `--os` command line argument, providing one of the system identifiers below.

### Parameters ###

`value` is one of:

| Value | Description |
|-------|-------------|
| aix | IBM AIX |
| android | Android Platform |
| bsd | BSD Variants |
| cygwin | CYGWIN |
| emscripten | Emscripten targets |
| haiku | Haiku OS |
| hurd | GNU Hurd |
| ios | Apple iOS |
| linux | Linux Variants |
| macosx | Apple MacOSX |
| solaris | Oracle Solaris |
| tvos | Apple TVos |
| uwp | Universal Windows Platform |
| wii | Nintendo Wii |
| windows | Microsoft Windows |

To note: `emscripten` at the moment is only supported for the `gmake` and `gmakelegacy` actions.

### Applies To ###

Project configurations.

### Availability ###

Premake 5.0.0-alpha1 or later.

### Examples ###

Set the target OS explicitly when the project always builds for the same
operating system, regardless of the machine generating the project files.
For example, this project targets Windows:

```lua
workspace "MyWorkspace"
   configurations { "Debug", "Release" }

project "MyApp"
   kind "ConsoleApp"
   language "C"
   files { "main.c" }
   system "windows"
```

This selects Windows as the target; building the generated project still
requires a toolchain that can build Windows binaries.

### See Also ###

* [architecture](architecture.md)
* [_OS](globals/premake_OS.md)
