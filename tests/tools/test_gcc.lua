--
-- tests/test_gcc.lua
-- Automated test suite for the GCC toolset interface.
-- Copyright (c) 2009-2013 Jess Perkins and the Premake project
--

	local p = premake
	local suite = test.declare("tools_gcc")

	local gcc = p.tools.gcc


--
-- Setup/teardown
--

	local wks, prj, cfg

	function suite.setup()
		wks, prj = test.createWorkspace()
		system "Linux"
	end

	local function prepare()
		cfg = test.getconfig(prj, "Debug")
	end


--
-- Check the selection of tools based on the target system.
--

	function suite.tools_onDefaults()
		prepare()
		test.isequal("gcc", gcc.gettoolname(cfg, "cc"))
		test.isequal("g++", gcc.gettoolname(cfg, "cxx"))
		test.isequal("ar", gcc.gettoolname(cfg, "ar"))
		test.isequal("windres", gcc.gettoolname(cfg, "rc"))
	end

	function suite.tools_withGcc()
		toolset "gcc"
		prepare()
		test.isequal("gcc", gcc.gettoolname(cfg, "cc"))
		test.isequal("g++", gcc.gettoolname(cfg, "cxx"))
		test.isequal("ar", gcc.gettoolname(cfg, "ar"))
		test.isequal("windres", gcc.gettoolname(cfg, "rc"))
	end

	function suite.tools_onMacOS()
		system "MacOSX"
		prepare()
		test.isequal("gcc-ar", gcc.gettoolname(cfg, "ar"))
	end

	function suite.tools_withPrefix()
		gccprefix "test-prefix-"
		prepare()
		test.isequal("test-prefix-gcc", gcc.gettoolname(cfg, "cc"))
		test.isequal("test-prefix-g++", gcc.gettoolname(cfg, "cxx"))
		test.isequal("test-prefix-ar", gcc.gettoolname(cfg, "ar"))
		test.isequal("test-prefix-windres", gcc.gettoolname(cfg, "rc"))
	end

	function suite.tools_forVersion()
		toolset "gcc-16"
		prepare()
		test.isequal("gcc-16", gcc.gettoolname(cfg, "cc"))
		test.isequal("g++-16", gcc.gettoolname(cfg, "cxx"))
		test.isequal("ar-16", gcc.gettoolname(cfg, "ar"))
		test.isequal("windres-16", gcc.gettoolname(cfg, "rc"))
	end

	function suite.tools_forVersion_onMacOS()
		system "MacOSX"
		toolset "gcc-16"
		prepare()
		test.isequal("gcc-ar-16", gcc.gettoolname(cfg, "ar"))
	end

--
-- By default, the -MMD -MP are used to generate dependencies.
--

	function suite.cppflags_defaultWithMD()
		prepare()
		test.contains({"-MD", "-MP"}, gcc.getcppflags(cfg))
	end


--
-- Haiku OS doesn't support the -MP flag yet (that's weird, isn't it?)
--

	function suite.cppflagsExcludeMP_onHaiku()
		system "Haiku"
		prepare()
		test.excludes({ "-MP" }, gcc.getcppflags(cfg))
	end


