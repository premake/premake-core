--
-- clang.lua
-- Clang toolset adapter for Premake
-- Copyright (c) 2013 Jess Perkins and the Premake project
--

	local p = premake
	p.tools.clang = {}
	local clang = p.tools.clang
	local gcc = p.tools.gcc
	local config = p.config



--
-- Build a list of flags for the C preprocessor corresponding to the
-- settings in a particular project configuration.
--
-- @param cfg
--    The project configuration.
-- @return
--    An array of C preprocessor flags.
--

	function clang.getcppflags(cfg)

		-- Just pass through to GCC for now
		local flags = gcc.getcppflags(cfg)
		return flags

	end


--
-- Build a list of C compiler flags corresponding to the settings in
-- a particular project configuration. These flags are exclusive
-- of the C++ compiler flags, there is no overlap.
--
-- @param cfg
--    The project configuration.
-- @return
--    An array of C compiler flags.
--

	clang.getassemblyflags = gcc.getassemblyflags

	clang.shared = {
		architecture = gcc.shared.architecture,
		characterset = gcc.shared.characterset,
		fatalwarnings = {
			All = "-Werror"
		},
		flags = gcc.shared.flags,
		floatingpoint = {
			Fast = "-ffast-math",
			Strict = "-ffp-model=strict",
			Precise = "-ffp-model=precise"
		},
		strictaliasing = gcc.shared.strictaliasing,
		openmp = gcc.shared.openmp,
		optimize = gcc.shared.optimize,
		pic = gcc.shared.pic,
		hardenstack = gcc.shared.hardenstack,
		hardenaslr = gcc.shared.hardenaslr,
		vectorextensions = gcc.shared.vectorextensions,
		isaextensions = gcc.shared.isaextensions,
		warnings = gcc.shared.warnings,
		externalwarnings = gcc.shared.externalwarnings,
		symbols = gcc.shared.symbols,
		unsignedchar = gcc.shared.unsignedchar,
		omitframepointer = gcc.shared.omitframepointer,
		compileas = gcc.shared.compileas,
		sanitize = table.merge(gcc.shared.sanitize, {
			Fuzzer = "-fsanitize=fuzzer",
		}),
		structmemberalign = gcc.shared.structmemberalign,
		visibility = gcc.shared.visibility,
		linktimeoptimization = {
			On = "-flto",
			Fast = "-flto=thin",
		},
		profile = gcc.shared.profile,
		useshortenums = gcc.shared.useshortenums,
	}

	clang.shared.runtime = {
		_ = function(cfg)
			if not cfg.runtime and (not cfg.staticruntime or cfg.staticruntime == "Default") then
				return nil
			end

			local runtime = cfg.runtime or iif(config.isDebugBuild(cfg), "Debug", "Release")
			return clang.shared.runtime[runtime](cfg)
		end,

		Debug = function(cfg)
			if cfg.system ~= premake.WINDOWS then
				return nil
			end

			if cfg.staticruntime == "On" then
				return "-fms-runtime-lib=static_dbg"
			end

			return "-fms-runtime-lib=dll_dbg"
		end,

		Release = function(cfg)
			if cfg.system ~= premake.WINDOWS then
				return nil
			end

			if cfg.staticruntime == "On" then
				return "-fms-runtime-lib=static"
			end

			return "-fms-runtime-lib=dll"
		end,
	}

	clang.cflags = table.merge(gcc.cflags, {
	})

	function clang.getcflags(cfg)
		local shared = config.mapFlags(cfg, clang.shared)
		local cflags = config.mapFlags(cfg, clang.cflags)

		local flags = table.join(shared, cflags)
		flags = table.join(flags, clang.getwarnings(cfg), clang.getsystemversionflags(cfg))

		return flags
	end

	function clang.getwarnings(cfg)
		return gcc.getwarnings(cfg)
	end

--
-- Returns system version related build flags
--

	function clang.getsystemversionflags(cfg)
		local flags = {}

		if cfg.system == p.MACOSX or cfg.system == p.IOS or cfg.system == p.TVOS then
			local minVersion = p.project.systemversion(cfg)
			if minVersion ~= nil then
				local name = "macosx"
				if cfg.system == p.IOS then
					name = "iphoneos"
				elseif cfg.system == p.TVOS then
					name = "appletvos"
				end
				table.insert (flags, "-m" .. name .. "-version-min=" .. p.project.systemversion(cfg))
			end
		end

		return flags
	end

