--
-- tests/test_msc.lua
-- Automated test suite for the Microsoft C toolset interface.
-- Copyright (c) 2012-2013 Jess Perkins and the Premake project
--

	local p = premake
	local suite = test.declare("tools_msc")

	local msc = p.tools.msc


--
-- Setup/teardown
--

	local wks, prj, cfg

	function suite.setup()
		wks, prj = test.createWorkspace()
		kind "SharedLib"
	end

	local function prepare()
		cfg = test.getconfig(prj, "Debug")
	end


--
-- Check the selection of tools.
--

	function suite.tools_onDefaults()
		prepare()
		test.isequal("cl", msc.gettoolname(cfg, "cc"))
		test.isequal("cl", msc.gettoolname(cfg, "cxx"))
		test.isequal("lib", msc.gettoolname(cfg, "ar"))
		test.isequal("rc", msc.gettoolname(cfg, "rc"))
	end

	function suite.tools_withMsc()
		toolset "msc"
		prepare()
		test.isequal("cl", msc.gettoolname(cfg, "cc"))
		test.isequal("cl", msc.gettoolname(cfg, "cxx"))
		test.isequal("lib", msc.gettoolname(cfg, "ar"))
		test.isequal("rc", msc.gettoolname(cfg, "rc"))
	end



--
-- Check the optimization flags.
--

	function suite.cflags_onNoOptimize()
		optimize "Off"
		prepare()
		test.contains("/Od", msc.getcflags(cfg))
	end

	function suite.cflags_onOptimize()
		optimize "On"
		prepare()
		test.contains("/Ot", msc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeSize()
		optimize "Size"
		prepare()
		test.contains("/O1", msc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeSpeed()
		optimize "Speed"
		prepare()
		test.contains("/O2", msc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeFull()
		optimize "Full"
		prepare()
		test.contains("/Ox", msc.getcflags(cfg))
	end

	function suite.cflags_onOptimizeDebug()
		optimize "Debug"
		prepare()
		test.contains("/Od", msc.getcflags(cfg))
	end

	function suite.cflags_onOmitFramePointer()
		omitframepointer "On"
		prepare()
		test.contains("/Oy", msc.getcflags(cfg))
	end

	function suite.cflags_onNoOmitFramePointers()
		omitframepointer "Off"
		prepare()
		test.excludes("/Oy", msc.getcflags(cfg))
	end

	function suite.cflags_onLinkTimeOptimizationsViaAPI()
		linktimeoptimization "On"
		prepare()
		test.contains("/GL", msc.getcflags(cfg))
	end

	function suite.cflags_onFastLinkTimeOptimizationsViaAPI()
		linktimeoptimization "Fast"
		prepare()
		test.contains("/GL", msc.getcflags(cfg))
	end

	function suite.ldflags_onLinkTimeOptimizationsViaAPI()
		linktimeoptimization "On"
		prepare()
		test.contains("/LTCG", msc.getldflags(cfg))
	end

	function suite.ldflags_onFastLinkTimeOptimizationsViaAPI()
		linktimeoptimization "Fast"
		prepare()
		test.contains("/LTCG:incremental", msc.getldflags(cfg))
	end

	function suite.cflags_onStringPoolingOn()
		stringpooling "On"
		prepare()
		test.contains("/GF", msc.getcflags(cfg))
	end

	function suite.cflags_onStringPoolingOff()
		stringpooling "Off"
		prepare()
		test.contains("/GF-", msc.getcflags(cfg))
	end

	function suite.cflags_onStringPoolingNotSpecified()
		prepare()
		test.excludes("/GF", msc.getcflags(cfg))
		test.excludes("/GF-", msc.getcflags(cfg))
	end

	function suite.cflags_onStructmemberalign1()
		structmemberalign(1)
		prepare()
		test.contains("/Zp1", msc.getcflags(cfg))
		test.contains("/Zp1", msc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign2()
		structmemberalign(2)
		prepare()
		test.contains("/Zp2", msc.getcflags(cfg))
		test.contains("/Zp2", msc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign4()
		structmemberalign(4)
		prepare()
		test.contains("/Zp4", msc.getcflags(cfg))
		test.contains("/Zp4", msc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign8()
		structmemberalign(8)
		prepare()
		test.contains("/Zp8", msc.getcflags(cfg))
		test.contains("/Zp8", msc.getcflags(cfg))
	end
	function suite.cflags_onStructmemberalign16()
		structmemberalign(16)
		prepare()
		test.contains("/Zp16", msc.getcflags(cfg))
		test.contains("/Zp16", msc.getcflags(cfg))
	end

	function suite.cflags_onFloatingPointExceptionsOn()
		floatingpointexceptions "On"
		prepare()
		test.contains("/fp:except", msc.getcflags(cfg))
	end

	function suite.cflags_onFloatingPointExceptionsOff()
		floatingpointexceptions "Off"
		prepare()
		test.contains("/fp:except-", msc.getcflags(cfg))
	end

	function suite.cflags_onFloatingPointExceptionsNotSpecified()
		prepare()
		test.excludes("/fp:except", msc.getcflags(cfg))
		test.excludes("/fp:except-", msc.getcflags(cfg))
	end

	function suite.cflags_onFunctionLevelLinkingOn()
		functionlevellinking "On"
		prepare()
		test.contains("/Gy", msc.getcflags(cfg))
	end

	function suite.cflags_onFunctionLevelLinkingOff()
		functionlevellinking "Off"
		prepare()
		test.contains("/Gy-", msc.getcflags(cfg))
	end

	function suite.cflags_onFunctionLevelLinkingNotSpecified()
		prepare()
		test.excludes("/Gy", msc.getcflags(cfg))
		test.excludes("/Gy-", msc.getcflags(cfg))
	end

	function suite.cflags_onIntrinsicsOn()
		intrinsics "On"
		prepare()
		test.contains("/Oi", msc.getcflags(cfg))
	end

--
-- Check the translation of symbols.
--

	function suite.cflags_onDefaultSymbols()
		prepare()
		test.excludes({ "/Z7" }, msc.getcflags(cfg))
	end

	function suite.cflags_onNoSymbols()
		symbols "Off"
		prepare()
		test.excludes({ "/Z7" }, msc.getcflags(cfg))
	end

	function suite.cflags_onSymbols()
		symbols "On"
		prepare()
		test.contains({ "/Z7" }, msc.getcflags(cfg))
	end


--
-- Check the translation of unsignedchar.
--

	function suite.sharedflags_onUnsignedCharOn()
		unsignedchar "On"
		prepare()
		test.contains({ "/J" }, msc.getcflags(cfg))
		test.contains({ "/J" }, msc.getcxxflags(cfg))
	end

	function suite.sharedflags_onUnsignedCharOff()
		unsignedchar "Off"
		prepare()
		test.excludes({ "/J" }, msc.getcflags(cfg))
		test.excludes({ "/J" }, msc.getcxxflags(cfg))
	end


--
-- On defines the tombstone macro as 1 for C++ only.
--

	function suite.cxxflags_onStlTombstonesOn()
		stltombstones "On"
		prepare()
		test.contains({ "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=1" }, msc.getcxxflags(cfg))
		test.excludes({ "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=1" }, msc.getcflags(cfg))
	end


--
-- Off defines the tombstone macro as 0 for C++ only.
--

	function suite.cxxflags_onStlTombstonesOff()
		stltombstones "Off"
		prepare()
		test.contains({ "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=0" }, msc.getcxxflags(cfg))
		test.excludes({ "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=0" }, msc.getcflags(cfg))
	end


--
-- Default adds no tombstone macro.
--

	function suite.cxxflags_onStlTombstonesDefault()
		stltombstones "Default"
		prepare()
		test.excludes({ "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=1", "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=0" }, msc.getcxxflags(cfg))
	end


--
-- A file value redefines the project macro without undefining it.
--

	function suite.cxxflags_onStlTombstonesOff_fileConfigOverridesProject()
		stltombstones "On"
		files { "main.cpp" }
		filter "files:main.cpp"
			stltombstones "Off"
		prepare()
		local node = p.project.getsourcetree(cfg.project).children["main.cpp"]
		local filecfg = p.fileconfig.getconfig(node, cfg)
		test.contains({ "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=0" }, msc.getcxxflags(filecfg))
		test.excludes({ "/U_MSVC_STL_DESTRUCTOR_TOMBSTONES" }, msc.getcxxflags(filecfg))
	end


--
-- A file Default undefines the project macro.
--

	function suite.cxxflags_onStlTombstonesDefault_fileConfigOverridesProject()
		stltombstones "On"
		files { "main.cpp" }
		filter "files:main.cpp"
			stltombstones "Default"
		prepare()
		local node = p.project.getsourcetree(cfg.project).children["main.cpp"]
		local filecfg = p.fileconfig.getconfig(node, cfg)
		test.contains({ "/U_MSVC_STL_DESTRUCTOR_TOMBSTONES" }, msc.getcxxflags(filecfg))
		test.excludes({ "/D_MSVC_STL_DESTRUCTOR_TOMBSTONES=1" }, msc.getcxxflags(filecfg))
	end


--
-- A file Default also undefines a project macro defined as 0.
--

	function suite.cxxflags_onStlTombstonesDefault_fileConfigOverridesProjectOff()
		stltombstones "Off"
		files { "main.cpp" }
		filter "files:main.cpp"
			stltombstones "Default"
		prepare()
		local node = p.project.getsourcetree(cfg.project).children["main.cpp"]
		local filecfg = p.fileconfig.getconfig(node, cfg)
		test.contains({ "/U_MSVC_STL_DESTRUCTOR_TOMBSTONES" }, msc.getcxxflags(filecfg))
	end


--
-- A file Default adds no undefine when the project defines none.
--

	function suite.cxxflags_onStlTombstonesDefault_fileConfig()
		files { "main.cpp" }
		filter "files:main.cpp"
			stltombstones "Default"
		prepare()
		local node = p.project.getsourcetree(cfg.project).children["main.cpp"]
		local filecfg = p.fileconfig.getconfig(node, cfg)
		test.excludes({ "/U_MSVC_STL_DESTRUCTOR_TOMBSTONES" }, msc.getcxxflags(filecfg))
	end


--
-- Check handling of sanitize.
--

	function suite.sharedflags_onSanitizeAddress()
		sanitize { "Address" }
		prepare()
		test.contains("/fsanitize=address", msc.getcflags(cfg))
		test.contains("/fsanitize=address", msc.getcxxflags(cfg))
	end

	function suite.sharedflags_onSanitizeFuzzer()
		sanitize { "Fuzzer" }
		prepare()
		test.contains("/fsanitize=fuzzer", msc.getcflags(cfg))
		test.contains("/fsanitize=fuzzer", msc.getcxxflags(cfg))
	end

	function suite.sharedflags_onSanitizeAddressFuzzer()
		sanitize { "Address", "Fuzzer" }
		prepare()
		test.contains({ "/fsanitize=address", "/fsanitize=fuzzer" }, msc.getcflags(cfg))
		test.contains({ "/fsanitize=address", "/fsanitize=fuzzer" }, msc.getcxxflags(cfg))
	end


--
-- Check handling of debugging support.
--

	function suite.ldflags_onSymbols()
		symbols "On"
		prepare()
		test.contains("/DEBUG", msc.getldflags(cfg))
	end


--
-- Check handling warnings and errors.
--

	function suite.cflags_OnNoWarnings()
		warnings "Off"
		prepare()
		test.contains("/W0", msc.getcflags(cfg))
	end

	function suite.cflags_OnHighWarnings()
		warnings "High"
		prepare()
		test.contains("/W4", msc.getcflags(cfg))
	end

	function suite.cflags_OnExtraWarnings()
		warnings "Extra"
		prepare()
		test.contains("/W4", msc.getcflags(cfg))
	end

	function suite.cflags_OnEverythingWarnings()
		warnings "Everything"
		prepare()
		test.contains("/Wall", msc.getcflags(cfg))
	end

	function suite.cflags_OnFatalWarningsViaAPI()
		fatalwarnings { "All" }
		prepare()
		test.contains("/WX", msc.getcflags(cfg))
	end

	function suite.cflags_onSpecificWarnings()
		enablewarnings { "enable" }
		disablewarnings { "disable" }
		fatalwarnings { "fatal" }
		prepare()
		test.contains({ '/w1"enable"', '/wd"disable"', '/we"fatal"' }, msc.getcflags(cfg))
	end

	function suite.ldflags_OnFatalWarningsViaAPI()
		linkerfatalwarnings { "All" }
		prepare()
		test.contains("/WX", msc.getldflags(cfg))
	end

--
-- Check handling externalwarnings.
--

	function suite.cflags_onNoExternalWarnings()
		externalwarnings "Off"
		prepare()
		test.contains("/external:W0", msc.getcflags(cfg))
	end

	function suite.cflags_onHighExternalWarnings()
		externalwarnings "High"
		prepare()
		test.contains("/external:W4", msc.getcflags(cfg))
	end

	function suite.cflags_onExtraExternalWarnings()
		externalwarnings "Extra"
		prepare()
		test.contains("/external:W4", msc.getcflags(cfg))
	end


--
-- Check handling externalanglebrackets.
--

	function suite.cflags_onExternalAngleBrackets()
		externalanglebrackets "On"
		prepare()
		test.contains("/external:anglebrackets", msc.getcflags(cfg))
	end


--
-- Check handling externalincludedirs.
--

	function suite.cflags_onExternalIncludeDirs()
		externalincludedirs { "/usr/local/include" }
		prepare()
		test.contains("/I/usr/local/include", msc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs))
		test.isequal({
			{ flag = '/I', value = '/usr/local/include' },
		}, msc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs))
	end

	function suite.cflags_onVs2008ExternalIncludeDirs()
		p.action.set("vs2008")
		externalincludedirs { "/usr/local/include" }
		prepare()
		test.contains("/I/usr/local/include", msc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs))
		test.isequal({
			{ flag = '/I', value = '/usr/local/include' },
		}, msc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs))
	end

	function suite.cflags_onVs2022ExternalIncludeDirs()
		p.action.set("vs2022")
		externalincludedirs { "/usr/local/include" }
		prepare()
		test.contains("/external:W3", msc.getsharedflags(cfg))
		test.contains("/external:I/usr/local/include", msc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs))
		test.isequal({
			{ flag = '/external:I', value = '/usr/local/include' },
		}, msc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs))
	end

	function suite.supportsExternalIncludeDirs_onV141()
		toolset "v141"
		prepare()
		test.isfalse(msc.supportsExternalIncludeDirs(cfg))
	end

	function suite.supportsExternalIncludeDirs_onV142()
		toolset "v142"
		prepare()
		test.istrue(msc.supportsExternalIncludeDirs(cfg))
	end