--
-- Check the translation of CFLAGS.
--

	function suite.cflags_onNoWarnings()
		warnings "Off"
		prepare()
		test.contains({ "-w" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onDefaultWarnings()
		warnings "Default"
		prepare()
		test.excludes({ "-w", "-Wall", "-Wextra", "-Weverything" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onHighWarnings()
		warnings "High"
		prepare()
		test.contains({ "-Wall" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onExtraWarnings()
		warnings "Extra"
		prepare()
		test.contains({ "-Wall", "-Wextra" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onEverythingWarnings()
		warnings "Everything"
		prepare()
		test.contains({ "-Weverything" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onFatalWarningsViaAPI()
		fatalwarnings { "All" }
		prepare()
		test.contains({ "-Werror" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onSpecificWarnings()
		enablewarnings { "enable" }
		disablewarnings { "disable" }
		fatalwarnings { "fatal" }
		prepare()
		test.contains({ "-Wenable", "-Wno-disable", "-Werror=fatal" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onNoExternalWarnings()
		externalwarnings "Off"
		prepare()
		test.excludes({ "-Wsystem-headers" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onDefaultExternalWarnings()
		externalwarnings "Default"
		prepare()
		test.contains({ "-Wsystem-headers" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onHighExternalWarnings()
		externalwarnings "High"
		prepare()
		test.contains({ "-Wsystem-headers" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onExtraExternalWarnings()
		externalwarnings "Extra"
		prepare()
		test.contains({ "-Wsystem-headers" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onEverythingExternalWarnings()
		externalwarnings "Everything"
		prepare()
		test.contains({ "-Wsystem-headers" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onFloastFast()
		floatingpoint "Fast"
		prepare()
		test.contains({ "-ffast-math" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onFloastStrict()
		floatingpoint "Strict"
		prepare()
		test.contains({ "-ffloat-store" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onStructmemberalign1()
		structmemberalign(1)
		prepare()
		test.contains({ "-fpack-struct=1" }, gcc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign2()
		structmemberalign(2)
		prepare()
		test.contains({ "-fpack-struct=2" }, gcc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign4()
		structmemberalign(4)
		prepare()
		test.contains({ "-fpack-struct=4" }, gcc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign8()
		structmemberalign(8)
		prepare()
		test.contains({ "-fpack-struct=8" }, gcc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign16()
		structmemberalign(16)
		prepare()
		test.contains({ "-fpack-struct=16" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onSSE()
		vectorextensions "SSE"
		prepare()
		test.contains({ "-msse" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onSSE2()
		vectorextensions "SSE2"
		prepare()
		test.contains({ "-msse2" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onSSE4_2()
		vectorextensions "SSE4.2"
		prepare()
		test.contains({ "-msse4.2" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onAVX()
		vectorextensions "AVX"
		prepare()
		test.contains({ "-mavx" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onAVX2()
		vectorextensions "AVX2"
		prepare()
		test.contains({ "-mavx2" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onAVX512()
		vectorextensions "AVX512"
		prepare()
		test.contains({ "-mavx512f" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onMOVBE()
		isaextensions "MOVBE"
		prepare()
		test.contains({ "-mmovbe" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onPOPCNT()
		isaextensions "POPCNT"
		prepare()
		test.contains({ "-mpopcnt" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onPCLMUL()
		isaextensions "PCLMUL"
		prepare()
		test.contains({ "-mpclmul" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onLZCNT()
		isaextensions "LZCNT"
		prepare()
		test.contains({ "-mlzcnt" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onBMI()
		isaextensions "BMI"
		prepare()
		test.contains({ "-mbmi" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onBMI2()
		isaextensions "BMI2"
		prepare()
		test.contains({ "-mbmi2" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onF16C()
		isaextensions "F16C"
		prepare()
		test.contains({ "-mf16c" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onAES()
		isaextensions "AES"
		prepare()
		test.contains({ "-maes" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onFMA()
		isaextensions "FMA"
		prepare()
		test.contains({ "-mfma" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onFMA4()
		isaextensions "FMA4"
		prepare()
		test.contains({ "-mfma4" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onRDRND()
		isaextensions "RDRND"
		prepare()
		test.contains({ "-mrdrnd" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onMultipleISA()
		isaextensions {
			"RDRND",
			"FMA4"
		}
		prepare()
		test.contains({ "-mrdrnd", "-mfma4" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onAdditionalISA()
		isaextensions "RDRND"
		isaextensions "FMA4"
		prepare()
		test.contains({ "-mrdrnd", "-mfma4" }, gcc.getcflags(cfg))
	end

--
-- Check the defines and undefines.
--

	function suite.defines()
		defines "DEF"
		prepare()
		p.escaper(p.quote)
		test.contains({ '-D"DEF"' }, gcc.getdefines(cfg.defines, cfg))
		p.escaper()
		test.contains({ '-DDEF' }, gcc.getdefines(cfg.defines, cfg))
	end

	function suite.definesVar()
		defines "DEF=42"
		prepare()
		p.escaper(p.quote)
		test.contains({ '-D"DEF=42"' }, gcc.getdefines(cfg.defines, cfg))
		p.escaper()
		test.contains({ '-DDEF=42' }, gcc.getdefines(cfg.defines, cfg))
	end

	function suite.definesStringVar()
		defines 'DEF="Hello world"'
		prepare()
		p.escaper(p.quote)
		test.contains({ '-D"DEF=\\"Hello world\\""' }, gcc.getdefines(cfg.defines, cfg))
		p.escaper()
		test.contains({ '-DDEF="Hello world"' }, gcc.getdefines(cfg.defines, cfg))
	end

	function suite.undefines()
		undefines "UNDEF"
		prepare()
		p.escaper(p.quote)
		test.contains({ '-U"UNDEF"' }, gcc.getundefines(cfg.undefines))
		p.escaper()
		test.contains({ '-UUNDEF' }, gcc.getundefines(cfg.undefines))
	end


--
-- Check the optimization flags.
--

	function suite.cflags_onNoOptimize()
		optimize "Off"
		prepare()
		test.contains({ "-O0" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onOptimize()
		optimize "On"
		prepare()
		test.contains({ "-O2" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeSize()
		optimize "Size"
		prepare()
		test.contains({ "-Os" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeSpeed()
		optimize "Speed"
		prepare()
		test.contains({ "-O3" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeFull()
		optimize "Full"
		prepare()
		test.contains({ "-O3" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeDebug()
		optimize "Debug"
		prepare()
		test.contains({ "-Og" }, gcc.getcflags(cfg))
	end


--
-- Check the translation of symbols.
--

	function suite.cflags_onDefaultSymbols()
		prepare()
		test.excludes({ "-g" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onNoSymbols()
		symbols "Off"
		prepare()
		test.excludes({ "-g" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onSymbols()
		symbols "On"
		prepare()
		test.contains({ "-g" }, gcc.getcflags(cfg))
	end


--
-- Check the translation of CXXFLAGS.
--

	function suite.cxxflags_onNoExceptions()
		exceptionhandling "Off"
		prepare()
		test.contains({ "-fno-exceptions" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onNoBufferSecurityCheck()
		buffersecuritycheck "Off"
		prepare()
		test.contains({ "-fno-stack-protector" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onBufferSecurityCheck()
		buffersecuritycheck "On"
		prepare()
		test.contains({ "-fstack-protector" }, gcc.getcxxflags(cfg))
	end

	local function stackflags(flags)
		local found = {}
		for _, flag in ipairs(flags) do
			if flag:find("stack-protector", 1, true) then
				table.insert(found, flag)
			end
		end
		return found
	end

	-- The legacy alias disables stack protection for C.
	function suite.cflags_onBufferSecurityCheck()
		buffersecuritycheck "Off"
		prepare()
		test.isequal({ "-fno-stack-protector" }, stackflags(gcc.getcflags(cfg)))
	end

	local function checkstack(value, flag)
		hardenstack(value)
		prepare()
		test.isequal({ flag }, stackflags(gcc.getcflags(cfg)))
		test.isequal({ flag }, stackflags(gcc.getcxxflags(cfg)))
	end

	-- Off disables stack protection for C and C++.
	function suite.stackflags_onHardenStackOff()
		checkstack("Off", "-fno-stack-protector")
	end

	-- On selects basic stack protection for C and C++.
	function suite.stackflags_onHardenStackOn()
		checkstack("On", "-fstack-protector")
	end

	-- Strong selects strong stack protection for C and C++.
	function suite.stackflags_onHardenStackStrong()
		checkstack("Strong", "-fstack-protector-strong")
	end

	-- All protects every function in C and C++.
	function suite.stackflags_onHardenStackAll()
		checkstack("All", "-fstack-protector-all")
	end

	-- Default emits no stack protection flags for C or C++.
	function suite.stackflags_onHardenStackDefault()
		hardenstack "Default"
		prepare()
		test.isequal({}, stackflags(gcc.getcflags(cfg)))
		test.isequal({}, stackflags(gcc.getcxxflags(cfg)))
	end


--
-- Helpers for the standard library selection tests.
--

	local function stdlibflags(flags)
		local found = {}
		for _, flag in ipairs(flags) do
			if flag:find("-stdlib=", 1, true) then
				table.insert(found, flag)
			end
		end
		return found
	end

	local function checkstl(value, flag)
		stl(value)
		prepare()
		test.isequal({ flag }, stdlibflags(gcc.getcxxflags(cfg)))
		test.isequal({ flag }, stdlibflags(gcc.getldflags(cfg)))
	end

	local function checkignoredstl(value)
		stl(value)
		prepare()
		test.isequal({}, stdlibflags(gcc.getcxxflags(cfg)))
		test.isequal({}, stdlibflags(gcc.getldflags(cfg)))
	end


--
-- gnu selects libstdc++ for C++ compilation and linking.
--

	function suite.stdlibflags_onStlGnu()
		checkstl("gnu", "-stdlib=libstdc++")
	end


--
-- libc++ selects libc++ for C++ compilation and linking.
--

	function suite.stdlibflags_onStlLibcxx()
		checkstl("libc++", "-stdlib=libc++")
	end


--
-- Unset emits no selector flag.
--

	function suite.stdlibflags_onStlUnset()
		prepare()
		test.isequal({}, stdlibflags(gcc.getcxxflags(cfg)))
		test.isequal({}, stdlibflags(gcc.getldflags(cfg)))
	end


--
-- C compilation receives no selector flag.
--

	function suite.stdlibflags_notInCFlags()
		stl "libc++"
		prepare()
		test.isequal({}, stdlibflags(gcc.getcflags(cfg)))
	end


--
-- C projects link without the selector flag.
--

	function suite.stdlibflags_notInLdFlagsOnCProject()
		language "C"
		stl "libc++"
		prepare()
		test.isequal({}, stdlibflags(gcc.getldflags(cfg)))
	end


--
-- Windows receives the selector flag for C++ compilation and linking.
--

	function suite.stdlibflags_onWindows()
		system "Windows"
		checkstl("libc++", "-stdlib=libc++")
	end


--
-- Android receives no selector flag.
--

	function suite.stdlibflags_onAndroid()
		system "android"
		checkignoredstl("libc++")
	end


--
-- macOS receives no selector flag.
--

	function suite.stdlibflags_onMacOSX()
		system "macosx"
		checkignoredstl("libc++")
	end


--
-- none has no selector flag.
--

	function suite.stdlibflags_onStlNone()
		checkignoredstl("none")
	end


--
-- gabi++ has no selector flag.
--

	function suite.stdlibflags_onStlGabi()
		checkignoredstl("gabi++")
	end


--
-- stlport has no selector flag.
--

	function suite.stdlibflags_onStlStlport()
		checkignoredstl("stlport")
	end


--
-- A file value reads the system from its project.
--

	function suite.stdlibflags_onFileConfig()
		files { "main.cpp" }
		filter "files:main.cpp"
			stl "libc++"
		prepare()
		local node = p.project.getsourcetree(cfg.project).children["main.cpp"]
		local filecfg = p.fileconfig.getconfig(node, cfg)
		test.isequal({ "-stdlib=libc++" }, stdlibflags(gcc.getcxxflags(filecfg)))
	end

	function suite.cxxflags_onSanitizeAddress()
		sanitize { "Address" }
		prepare()
		test.contains({ "-fsanitize=address" }, gcc.getcxxflags(cfg))
		test.contains({ "-fsanitize=address" }, gcc.getcflags(cfg))
		test.contains({ "-fsanitize=address" }, gcc.getldflags(cfg))
	end

	function suite.cxxflags_onSanitizeThread()
		sanitize { "Thread" }
		prepare()
		test.contains({ "-fsanitize=thread" }, gcc.getcxxflags(cfg))
		test.contains({ "-fsanitize=thread" }, gcc.getcflags(cfg))
		test.contains({ "-fsanitize=thread" }, gcc.getldflags(cfg))
	end

	-- UBSan
	function suite.cxxflags_onSanitizeUndefined()
		sanitize { "UndefinedBehavior" }
		prepare()
		test.contains({ "-fsanitize=undefined" }, gcc.getcxxflags(cfg))
		test.contains({ "-fsanitize=undefined" }, gcc.getcflags(cfg))
		test.contains({ "-fsanitize=undefined" }, gcc.getldflags(cfg))
	end

--
-- Check the basic translation of LDFLAGS for a Posix system.
--
	function suite.ldflags_onFatalLinkWarningsAPI()
		linkerfatalwarnings { "All" }
		prepare()
		test.contains({ "-Wl,--fatal-warnings" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onNoSymbols()
		prepare()
		test.contains({ "-s" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onSymbols()
		symbols "On"
		prepare()
		test.excludes("-s", gcc.getldflags(cfg))
	end

	function suite.ldflags_onSharedLib()
		kind "SharedLib"
		prepare()
		test.contains({ "-shared" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onBSDSharedLib()
		system "bsd"
		kind "SharedLib"
		prepare()
		test.contains({ "-shared", "-Wl,-soname=libMyProject.so" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onSolarisSharedLib()
		system "solaris"
		kind "SharedLib"
		prepare()
		test.contains({ "-shared", "-Wl,-h,libMyProject.so" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onWindows_onWholeArchive()
		system "windows"
		links { "MyProject2" }
		wholearchive { "ole32", "MyProject2" }
		project "MyProject2"
		kind "StaticLib"
		system "windows"
		prepare()
		test.isequal({ "-s", "-Wl,--whole-archive", "ole32", "bin/Debug/MyProject2.lib", "-Wl,--no-whole-archive" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onLinux_onWholeArchive()
		system "linux"
		links { "MyProject2" }
		wholearchive { "ole32", "MyProject2" }
		project "MyProject2"
		kind "StaticLib"
		system "linux"
		prepare()
		test.isequal({ "-s", "-Wl,--whole-archive", "ole32", "bin/Debug/libMyProject2.a", "-Wl,--no-whole-archive" }, gcc.getldflags(cfg))
	end
--
-- Check Mac OS X variants on LDFLAGS.
--

	function suite.ldflags_onMacOSXBundle()
		system "MacOSX"
		kind "SharedLib"
		sharedlibtype "OSXBundle"
		prepare()
		test.contains({ "-Wl,-x", "-bundle" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onMacOSXXCTest()
		system "MacOSX"
		kind "SharedLib"
		sharedlibtype "XCTest"
		prepare()
		test.contains({ "-Wl,-x", "-bundle" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onMacOSXFramework()
		system "MacOSX"
		kind "SharedLib"
		sharedlibtype "OSXFramework"
		prepare()
		test.contains({ "-Wl,-x", "-framework" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onMacOSXNoSymbols()
		system "MacOSX"
		prepare()
		test.contains({ "-Wl,-x" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onMacOSXSharedLib()
		system "MacOSX"
		kind "SharedLib"
		prepare()
		test.contains({ "-dynamiclib" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onMacOSX_onWholeArchive()
		system "MacOSX"
		links { "MyProject2" }
		wholearchive { "ole32", "MyProject2" }
		project "MyProject2"
		kind "StaticLib"
		system "MacOSX"
		prepare()
		test.isequal({"-Wl,-x", "-force_load ole32", "-force_load bin/Debug/libMyProject2.a" }, gcc.getldflags(cfg))
	end

--
-- Check Mac OS X deployment target flags
--

	function suite.cflags_macosx_systemversion()
		system "MacOSX"
		systemversion "10.9"
		prepare()
		test.contains({ "-mmacosx-version-min=10.9" }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_macosx_systemversion()
		system "MacOSX"
		systemversion "10.9:10.15"
		prepare()
		test.contains({ "-mmacosx-version-min=10.9" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_macosx_systemversion_unspecified()
		system "MacOSX"
		prepare()
		test.excludes({ "-mmacosx-version-min=10.9" }, gcc.getcxxflags(cfg))
	end


--
-- Check Windows variants on LDFLAGS.
--

	function suite.ldflags_onWindowsharedLib()
		system "Windows"
		kind "SharedLib"
		prepare()
		test.contains({ "-shared", '-Wl,--out-implib="bin/Debug/MyProject.lib"' }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onWindowsApp()
		system "Windows"
		kind "WindowedApp"
		prepare()
		test.contains({ "-mwindows" }, gcc.getldflags(cfg))
	end



--
-- Make sure system or architecture flags are added properly.
--

	function suite.cflags_onX86()
		architecture "x86"
		prepare()
		test.contains({ "-m32" }, gcc.getcflags(cfg))
	end

	function suite.ldflags_onX86()
		architecture "x86"
		prepare()
		test.contains({ "-m32" }, gcc.getldflags(cfg))
	end

	function suite.cflags_onX86_64()
		architecture "x86_64"
		prepare()
		test.contains({ "-m64" }, gcc.getcflags(cfg))
	end

	function suite.ldflags_onX86_64()
		architecture "x86_64"
		prepare()
		test.contains({ "-m64" }, gcc.getldflags(cfg))
	end

	function suite.cflags_macosx_onX86()
		system "macosx"
		architecture "x86"
		prepare()
		test.excludes({ "-m32" }, gcc.getcflags(cfg))
		test.contains({ "-arch i386" }, gcc.getcflags(cfg))
	end

	function suite.ldflags_macosx_onX86()
		system "macosx"
		architecture "x86"
		prepare()
		test.excludes({ "-m32" }, gcc.getldflags(cfg))
		test.contains({ "-arch i386" }, gcc.getldflags(cfg))
	end

	function suite.cflags_macosx_onX86_64()
		system "macosx"
		architecture "x86_64"
		prepare()
		test.excludes({ "-m64" }, gcc.getcflags(cfg))
		test.contains({ "-arch x86_64" }, gcc.getcflags(cfg))
	end

	function suite.ldflags_macosx_onX86_64()
		system "macosx"
		architecture "x86_64"
		prepare()
		test.excludes({ "-m64" }, gcc.getldflags(cfg))
		test.contains({ "-arch x86_64" }, gcc.getldflags(cfg))
	end

	function suite.cflags_macosx_onAARCH64()
		system "macosx"
		architecture "AARCH64"
		prepare()
		test.contains({ "-arch arm64" }, gcc.getcflags(cfg))
	end

	function suite.cflags_macosx_onARM64()
		system "macosx"
		architecture "ARM64"
		prepare()
		test.contains({ "-arch arm64" }, gcc.getcflags(cfg))
	end

	function suite.ldflags_macosx_onAARCH64()
		system "macosx"
		architecture "AARCH64"
		prepare()
		test.contains({ "-arch arm64" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_macosx_onARM64()
		system "macosx"
		architecture "ARM64"
		prepare()
		test.contains({ "-arch arm64" }, gcc.getldflags(cfg))
	end


--
-- Non-Windows shared libraries should marked as position independent.
--

	function suite.cflags_onWindowsSharedLib()
		system "MacOSX"
		kind "SharedLib"
		prepare()
		test.contains({ "-fPIC" }, gcc.getcflags(cfg))
	end


--
-- Check the formatting of linked system libraries.
--

	function suite.links_onSystemLibs()
		links { "fs_stub", "net_stub" }
		prepare()
		test.contains({ "-lfs_stub", "-lnet_stub" }, gcc.getlinks(cfg))
	end

	function suite.links_onFramework()
		links { "Cocoa.framework" }
		prepare()
		test.contains({ "-framework Cocoa" }, {table.implode (gcc.getlinks(cfg), '', '', ' ')})
	end

	function suite.links_onSystemLibs_onWindows()
		system "windows"
		links { "ole32" }
		prepare()
		test.contains({ "-lole32" }, gcc.getlinks(cfg))
	end


--
-- When linking to a static sibling library, the relative path to the library
-- should be used instead of the "-l" flag. This prevents linking against a
-- shared library of the same name, should one be present.
--

	function suite.links_onStaticSiblingLibrary()
		links { "MyProject2" }

		test.createproject(wks)
		system "Linux"
		kind "StaticLib"
		targetdir "lib"

		prepare()
		test.isequal({ "lib/libMyProject2.a" }, gcc.getlinks(cfg))
	end


--
-- Use the -lname format when linking to sibling shared libraries.
--

	function suite.links_onSharedSiblingLibrary()
		links { "MyProject2" }

		test.createproject(wks)
		system "Linux"
		kind "SharedLib"
		targetdir "lib"

		prepare()
		test.isequal({ "lib/libMyProject2.so" }, gcc.getlinks(cfg))
	end


--
-- Test that sibling and external links are grouped when required
--

	function suite.linkgroups_onSiblingAndExternalLibrary()
		links { "MyProject2", "ExternalProj" }
		linkgroups "On"

		test.createproject(wks)
		system "Linux"
		kind "StaticLib"
		targetdir "lib"

		prepare()
		test.isequal({ "-Wl,--start-group", "lib/libMyProject2.a", "-lExternalProj", "-Wl,--end-group" }, gcc.getlinks(cfg))
	end


--
-- When linking object files, leave off the "-l".
--

	function suite.links_onObjectFile()
		links { "generated.o" }
		prepare()
		test.isequal({ "generated.o" }, gcc.getlinks(cfg))
	end


--
-- If the object file is referenced with a path, it should be
-- made relative to the project.
--

	function suite.links_onObjectFileOutsideProject()
		location "MyProject"
		links { "obj/Debug/generated.o" }
		prepare()
		test.isequal({ "../obj/Debug/generated.o" }, gcc.getlinks(cfg))
	end


--
-- Make sure shell variables are kept intact for object file paths.
--

	function suite.links_onObjectFileWithShellVar()
		location "MyProject"
		links { "$(IntDir)/generated.o" }
		prepare()
		test.isequal({ "$(IntDir)/generated.o" }, gcc.getlinks(cfg))
	end


--
-- Include directories should be made project relative.
--

	function suite.includeDirsAreRelative()
		includedirs { "../include", "src/include" }
		externalincludedirs { "test/include" }
		prepare()

		test.isequal({
			{ flag = '-I', value = '../include' },
			{ flag = '-I', value = 'src/include' },
			{ flag = '-isystem', value = 'test/include' },
		}, gcc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))

		test.isequal({ '-I../include', '-Isrc/include', '-isystemtest/include' }, gcc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
	end


--
-- Check handling of forced includes.
--

	function suite.forcedIncludeFiles()
		forceincludes { "stdafx.h", "include/sys.h" }
		prepare()
		test.isequal({'-include stdafx.h', '-include include/sys.h'}, gcc.getforceincludes(cfg))
	end


--
-- Include directories containing spaces (or which could contain spaces)
-- should be wrapped in quotes.
--

	function suite.includeDirs_onSpaces()
		includedirs { "include files" }
		externalincludedirs { "test include" }
		prepare()

		test.isequal({
			{ flag = '-I', value = 'include files' },
			{ flag = '-isystem', value = 'test include' },
		}, gcc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))

		test.isequal({ '-I"include files"', '-isystem"test include"' }, gcc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
	end

	function suite.includeDirs_onEnvVars()
		includedirs { "$(IntDir)/includes" }
		externalincludedirs { "$(BinDir)/include" }
		prepare()

		test.isequal({
			{ flag = '-I', value = '$(IntDir)/includes' },
			{ flag = '-isystem', value = '$(BinDir)/include' },
		}, gcc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))

		test.isequal({ '-I"$(IntDir)/includes"', '-isystem"$(BinDir)/include"' }, gcc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
	end

--
-- Include Directories After correctly take idirafter flag
--

	function suite.includeDirs_includeDirAfter()
		includedirsafter { "after/path" }
		prepare()

		test.isequal({
			{ flag = '-idirafter', value = 'after/path' },
		}, gcc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))

		test.isequal({ '-idirafterafter/path'}, gcc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
	end


--
-- Check handling of strict aliasing flags.
--

	function suite.cflags_onNoStrictAliasing()
		strictaliasing "Off"
		prepare()
		test.contains("-fno-strict-aliasing", gcc.getcflags(cfg))
	end

	function suite.cflags_onLevel1Aliasing()
		strictaliasing "Level1"
		prepare()
		test.contains({ "-fstrict-aliasing", "-Wstrict-aliasing=1" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onLevel2Aliasing()
		strictaliasing "Level2"
		prepare()
		test.contains({ "-fstrict-aliasing", "-Wstrict-aliasing=2" }, gcc.getcflags(cfg))
	end

	function suite.cflags_onLevel3Aliasing()
		strictaliasing "Level3"
		prepare()
		test.contains({ "-fstrict-aliasing", "-Wstrict-aliasing=3" }, gcc.getcflags(cfg))
	end

--
-- Check handling of openmp.
--

	function suite.cflags_onOpenmpOn()
		openmp "On"
		prepare()
		test.contains("-fopenmp", gcc.getcflags(cfg))
	end

	function suite.cflags_onOpenmpOff()
		openmp "Off"
		prepare()
		test.excludes("-fopenmp", gcc.getcflags(cfg))
	end

	function suite.cxxflags_onOpenmpOn()
		openmp "On"
		prepare()
		test.contains("-fopenmp", gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onOpenmpOff()
		openmp "Off"
		prepare()
		test.excludes("-fopenmp", gcc.getcxxflags(cfg))
	end

	function suite.ldflags_onOpenmpOn()
		openmp "On"
		prepare()
		test.contains("-fopenmp", gcc.getldflags(cfg))
	end

	function suite.ldflags_onOpenmpOff()
		openmp "Off"
		prepare()
		test.excludes("-fopenmp", gcc.getldflags(cfg))
	end

--
-- Check handling of system search paths.
--

	function suite.libDirs_onSysLibDirs()
		syslibdirs { "/usr/local/lib" }
		prepare()
		test.contains("-L/usr/local/lib", gcc.getLibraryDirectories(cfg))
	end

--
-- Check handling of Apple frameworks search paths
--
	function suite.includeDirs_notDarwin_onFrameworkDirs()
		system "Linux"
		frameworkdirs { "/Library/Frameworks" }
		prepare()
		test.excludes("-F/Library/Frameworks", gcc.getincludedirs(cfg, {}, {}, cfg.frameworkdirs))
	end

	function suite.libDirs_notDarwin_onFrameworkDirs()
		system "Windows"
		frameworkdirs { "/Library/Frameworks" }
		prepare()
		test.excludes("-F/Library/Frameworks", gcc.getLibraryDirectories(cfg))
	end

	function suite.includeDirs_macosx_onFrameworkDirs()
		system "MacOSX"
		location "subdir"
		frameworkdirs {
			"/Library/Frameworks",
			"subdir/Relative/Frameworks"
		}
		prepare()
		test.contains("-F/Library/Frameworks", gcc.getincludedirs(cfg, {}, {}, cfg.frameworkdirs))
		test.contains("-FRelative/Frameworks", gcc.getincludedirs(cfg, {}, {}, cfg.frameworkdirs))
	end

	function suite.libDirs_macosx_onFrameworkDirs()
		system "MacOSX"
		location "subdir"
		frameworkdirs {
			"/Library/Frameworks",
			"subdir/Relative/Frameworks"
		}
		prepare()
		test.contains("-F/Library/Frameworks", gcc.getLibraryDirectories(cfg))
		test.contains("-FRelative/Frameworks", gcc.getLibraryDirectories(cfg))
	end

	function suite.includeDirs_ios_onFrameworkDirs()
		system "iOS"
		frameworkdirs { "/Library/Frameworks" }
		prepare()

		test.contains("-F/Library/Frameworks", gcc.getincludedirs(cfg, {}, {}, cfg.frameworkdirs))
	end

	function suite.includeDirs_tvos_onFrameworkDirs()
		system "tvOS"
		frameworkdirs { "/Library/Frameworks" }
		prepare()
		test.contains("-F/Library/Frameworks", gcc.getincludedirs(cfg, {}, {}, cfg.frameworkdirs))
	end


--
-- Check handling of linker flag.
--

function suite.ldflags_linker_lld()
	linker "LLD"
	prepare()
	test.contains("-fuse-ld=lld", gcc.getldflags(cfg))
end

function suite.ldflags_linker_bfd()
	linker "BFD"
	prepare()
	test.contains("-fuse-ld=bfd", gcc.getldflags(cfg))
end

function suite.ldflags_linker_gold()
	linker "Gold"
	prepare()
	test.contains("-fuse-ld=gold", gcc.getldflags(cfg))
end

function suite.ldflags_linker_mold()
	linker "Mold"
	prepare()
	test.contains("-fuse-ld=mold", gcc.getldflags(cfg))
end

function suite.ldflags_linker_wild()
	linker "Wild"
	prepare()
	test.contains("-fuse-ld=wild", gcc.getldflags(cfg))
end


--
-- Check handling of link time optimization flag.
--

	function suite.cflags_onLinkTimeOptimizationViaAPI()
		linktimeoptimization "On"
		prepare()
		test.contains("-flto=auto", gcc.getcflags(cfg))
	end

	function suite.cflags_onFastLinkTimeOptimizationViaAPI()
		linktimeoptimization "Fast"
		prepare()
		test.contains("-flto=auto", gcc.getcflags(cfg))
	end

	function suite.ldflags_onLinkTimeOptimizationViaAPI()
		linktimeoptimization "On"
		prepare()
		test.contains("-flto=auto", gcc.getldflags(cfg))
	end

	function suite.ldflags_onFastLinkTimeOptimizationViaAPI()
		linktimeoptimization "Fast"
		prepare()
		test.contains("-flto=auto", gcc.getldflags(cfg))
	end


--
-- Check the handling of map file generation.
--

	function suite.ldflags_onMapFileViaAPI()
		mapfile "On"
		prepare()
		test.contains({ "-Wl,-Map=bin/Debug/MyProject.map" }, gcc.getldflags(cfg))
	end

	function suite.ldflags_onMapFileViaAPI_WithPath()
		mapfile "On"
		mapfilepath "maps/MyProject.map"
		prepare()
		test.contains({ '-Wl,-Map=maps/MyProject.map' }, gcc.getldflags(cfg))
	end

--
-- Check link mode preference for system libraries.
--
	function suite.linksModePreference_onAllStatic()
		links { "fs_stub:static", "net_stub:static" }
		prepare()
		test.contains({ "-Wl,-Bstatic", "-lfs_stub", "-Wl,-Bdynamic", "-lnet_stub"}, gcc.getlinks(cfg))
	end

	function suite.linksModePreference_onStaticAndShared()
		links { "fs_stub:static", "net_stub" }
		prepare()
		test.contains({ "-Wl,-Bstatic", "-lfs_stub", "-Wl,-Bdynamic", "-lnet_stub"}, gcc.getlinks(cfg))
	end

	function suite.linksModePreference_onAllShared()
		links { "fs_stub:shared", "net_stub:shared" }
		prepare()
		test.excludes({ "-Wl,-Bstatic" }, gcc.getlinks(cfg))
	end


--
-- Test language flags are added properly.
--

	function suite.cflags_onCDefault()
		cdialect "Default"
		prepare()
		test.isequal({ }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_onC89()
		cdialect "C89"
		prepare()
		test.contains({ "-std=c89" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_onC90()
		cdialect "C90"
		prepare()
		test.contains({ "-std=c90" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_onC99()
		cdialect "C99"
		prepare()
		test.contains({ "-std=c99" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_onC11()
		cdialect "C11"
		prepare()
		test.contains({ "-std=c11" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_onC17()
		cdialect "C17"
		prepare()
		test.contains({ "-std=c17" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_onC23()
		cdialect "C23"
		prepare()
		test.contains({ "-std=c23" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_ongnu89()
		cdialect "gnu89"
		prepare()
		test.contains({ "-std=gnu89" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_ongnu90()
		cdialect "gnu90"
		prepare()
		test.contains({ "-std=gnu90" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_ongnu99()
		cdialect "gnu99"
		prepare()
		test.contains({ "-std=gnu99" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_ongnu11()
		cdialect "gnu11"
		prepare()
		test.contains({ "-std=gnu11" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_ongnu17()
		cdialect "gnu17"
		prepare()
		test.contains({ "-std=gnu17" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cflags_ongnu23()
		cdialect "gnu23"
		prepare()
		test.contains({ "-std=gnu23" }, gcc.getcflags(cfg))
		test.isequal({ }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onCppDefault()
		cppdialect "Default"
		prepare()
		test.isequal({ }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp98()
		cppdialect "C++98"
		prepare()
		test.contains({ "-std=c++98" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp11()
		cppdialect "C++11"
		prepare()
		test.contains({ "-std=c++11" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp14()
		cppdialect "C++14"
		prepare()
		test.contains({ "-std=c++14" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp17()
		cppdialect "C++17"
		prepare()
		test.contains({ "-std=c++17" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp2a()
		cppdialect "C++2a"
		prepare()
		test.contains({ "-std=c++2a" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp20()
		cppdialect "C++20"
		prepare()
		test.contains({ "-std=c++20" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp2b()
		cppdialect "C++2b"
		prepare()
		test.contains({ "-std=c++2b" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp23()
		cppdialect "C++23"
		prepare()
		test.contains({ "-std=c++23" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp2c()
		cppdialect "C++2c"
		prepare()
		test.contains({ "-std=c++2c" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCpp26()
		cppdialect "C++26"
		prepare()
		test.contains({ "-std=c++26" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppLatest()
		cppdialect "C++latest"
		prepare()
		test.contains({ "-std=c++23" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu98()
		cppdialect "gnu++98"
		prepare()
		test.contains({ "-std=gnu++98" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu11()
		cppdialect "gnu++11"
		prepare()
		test.contains({ "-std=gnu++11" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu14()
		cppdialect "gnu++14"
		prepare()
		test.contains({ "-std=gnu++14" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu17()
		cppdialect "gnu++17"
		prepare()
		test.contains({ "-std=gnu++17" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu2a()
		cppdialect "gnu++2a"
		prepare()
		test.contains({ "-std=gnu++2a" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu20()
		cppdialect "gnu++20"
		prepare()
		test.contains({ "-std=gnu++20" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu2b()
		cppdialect "gnu++23"
		prepare()
		test.contains({ "-std=gnu++23" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu23()
		cppdialect "gnu++2b"
		prepare()
		test.contains({ "-std=gnu++2b" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu2c()
		cppdialect "gnu++2c"
		prepare()
		test.contains({ "-std=gnu++2c" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onCppGnu26()
		cppdialect "gnu++26"
		prepare()
		test.contains({ "-std=gnu++26" }, gcc.getcxxflags(cfg))
		test.isequal({ }, gcc.getcflags(cfg))
	end

--
-- Test unsigned-char flags.
--

	function suite.sharedflags_onUnsignedChar()
		unsignedchar "On"

		prepare()
		test.contains({ "-funsigned-char" }, gcc.getcxxflags(cfg))
		test.contains({ "-funsigned-char" }, gcc.getcflags(cfg))
	end

	function suite.sharedflags_onNoUnsignedChar()
		unsignedchar "Off"

		prepare()
		test.contains({ "-fno-unsigned-char" }, gcc.getcxxflags(cfg))
		test.contains({ "-fno-unsigned-char" }, gcc.getcflags(cfg))
	end

--
-- Test omit-frame-pointer flags.
--

	function suite.sharedflags_onOmitFramePointerDefault()
		omitframepointer "Default"

		prepare()
		test.excludes({ "-fomit-frame-pointer", "-fno-omit-frame-pointer" }, gcc.getcxxflags(cfg))
		test.excludes({ "-fomit-frame-pointer", "-fno-omit-frame-pointer" }, gcc.getcflags(cfg))
	end

	function suite.sharedflags_onOmitFramePointer()
		omitframepointer "On"

		prepare()
		test.contains({ "-fomit-frame-pointer" }, gcc.getcxxflags(cfg))
		test.contains({ "-fomit-frame-pointer" }, gcc.getcflags(cfg))
	end

	function suite.sharedflags_onNoOmitFramePointer()
		omitframepointer "Off"

		prepare()
		test.contains({ "-fno-omit-frame-pointer" }, gcc.getcxxflags(cfg))
		test.contains({ "-fno-omit-frame-pointer" }, gcc.getcflags(cfg))
	end

--
-- Test visibility.
--

	function suite.cxxflags_onVisibilityDefault()
		visibility "Default"
		prepare()
		test.contains({ "-fvisibility=default" }, gcc.getcflags(cfg))
		test.contains({ "-fvisibility=default" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onVisibilityHidden()
		visibility "Hidden"
		prepare()
		test.contains({ "-fvisibility=hidden" }, gcc.getcflags(cfg))
		test.contains({ "-fvisibility=hidden" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onVisibilityInternal()
		visibility "Internal"
		prepare()
		test.contains({ "-fvisibility=internal" }, gcc.getcflags(cfg))
		test.contains({ "-fvisibility=internal" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onVisibilityProtected()
		visibility "Protected"
		prepare()
		test.contains({ "-fvisibility=protected" }, gcc.getcflags(cfg))
		test.contains({ "-fvisibility=protected" }, gcc.getcxxflags(cfg))
	end

--
-- Test inlines visibility flags.
--

	function suite.cxxflags_onInlinesVisibilityDefault()
		inlinesvisibility "Default"
		prepare()
		test.excludes({ "-fvisibility-inlines-hidden" }, gcc.getcflags(cfg))
		test.excludes({ "-fvisibility-inlines-hidden" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_onInlinesVisibilityHidden()
		inlinesvisibility "Hidden"
		prepare()
		test.excludes({ "-fvisibility-inlines-hidden" }, gcc.getcflags(cfg))
		test.contains({ "-fvisibility-inlines-hidden" }, gcc.getcxxflags(cfg))
	end

--
-- Test compileas.
--

	function suite.cxxflags_compileasC()
		compileas "C"
		prepare()
		test.contains({ "-x c" }, gcc.getcflags(cfg))
		test.contains({ "-x c" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_compileasCPP()
		compileas "C++"
		prepare()
		test.contains({ "-x c++" }, gcc.getcflags(cfg))
		test.contains({ "-x c++" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_compileasObjC()
		compileas "Objective-C"
		prepare()
		test.contains({ "-x objective-c" }, gcc.getcflags(cfg))
		test.contains({ "-x objective-c" }, gcc.getcxxflags(cfg))
	end

	function suite.cxxflags_compileasObjCPP()
		compileas "Objective-C++"

		prepare()
		test.contains({ "-x objective-c++" }, gcc.getcflags(cfg))
		test.contains({ "-x objective-c++" }, gcc.getcxxflags(cfg))
	end

--
-- Test profiling flag
--

	function suite.flags_onProfileOff()
		profile "Off"

		prepare()
		test.excludes({ "-pg" }, gcc.getcflags(cfg))
		test.excludes({ "-pg" }, gcc.getcxxflags(cfg))
		test.excludes({ "-pg" }, gcc.getldflags(cfg))
	end

	function suite.flags_onProfileOn()
		profile "On"

		prepare()
		test.contains({ "-pg" }, gcc.getcflags(cfg))
		test.contains({ "-pg" }, gcc.getcxxflags(cfg))
		test.contains({ "-pg" }, gcc.getldflags(cfg))
	end

--
-- Test runpath dirs
--

	function suite.runpathdirs_onRelativeDir()	
		local paths = { "libs" }
		
		runpathdirs(paths)
		prepare()
    
		test.contains({ "-Wl,-rpath,'$$ORIGIN/libs'" }, gcc.getrunpathdirs(cfg, paths))
	end


	function suite.runpathdirs_onRelativeDir_macosx()	
		local paths = { "libs" }
		
		system("MacOSX")
		runpathdirs(paths)
		prepare()
	
		test.contains({ "-Wl,-rpath,'@loader_path/libs'" }, gcc.getrunpathdirs(cfg, paths))
	end

	function suite.runpathdirs_onRelativeDir_bsd()
		local paths = { "libs" }

		system "bsd"
		runpathdirs(paths)
		prepare()

		test.isequal({ "-Wl,-rpath,'$$ORIGIN/libs'", "-Wl,-z,origin" }, gcc.getrunpathdirs(cfg, paths))
	end

	function suite.runpathdirs_onRelativeDir_solaris()
		local paths = { "libs" }

		system "solaris"
		runpathdirs(paths)
		prepare()

		test.isequal({ "-Wl,-rpath,'$$ORIGIN/libs'" }, gcc.getrunpathdirs(cfg, paths))
	end

	function suite.runpathdirs_onAbsoluteDir()	
		local paths = { "/usr/local/lib/mylibs" }
		
		runpathdirs(paths)
		prepare()
	
		test.contains({ "-Wl,-rpath,'/usr/local/lib/mylibs'" }, gcc.getrunpathdirs(cfg, paths))
	end

--
-- Check Info.plist embedding on Apple platforms.
--
	function suite.onMacOSXInfoPlist()
		system "MacOSX"
		infoplist "./MyInfo.plist"

		prepare()
	
		local actual = gcc.getsections(cfg)
		local expected = "-Wl,-sectcreate,__TEXT,__info_plist,MyInfo.plist"
		test.contains({expected}, actual)
	end

	function suite.notOnMacOSXInfoPlist()
		system "Linux"
		infoplist "./MyInfo.plist"

		prepare()

		local actual = gcc.getsections(cfg)
		local notExpected = "-Wl,-sectcreate,__TEXT,__info_plist,MyInfo.plist"
		test.excludes({notExpected}, actual)
		--test.contains ("", "")
		--test.contains ("", "")
	end



--
-- Make sure unicode support is handled properly.
--

	function suite.cflags_onUnicode_Windows()
		system "Windows"
		characterset "Unicode"
		prepare()
		test.contains({ "-D_UNICODE", "-DUNICODE", "-municode" }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onUnicode_Windows()
		system "Windows"
		characterset "Unicode"
		prepare()
		test.contains({ "-D_UNICODE", "-DUNICODE", "-municode" }, gcc.getcxxflags(cfg))
	end

	function suite.ldflags_onUnicode_Windows()
		system "Windows"
		characterset "Unicode"
		prepare()
		test.contains({ "-municode" }, gcc.getldflags(cfg))
	end

	function suite.cflags_onUnicode_NonWindows()
		system "Linux"
		characterset "Unicode"
		prepare()
		test.excludes({ "-D_UNICODE", "-DUNICODE", "-municode" }, gcc.getcflags(cfg))
	end

	function suite.cxxflags_onUnicode_NonWindows()
		system "Linux"
		characterset "Unicode"
		prepare()
		test.excludes({ "-D_UNICODE", "-DUNICODE", "-municode" }, gcc.getcxxflags(cfg))
	end

	function suite.ldflags_onUnicode_NonWindows()
		system "Linux"
		characterset "Unicode"
		prepare()
		test.excludes({ "-municode" }, gcc.getldflags(cfg))
	end


--
-- On emits -fPIE for executables in C and C++.
--

	function suite.cflags_onHardenAslrOn_consoleApp()
		kind "ConsoleApp"
		hardenaslr "On"
		prepare()
		test.contains({ "-fPIE" }, gcc.getcflags(cfg))
		test.contains({ "-fPIE" }, gcc.getcxxflags(cfg))
	end


--
-- Off emits -fno-PIE for executables in C and C++.
--

	function suite.cflags_onHardenAslrOff_consoleApp()
		kind "ConsoleApp"
		hardenaslr "Off"
		prepare()
		test.contains({ "-fno-PIE" }, gcc.getcflags(cfg))
		test.contains({ "-fno-PIE" }, gcc.getcxxflags(cfg))
	end


--
-- Default emits no PIE flags for executables in C or C++.
--

	function suite.cflags_onHardenAslrDefault_consoleApp()
		kind "ConsoleApp"
		hardenaslr "Default"
		prepare()
		test.excludes({ "-fPIE", "-fno-PIE" }, gcc.getcflags(cfg))
		test.excludes({ "-fPIE", "-fno-PIE" }, gcc.getcxxflags(cfg))
	end


--
-- On emits -fPIC for static libraries.
--

	function suite.cflags_onHardenAslrOn_staticLib()
		kind "StaticLib"
		hardenaslr "On"
		prepare()
		test.contains({ "-fPIC" }, gcc.getcflags(cfg))
		test.contains({ "-fPIC" }, gcc.getcxxflags(cfg))
	end


--
-- Off adds no code model flag for static libraries.
--

	function suite.cflags_onHardenAslrOff_staticLib()
		kind "StaticLib"
		hardenaslr "Off"
		prepare()
		test.excludes({ "-fPIC", "-fPIE", "-fno-PIE" }, gcc.getcflags(cfg))
		test.excludes({ "-fPIC", "-fPIE", "-fno-PIE" }, gcc.getcxxflags(cfg))
	end


--
-- Off leaves the pic flag alone for static libraries.
--

	function suite.cflags_onHardenAslrOff_withPicOn_staticLib()
		kind "StaticLib"
		hardenaslr "Off"
		pic "On"
		prepare()
		test.contains({ "-fPIC" }, gcc.getcflags(cfg))
		test.contains({ "-fPIC" }, gcc.getcxxflags(cfg))
		test.excludes({ "-fPIE", "-fno-PIE" }, gcc.getcxxflags(cfg))
	end


--
-- On emits -fPIE and -pie linker flags for executables.
--

	function suite.ldflags_onHardenAslrOn_consoleApp()
		kind "ConsoleApp"
		hardenaslr "On"
		prepare()
		test.contains({ "-fPIE", "-pie" }, gcc.getldflags(cfg))
	end


--
-- Off emits -fno-PIE and -no-pie linker flags for executables.
--

	function suite.ldflags_onHardenAslrOff_consoleApp()
		kind "ConsoleApp"
		hardenaslr "Off"
		prepare()
		test.contains({ "-fno-PIE", "-no-pie" }, gcc.getldflags(cfg))
	end


--
-- Default emits no PIE linker flags for executables.
--

	function suite.ldflags_onHardenAslrDefault_consoleApp()
		kind "ConsoleApp"
		hardenaslr "Default"
		prepare()
		test.excludes({ "-pie", "-no-pie", "-fPIE", "-fno-PIE" }, gcc.getldflags(cfg))
	end


--
-- On links with matching PIE code generation.
--

	function suite.ldflags_onHardenAslrOn_withPicOn_consoleApp()
		kind "ConsoleApp"
		hardenaslr "On"
		pic "On"
		prepare()
		test.contains({ "-fPIE", "-pie" }, gcc.getldflags(cfg))
		test.excludes({ "-fPIC" }, gcc.getldflags(cfg))
	end


--
-- Off ignores pic On when linking executables.
--

	function suite.ldflags_onHardenAslrOff_withPicOn_consoleApp()
		kind "ConsoleApp"
		hardenaslr "Off"
		pic "On"
		prepare()
		test.contains({ "-fno-PIE", "-no-pie" }, gcc.getldflags(cfg))
		test.excludes({ "-fPIC" }, gcc.getldflags(cfg))
	end


--
-- On emits no PIE linker flags for static libraries.
--

	function suite.ldflags_onHardenAslrOn_staticLib()
		kind "StaticLib"
		hardenaslr "On"
		prepare()
		test.excludes({ "-pie", "-no-pie" }, gcc.getldflags(cfg))
	end


--
-- Shared libraries link as PIC without PIE flags.
--

	function suite.ldflags_onHardenAslrOn_sharedLib()
		kind "SharedLib"
		hardenaslr "On"
		prepare()
		test.excludes({ "-pie", "-no-pie" }, gcc.getldflags(cfg))
		test.contains({ "-fPIC", "-shared" }, gcc.getldflags(cfg))
	end


--
-- On ignores an explicit pic Off.
--

	function suite.cflags_onHardenAslrOn_withPicOff()
		kind "ConsoleApp"
		hardenaslr "On"
		pic "Off"
		prepare()
		test.contains({ "-fPIE" }, gcc.getcflags(cfg))
		test.contains({ "-fPIE" }, gcc.getcxxflags(cfg))
	end


--
-- Systems without a mapping add no ASLR flags.
--

	function suite.cflags_onHardenAslrOn_nonLinux()
		system "MacOSX"
		kind "ConsoleApp"
		hardenaslr "On"
		prepare()
		for _, getflags in ipairs({ gcc.getcflags, gcc.getcxxflags, gcc.getldflags }) do
			test.excludes({ "-fPIE", "-fPIC", "-pie" }, getflags(cfg))
		end
	end

	local function checkWindowsAslr(projectKind, imageArchitecture, value, flag)
		system "Windows"
		architecture(imageArchitecture)
		toolset "gcc"
		kind(projectKind)
		hardenaslr(value)
		prepare()
		test.contains({ flag }, gcc.getldflags(cfg))
		test.excludes({ "-fPIC", "-fPIE", "-fno-PIE", "-pie", "-no-pie", "-Xlinker /DYNAMICBASE" }, gcc.getldflags(cfg))
		test.excludes({ "-fPIC", "-fPIE", "-fno-PIE", "-Wl,--dynamicbase", "-Wl,--disable-dynamicbase" }, gcc.getcflags(cfg))
		test.excludes({ "-fPIC", "-fPIE", "-fno-PIE", "-Wl,--dynamicbase", "-Wl,--disable-dynamicbase" }, gcc.getcxxflags(cfg))
	end


--
-- On uses GNU PE linker options for Windows executables.
--

	function suite.ldflags_onHardenAslrOn_windowsConsoleApp()
		checkWindowsAslr("ConsoleApp", "x86", "On", "-Wl,--dynamicbase")
	end


--
-- Off uses GNU PE linker options for Windows executables.
--

	function suite.ldflags_onHardenAslrOff_windowsConsoleApp()
		checkWindowsAslr("ConsoleApp", "x86", "Off", "-Wl,--disable-dynamicbase")
	end


--
-- On uses GNU PE linker options for Windows DLLs.
--

	function suite.ldflags_onHardenAslrOn_windowsSharedLib()
		checkWindowsAslr("SharedLib", "x86_64", "On", "-Wl,--dynamicbase")
	end


--
-- Off uses GNU PE linker options for Windows DLLs.
--

	function suite.ldflags_onHardenAslrOff_windowsSharedLib()
		checkWindowsAslr("SharedLib", "x86_64", "Off", "-Wl,--disable-dynamicbase")
	end

	local function checkWindowsAslrOmitted(projectKind, value)
		system "Windows"
		toolset "gcc"
		kind(projectKind)
		hardenaslr(value)
		prepare()
		test.excludes({ "-Wl,--dynamicbase", "-Wl,--disable-dynamicbase", "-fPIC", "-fPIE", "-fno-PIE", "-pie", "-no-pie" }, gcc.getldflags(cfg))
		test.excludes({ "-fPIC", "-fPIE", "-fno-PIE" }, gcc.getcflags(cfg))
		test.excludes({ "-fPIC", "-fPIE", "-fno-PIE" }, gcc.getcxxflags(cfg))
	end


--
-- On adds no ASLR override for Windows archives.
--

	function suite.ldflags_onHardenAslrOn_windowsStaticLib()
		checkWindowsAslrOmitted("StaticLib", "On")
	end


--
-- Off adds no ASLR override for Windows archives.
--

	function suite.ldflags_onHardenAslrOff_windowsStaticLib()
		checkWindowsAslrOmitted("StaticLib", "Off")
	end


--
-- Default adds no ASLR override for Windows executables.
--

	function suite.ldflags_onHardenAslrDefault_windowsConsoleApp()
		checkWindowsAslrOmitted("ConsoleApp", "Default")
	end

	local function aslrCodeFlags(flags)
		local selected = {}
		for _, flag in ipairs(flags) do
			if flag == "-fPIC" or flag == "-fPIE" or flag == "-fno-PIE" then
				table.insert(selected, flag)
			end
		end
		return selected
	end


--
-- ASLR On leaves the pic flag in place after its own.
--

	function suite.hardenAslr_onKeepsPicFlag()
		hardenaslr "On"
		pic "On"
		prepare()
		test.isequal({ "-fPIE", "-fPIC" }, aslrCodeFlags(gcc.getcflags(cfg)))
		test.isequal({ "-fPIE", "-fPIC" }, aslrCodeFlags(gcc.getcxxflags(cfg)))
		test.isequal({ "-fPIE" }, aslrCodeFlags(gcc.getldflags(cfg)))
	end


--
-- ASLR Off leaves the pic flag in place after its own.
--

	function suite.hardenAslr_offKeepsPicFlag()
		hardenaslr "Off"
		pic "On"
		prepare()
		test.isequal({ "-fno-PIE", "-fPIC" }, aslrCodeFlags(gcc.getcflags(cfg)))
		test.isequal({ "-fno-PIE", "-fPIC" }, aslrCodeFlags(gcc.getcxxflags(cfg)))
		test.isequal({ "-fno-PIE" }, aslrCodeFlags(gcc.getldflags(cfg)))
	end


--
-- ASLR On keeps shared libraries position independent.
--

	function suite.cflags_onHardenAslrOn_sharedLib()
		kind "SharedLib"
		hardenaslr "On"
		prepare()
		test.contains({ "-fPIC" }, gcc.getcflags(cfg))
		test.contains({ "-fPIC" }, gcc.getcxxflags(cfg))
		test.excludes({ "-fPIE", "-fno-PIE" }, gcc.getcxxflags(cfg))
	end


--
-- A file value reads the kind and system from its project.
--

	function suite.cflags_onHardenAslrOn_fileConfig()
		files { "main.c" }
		filter "files:main.c"
			hardenaslr "On"
		prepare()
		local node = p.project.getsourcetree(cfg.project).children["main.c"]
		local filecfg = p.fileconfig.getconfig(node, cfg)
		test.contains({ "-fPIE" }, gcc.getcflags(filecfg))
	end