--
-- Build a list of C++ compiler flags corresponding to the settings
-- in a particular project configuration. These flags are exclusive
-- of the C compiler flags, there is no overlap.
--
-- @param cfg
--    The project configuration.
-- @return
--    An array of C++ compiler flags.
--

	clang.cxxflags = table.merge(gcc.cxxflags, {
		stltombstones = function(cfg)
			local prjcfg, filecfg = config.normalize(cfg)
			if prjcfg.system == p.WINDOWS and not prjcfg.stl then
				local inherited = prjcfg.stltombstones
				local overrides = filecfg and (inherited == p.ON or inherited == p.OFF) and filecfg.stltombstones ~= inherited
				local undefine = iif(overrides, { "-U_MSVC_STL_DESTRUCTOR_TOMBSTONES" }, {})
				return {
					Default = undefine,
					Off = table.join(undefine, "-D_MSVC_STL_DESTRUCTOR_TOMBSTONES=0"),
					On = table.join(undefine, "-D_MSVC_STL_DESTRUCTOR_TOMBSTONES=1"),
				}
			end
		end,
	})

	function clang.getcxxflags(cfg)
		local shared = config.mapFlags(cfg, clang.shared)
		local cxxflags = config.mapFlags(cfg, clang.cxxflags)
		local flags = table.join(shared, cxxflags)
		flags = table.join(flags, clang.getwarnings(cfg), clang.getsystemversionflags(cfg))
		return flags
	end


--
-- Returns a list of defined preprocessor symbols, decorated for
-- the compiler command line.
--
-- @param defines
--    An array of preprocessor symbols to define; as an array of
--    string values.
-- @return
--    An array of symbols with the appropriate flag decorations.
--

	function clang.getdefines(defines, cfg)

		-- Just pass through to GCC for now
		local flags = gcc.getdefines(defines, cfg)
		return flags

	end

	function clang.getundefines(undefines)

		-- Just pass through to GCC for now
		local flags = gcc.getundefines(undefines)
		return flags

	end



--
-- Returns a list of forced include files, decorated for the compiler
-- command line.
--
-- @param cfg
--    The project configuration.
-- @return
--    An array of force include files with the appropriate flags.
--

	function clang.getforceincludes(cfg)

		-- Just pass through to GCC for now
		local flags = gcc.getforceincludes(cfg)
		return flags

	end


--
-- Returns the proper precompiled header file for the given configuration.
-- For GCC-like toolsets, this is the header file path with .gch appended.
--
-- @param cfg
--    The project configuration.
-- @return
--    The path to the precompiled header file, relative to the project.
--

	function clang.getpch(cfg)

		-- Clang uses the same PCH handling as GCC
		return gcc.getpch(cfg)

	end


--
-- Returns a list of include file search directories, decorated for
-- the compiler command line.
--
-- @param cfg
--    The project configuration.
-- @param dirs
--    An array of include file search directories; as an array of
--    string values.
-- @param extdirs
--    An array of include file search directories for external includes;
--    as an array of string values.
-- @param frameworkdirs
--    An array of file search directories for the framework includes;
--    as an array of string vlaues
-- @param includedirsafter
--    An array of include file search directories for includes after system;
--    as an array of string values.
-- @return
--    An array of symbols with the appropriate flag decorations.
--

	function clang.getstructuredincludedirs(cfg, dirs, extdirs, frameworkdirs, includedirsafter)

		-- Just pass through to GCC for now
		local flags = gcc.getstructuredincludedirs(cfg, dirs, extdirs, frameworkdirs, includedirsafter)
		return flags

	end

	clang.getincludedirs = gcc.getincludedirs
	clang.getstructuredimplicitincludedirs = gcc.getstructuredimplicitincludedirs

	clang.getrunpathdirs = gcc.getrunpathdirs
	clang.getsections = gcc.getsections

--
-- get the right output flag.
--
	function clang.getsharedlibarg(cfg)
		return gcc.getsharedlibarg(cfg)
	end