--
-- Check handling includedirsafter.
--

function suite.cflags_onIncludeDirsAfter()
	includedirsafter { "/usr/local/include" }
	prepare()
	test.contains("/I/usr/local/include", msc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
	test.isequal({
		{ flag = '/I', value = '/usr/local/include' },
	}, msc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
end

function suite.cflags_onVs2008IncludeDirsAfter()
	p.action.set("vs2008")
	includedirsafter { "/usr/local/include" }
	prepare()
	test.contains("/I/usr/local/include", msc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
	test.isequal({
		{ flag = '/I', value = '/usr/local/include' },
	}, msc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
end

function suite.cflags_onVs2022IncludeDirsAfter()
	p.action.set("vs2022")
	includedirsafter { "/usr/local/include" }
	prepare()
	test.contains("/external:W3", msc.getsharedflags(cfg))
	test.contains("/external:I/usr/local/include", msc.getincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
	test.isequal({
		{ flag = '/external:I', value = '/usr/local/include' },
	}, msc.getstructuredincludedirs(cfg, cfg.includedirs, cfg.externalincludedirs, cfg.frameworkdirs, cfg.includedirsafter))
end


--
-- Check handling of library search paths.
--

	function suite.libdirs_onLibdirs()
		libdirs { "../libs" }
		prepare()
		test.contains('/LIBPATH:"../libs"', msc.getLibraryDirectories(cfg))
	end


--
-- Check handling of forced includes.
--

	function suite.forcedIncludeFiles()
		forceincludes { "include/sys.h" }
		prepare()
		test.contains('/FIinclude/sys.h', msc.getforceincludes(cfg))
	end

--
-- Check handling of cdialect.
--

	function suite.cdialectC11()
		cdialect "C11"
		prepare()
		test.contains('/std:c11', msc.getcflags(cfg))
	end

	function suite.cdialectC17()
		cdialect "C17"
		prepare()
		test.contains('/std:c17', msc.getcflags(cfg))
	end

	function suite.cdialectC23()
		cdialect "C23"
		prepare()
		test.contains('/std:clatest', msc.getcflags(cfg))
	end

--
-- Check handling of cppdialect.
--

	function suite.cppdialectCpp14()
		cppdialect "C++14"
		prepare()
		test.contains('/std:c++14', msc.getcxxflags(cfg))
	end

	function suite.cppdialectCpp17()
		cppdialect "C++17"
		prepare()
		test.contains('/std:c++17', msc.getcxxflags(cfg))
	end

	function suite.cppdialectCpp20()
		cppdialect "C++20"
		prepare()
		test.contains('/std:c++20', msc.getcxxflags(cfg))
	end

	function suite.cppdialectCpp23()
		cppdialect "C++23"
		prepare()
		test.contains('/std:c++23preview', msc.getcxxflags(cfg))
	end

	function suite.cppdialectCpp26()
		cppdialect "C++26"
		prepare()
		test.contains('/std:c++latest', msc.getcxxflags(cfg))
	end

	function suite.cppdialectCppLatest()
		cppdialect "C++latest"
		prepare()
		test.contains('/std:c++latest', msc.getcxxflags(cfg))
	end

--
-- Check handling of compileas.
--

	function suite.compileasC()
		compileas "C"
		prepare()
		test.contains('/TC', msc.getsharedflags(cfg))
	end

	function suite.compileasCPP()
		compileas "C++"
		prepare()
		test.contains('/TP', msc.getsharedflags(cfg))
	end

--
-- Check handling of floating point modifiers.
--

	function suite.cflags_onFloatingPointFast()
		floatingpoint "Fast"
		prepare()
		test.contains("/fp:fast", msc.getcflags(cfg))
	end

	function suite.cflags_onFloatingPointStrict()
		floatingpoint "Strict"
		prepare()
		test.contains("/fp:strict", msc.getcflags(cfg))
	end

	function suite.cflags_onFloatingPointPrecise()
		floatingpoint "Precise"
		prepare()
		test.contains("/fp:precise", msc.getcflags(cfg))
	end

	function suite.cflags_onSSE()
		vectorextensions "SSE"
		prepare()
		test.contains("/arch:SSE", msc.getcflags(cfg))
	end

	function suite.cflags_onSSE2()
		vectorextensions "SSE2"
		prepare()
		test.contains("/arch:SSE2", msc.getcflags(cfg))
	end

	function suite.cflags_onSSE4_2()
		vectorextensions "SSE4.2"
		prepare()
		test.contains("/arch:SSE2", msc.getcflags(cfg))
	end


	function suite.cflags_onAVX()
		vectorextensions "AVX"
		prepare()
		test.contains("/arch:AVX", msc.getcflags(cfg))
	end

	function suite.cflags_onAVX2()
		vectorextensions "AVX2"
		prepare()
		test.contains("/arch:AVX2", msc.getcflags(cfg))
	end

	function suite.cflags_onAVX512()
		vectorextensions "AVX512"
		prepare()
		test.contains("/arch:AVX512", msc.getcflags(cfg))
	end


--
-- Check the defines and undefines.
--

	function suite.defines()
		defines "DEF"
		prepare()
		p.escaper(p.quote)
		test.contains({ '/D"DEF"' }, msc.getdefines(cfg.defines, cfg))
		p.escaper()
		test.contains({ '/DDEF' }, msc.getdefines(cfg.defines, cfg))
	end

	function suite.definesVar()
		defines "DEF=42"
		prepare()
		p.escaper(p.quote)
		test.contains({ '/D"DEF=42"' }, msc.getdefines(cfg.defines, cfg))
		p.escaper()
		test.contains({ '/DDEF=42' }, msc.getdefines(cfg.defines, cfg))
	end

	function suite.definesStringVar()
		defines 'DEF="Hello world"'
		prepare()
		p.escaper(p.quote)
		test.contains({ '/D"DEF=\\"Hello world\\""' }, msc.getdefines(cfg.defines, cfg))
		p.escaper()
		test.contains({ '/DDEF="Hello world"' }, msc.getdefines(cfg.defines, cfg))
	end

	function suite.undefines()
		undefines "UNDEF"
		prepare()
		p.escaper(p.quote)
		test.contains({ '/U"UNDEF"' }, msc.getundefines(cfg.undefines))
		p.escaper()
		test.contains({ '/UUNDEF' }, msc.getundefines(cfg.undefines))
	end


--
-- Check compilation options.
--

	function suite.cflags_onNoMinimalRebuild()
		minimalrebuild "Off"
		prepare()
		test.contains("/Gm-", msc.getcflags(cfg))
	end

	function suite.cflags_onMultiProcessorCompile()
		multiprocessorcompile "On"
		prepare()
		test.contains("/MP", msc.getcflags(cfg))
	end


--
-- Check handling of C++ language features.
--

	function suite.cxxflags_onExceptions()
		exceptionhandling "on"
		prepare()
		test.contains("/EHsc", msc.getcxxflags(cfg))
	end

	function suite.cxxflags_onSEH()
		exceptionhandling "SEH"
		prepare()
		test.contains("/EHa", msc.getcxxflags(cfg))
	end

	function suite.cxxflags_onNoExceptions()
		exceptionhandling "Off"
		prepare()
		test.missing("/EHsc", msc.getcxxflags(cfg))
	end

	function suite.cxxflags_onNoRTTI()
		rtti "Off"
		prepare()
		test.contains("/GR-", msc.getcxxflags(cfg))
	end

--
-- Check entrypoint linker options.
--

	function suite.ldflags_entrypoint_windows()
		kind "WindowedApp"
		entrypoint "main2"
		prepare()
		test.contains("/SUBSYSTEM:WINDOWS", msc.getldflags(cfg))
		test.contains("/ENTRY:main2", msc.getldflags(cfg))
	end
	function suite.ldflags_entrypoint_console()
		kind "ConsoleApp"
		entrypoint "main2"
		prepare()
		test.contains("/SUBSYSTEM:CONSOLE", msc.getldflags(cfg))
		test.contains("/ENTRY:main2", msc.getldflags(cfg))
	end
	function suite.ldflags_entrypoint_other()
		entrypoint "main2"
		prepare()
		test.contains("/SUBSYSTEM:NATIVE", msc.getldflags(cfg))
		test.contains("/ENTRY:main2", msc.getldflags(cfg))
	end

--
-- Check handling of additional linker options.
--

	function suite.ldflags_onOmitDefaultLibrary()
		nodefaultlib "On"
		prepare()
		test.contains("/NODEFAULTLIB", msc.getldflags(cfg))
	end

	function suite.ldflags_onNoIncrementalLink()
		incrementallink "Off"
		prepare()
		test.contains("/INCREMENTAL:NO", msc.getldflags(cfg))
	end

	function suite.ldflags_onNoManifest()
		manifest "Off"
		prepare()
		test.contains("/MANIFEST:NO", msc.getldflags(cfg))
	end

	function suite.ldflags_onDLL()
		kind "SharedLib"
		prepare()
		test.contains("/DLL", msc.getldflags(cfg))
	end

	function suite.ldflags_onProfile()
		kind "ConsoleApp"
		profile "On"
		prepare()
		test.contains("/PROFILE", msc.getldflags(cfg))
	end

	function suite.ldflags_onNoProfile()
		kind "ConsoleApp"
		profile "Off"
		prepare()
		test.missing("/PROFILE", msc.getldflags(cfg))
	end

	function suite.ldflags_onProfileInvalidKind()
		kind "StaticLib"
		profile "On"
		prepare()
		test.missing("/PROFILE", msc.getldflags(cfg))
	end

	function suite.ldflags_wholearchive()
		system "windows"
		links { "MyProject2" }
		wholearchive { "kernel32", "MyProject2" }
		project "MyProject2"
		system "windows"
		kind "StaticLib"
		prepare()
		test.isequal({"/NOLOGO", "/DLL", "/WHOLEARCHIVE:kernel32", "/WHOLEARCHIVE:bin/Debug/MyProject2.lib"}, msc.getldflags(cfg))
	end

--
-- Check handling of CLR settings.
--

	function suite.cflags_onClrOn()
		clr "On"
		prepare()
		test.contains("/clr", msc.getcflags(cfg))
	end

	function suite.cflags_onClrUnsafe()
		clr "Unsafe"
		prepare()
		test.contains("/clr", msc.getcflags(cfg))
	end

	function suite.cflags_onClrSafe()
		clr "Safe"
		prepare()
		test.contains("/clr:safe", msc.getcflags(cfg))
	end

	function suite.cflags_onClrPure()
		clr "Pure"
		prepare()
		test.contains("/clr:pure", msc.getcflags(cfg))
	end


--
-- Check handling of character set switches
--

	function suite.cflags_onCharSetDefault()
		prepare()
		test.contains('/D_UNICODE', msc.getdefines(cfg.defines, cfg))
	end

	function suite.cflags_onCharSetUnicode()
		characterset "Unicode"
		prepare()
		test.contains('/D_UNICODE', msc.getdefines(cfg.defines, cfg))
	end

	function suite.cflags_onCharSetMBCS()
		characterset "MBCS"
		prepare()
		test.contains('/D_MBCS', msc.getdefines(cfg.defines, cfg))
	end

	function suite.cflags_onCharSetASCII()
		characterset "ASCII"
		prepare()
		test.excludes({'/D_MBCS', '/D_UNICODE'}, msc.getdefines(cfg.defines, cfg))
	end


--
-- Check handling of system search paths.
--

	function suite.libDirs_onSysLibDirs()
		syslibdirs { "/usr/local/lib" }
		prepare()
		test.contains('/LIBPATH:"/usr/local/lib"', msc.getLibraryDirectories(cfg))
	end

--
-- Check handling of ignore default libraries
--

	function suite.ignoreDefaultLibraries_WithExtensions()
		ignoredefaultlibraries { "lib1.lib" }
		prepare()
		test.contains('/NODEFAULTLIB:lib1.lib', msc.getldflags(cfg))
	end

	function suite.ignoreDefaultLibraries_WithoutExtensions()
		ignoredefaultlibraries { "lib1" }
		prepare()
		test.contains('/NODEFAULTLIB:lib1.lib', msc.getldflags(cfg))
	end


--
-- Check handling of shared C/C++ flags.
--

	function suite.mixedToolFlags_onCFlags()
		fatalwarnings "All"
		prepare()
		test.isequal({ "/WX" }, msc.getcflags(cfg))
	end

	function suite.mixedToolFlags_onCxxFlags()
		fatalwarnings "All"
		prepare()
		test.isequal({ "/WX", "/EHsc" }, msc.getcxxflags(cfg))
	end


--
-- Check handling of Run-Time Library flags.
--

	function suite.cflags_onStaticRuntime()
		staticruntime "On"
		prepare()
		test.isequal({ "/MT" }, msc.getcflags(cfg))
	end

	function suite.cflags_onDynamicRuntime()
		staticruntime "Off"
		prepare()
		test.isequal({ "/MD" }, msc.getcflags(cfg))
	end

	function suite.cflags_onStaticRuntimeAndDebug()
		staticruntime "On"
		runtime "Debug"
		prepare()
		test.isequal({ "/MTd" }, msc.getcflags(cfg))
	end

	function suite.cflags_onDynamicRuntimeAndDebug()
		staticruntime "Off"
		runtime "Debug"
		prepare()
		test.isequal({ "/MDd" }, msc.getcflags(cfg))
	end

	function suite.cflags_onStaticRuntimeAndSymbols()
		staticruntime "On"
		symbols "On"
		prepare()
		test.isequal({ "/MTd", "/Z7" }, msc.getcflags(cfg))
	end

	function suite.cflags_onDynamicRuntimeAndSymbols()
		staticruntime "Off"
		symbols "On"
		prepare()
		test.isequal({ "/MDd", "/Z7" }, msc.getcflags(cfg))
	end

	function suite.cflags_onDynamicRuntimeAndReleaseAndSymbols()
		staticruntime "Off"
		runtime "Release"
		symbols "On"
		prepare()
		test.isequal({ "/MD", "/Z7" }, msc.getcflags(cfg))
	end

	function suite.cflags_onDynamicDebuggingOn()
		dynamicdebugging "On"
		prepare()
		test.contains("/dynamicdeopt", msc.getcflags(cfg))
	end

	function suite.cxxflags_onDynamicDebuggingOn()
		dynamicdebugging "On"
		prepare()
		test.contains("/dynamicdeopt", msc.getcxxflags(cfg))
	end

	function suite.cflags_onDynamicDebuggingOff()
		dynamicdebugging "Off"
		prepare()
		test.excludes("/dynamicdeopt", msc.getcflags(cfg))
	end

	function suite.cxxflags_onDynamicDebuggingOff()
		dynamicdebugging "Off"
		prepare()
		test.excludes("/dynamicdeopt", msc.getcxxflags(cfg))
	end

	function suite.linkerflags_onDynamicDebuggingOn()
		dynamicdebugging "On"
		prepare()
		test.contains("/dynamicdeopt", msc.getldflags(cfg))
	end

	function suite.linkerflags_onDynamicDebuggingOff()
		dynamicdebugging "Off"
		prepare()
		test.excludes("/dynamicdeopt", msc.getldflags(cfg))
	end


--
-- On emits /DYNAMICBASE for executables.
--

	function suite.ldflags_onHardenAslrOn_consoleApp()
		system "Windows"
		kind "ConsoleApp"
		hardenaslr "On"
		prepare()
		test.contains("/DYNAMICBASE", msc.getldflags(cfg))
	end


--
-- Off emits /DYNAMICBASE:NO for executables.
--

	function suite.ldflags_onHardenAslrOff_consoleApp()
		system "Windows"
		kind "ConsoleApp"
		hardenaslr "Off"
		prepare()
		test.contains("/DYNAMICBASE:NO", msc.getldflags(cfg))
	end


--
-- Default emits no ASLR linker flags.
--

	function suite.ldflags_onHardenAslrDefault_consoleApp()
		system "Windows"
		kind "ConsoleApp"
		hardenaslr "Default"
		prepare()
		test.excludes({ "/DYNAMICBASE", "/DYNAMICBASE:NO" }, msc.getldflags(cfg))
	end


--
-- On emits /DYNAMICBASE for shared libraries.
--

	function suite.ldflags_onHardenAslrOn_sharedLib()
		system "Windows"
		kind "SharedLib"
		hardenaslr "On"
		prepare()
		test.contains("/DYNAMICBASE", msc.getldflags(cfg))
	end


--
-- On emits no ASLR linker flags for static libraries.
--

	function suite.ldflags_onHardenAslrOn_staticLib()
		system "Windows"
		kind "StaticLib"
		hardenaslr "On"
		prepare()
		test.excludes({ "/DYNAMICBASE", "/DYNAMICBASE:NO" }, msc.getldflags(cfg))
	end