--
-- Build a list of linker flags corresponding to the settings in
-- a particular project configuration.
--
-- @param cfg
--    The project configuration.
-- @return
--    An array of linker flags.
--

	clang.ldflags = {
		architecture = table.merge(gcc.ldflags.architecture, {
			WASM32 = "-m32",
			WASM64 = "-m64",
		}),
		characterset = gcc.ldflags.characterset,
		linkerfatalwarnings = {
			All = "-Wl,--fatal-warnings",
		},
		linktimeoptimization = clang.shared.linktimeoptimization,
		hardenaslr = function(cfg)
			local prjcfg = config.normalize(cfg)
			if prjcfg.system == p.WINDOWS then
				if prjcfg.kind ~= p.STATICLIB then
					return {
						On = "-Xlinker /DYNAMICBASE",
						Off = "-Xlinker /DYNAMICBASE:NO",
					}
				end
				return nil
			end
			return gcc.ldflags.hardenaslr(cfg)
		end,
		kind = {
			SharedLib = function(cfg)
				local r = { clang.getsharedlibarg(cfg) }
				if cfg.system == "windows" then
					if cfg.useimportlib ~= p.OFF then
						table.insert(r, '-Xlinker /IMPLIB:"' .. cfg.linktarget.relpath .. '"')
					else
						table.insert(r, '-Xlinker /NOIMPLIB')
					end
				elseif cfg.system == p.LINUX or table.contains(os.getSystemTags(cfg.system), "bsd") then
					table.insert(r, '-Wl,-soname=' .. p.quoted(cfg.linktarget.name))
				elseif table.contains(os.getSystemTags(cfg.system), "solaris") then
					table.insert(r, '-Wl,-h,' .. p.quoted(cfg.linktarget.name))
				elseif table.contains(os.getSystemTags(cfg.system), "darwin") then
					table.insert(r, '-Wl,-install_name,' .. p.quoted('@rpath/' .. cfg.linktarget.name))
				end
				return r
			end,
			WindowedApp = function(cfg)
				if cfg.system == p.WINDOWS then return "-mwindows" end
			end,
		},
		linker = gcc.ldflags.linker,
		mapfile = gcc.ldflags.mapfile,
		profile = gcc.ldflags.profile,
		openmp = gcc.ldflags.openmp,
		sanitize = table.merge(gcc.ldflags.sanitize, {
			Fuzzer = "-fsanitize=fuzzer",
		}),
		stl = gcc.ldflags.stl,
		system = {
			wii = "$(MACHDEP)",
		}
	}

	-- Clang on windows will link against the static runtime by default, so we need to explicitly tell it not to.
	clang.ldflags.runtime = {
		_ = function(cfg)
			if not cfg.runtime and (not cfg.staticruntime or cfg.staticruntime == "Default") then
				return nil
			end

			local runtime = cfg.runtime or iif(config.isDebugBuild(cfg), "Debug", "Release")
			return clang.ldflags.runtime[runtime](cfg)
		end,

		Debug = function(cfg)
			if cfg.system ~= premake.WINDOWS then
				return nil
			end

			if cfg.staticruntime == "On" then
				return "-Xlinker /NODEFAULTLIB:libcmt -fms-runtime-lib=static_dbg"
			end

			return "-Xlinker /NODEFAULTLIB:libcmt -fms-runtime-lib=dll_dbg"
		end,

		Release = function(cfg)
			if cfg.system ~= premake.WINDOWS then
				return nil
			end

			if cfg.staticruntime == "On" then
				return "-fms-runtime-lib=static"
			end

			return "-Xlinker /NODEFAULTLIB:libcmt -fms-runtime-lib=dll"
		end,
	}

	clang.wholearchive = gcc.wholearchive

	function clang.getldflags(cfg)
		local flags = config.mapFlags(cfg, clang.ldflags)

		flags = table.join(flags, gcc.wholearchive(cfg))

		return flags
	end



--
-- Build a list of additional library directories for a particular
-- project configuration, decorated for the tool command line.
--
-- @param cfg
--    The project configuration.
-- @return
--    An array of decorated additional library directories.
--

	function clang.getLibraryDirectories(cfg)

		-- Just pass through to GCC for now
		local flags = gcc.getLibraryDirectories(cfg)
		return flags

	end


--
-- Build a list of libraries to be linked for a particular project
-- configuration, decorated for the linker command line.
--
-- @param cfg
--    The project configuration.
-- @param systemOnly
--    Boolean flag indicating whether to link only system libraries,
--    or system libraries and sibling projects as well.
-- @return
--    A list of libraries to link, decorated for the linker.
--

	function clang.getlinks(cfg, systemonly, nogroups)
		return gcc.getlinks(cfg, systemonly, nogroups)
	end


--
-- Return a list of makefile-specific configuration rules. This will
-- be going away when I get a chance to overhaul these adapters.
--
-- @param cfg
--    The project configuration.
-- @return
--    A list of additional makefile rules.
--

	function clang.getmakesettings(cfg)

		-- Just pass through to GCC for now
		local flags = gcc.getmakesettings(cfg)
		return flags

	end


--
-- Retrieves the executable command name for a tool, based on the
-- provided configuration and the operating environment. I will
-- be moving these into global configuration blocks when I get
-- the chance.
--
-- @param cfg
--    The configuration to query.
-- @param tool
--    The tool to fetch, one of "cc" for the C compiler, "cxx" for
--    the C++ compiler, or "ar" for the static linker.
-- @return
--    The executable command name for a tool, or nil if the system's
--    default value should be used.
--

	clang.tools = {
		cc = "clang",
		cxx = "clang++",
		ar = function(cfg) return iif(cfg.system == p.WINDOWS or cfg.linktimeoptimization == "On" or cfg.linktimeoptimization == "Fast", "llvm-ar", "ar") end,
		rc = "windres"
	}

	function clang.gettoolname(cfg, tool)
		local toolset, version = p.tools.canonical(cfg.toolset or p.CLANG)
		-- Apple toolchains expose their LTO-capable archiver as "ar", without Clang-style version suffixes, nor "llvm-ar".
		if tool == "ar" and (cfg.system == p.MACOSX or cfg.system == p.IOS or cfg.system == p.TVOS) then
			return "ar"
		end
		local value = clang.tools[tool]
		if type(value) == "function" then
			value = value(cfg)
		end
		if toolset == p.tools.clang and version ~= nil then
			value = value .. "-" .. version
		end
		return value
	end

	function clang.gettooloutputext(tool)
		return gcc.gettooloutputext(tool)
	end

	function clang.gettoolflags(cfg, tool, input, output, depfile)
		return gcc.gettoolflags(cfg, tool, input, output, depfile)
	end

	function clang.getlinkcommand(cfg, linker, output, objects, resources, ldflags, libs)
		return gcc.getlinkcommand(cfg, linker, output, objects, resources, ldflags, libs)
	end
