--
-- test_gmake_target_rules.lua
-- Validate the makefile target building rules.
-- (c) 2016-2017 Jess Perkins, Blizzard Entertainment and the Premake project
--

	local p = premake
	local suite = test.declare("gmake_target_rules")

	local p = premake
	local gmake = p.modules.gmake

	local project = p.project


--
-- Setup
--

	local wks, prj

	function suite.setup()
		wks, prj = test.createWorkspace()
	end

	local function prepare()
		local cfg = test.getconfig(prj, "Debug")
		gmake.cpp.allRules(cfg)
	end


--
-- Check the default, normal format of the rules.
--

	function suite.defaultRules()
		prepare()
		test.capture [[
all: $(TARGET)
	@:
		]]
	end


--
-- The clean rule should also remove the import library of a Windows shared
-- library.
--

	local function prepareClean()
		local cfg = test.getconfig(prj, "Debug")
		gmake.cpp.importLibrary(cfg)
		gmake.cpp.cleanRules(cfg)
	end

	function suite.cleanRules_onWindowsSharedLib()
		kind "SharedLib"
		system "Windows"
		implibdir "lib/%{cfg.buildcfg}"
		prepareClean()
		test.capture [[
IMPLIB = lib/Debug/MyProject.lib
clean:
	@echo Cleaning MyProject
ifeq (posix,$(SHELLTYPE))
	$(SILENT) rm -f  $(TARGET)
	$(SILENT) $(if $(IMPLIB),rm -f "$(IMPLIB)")
	$(SILENT) rm -rf $(GENERATED)
	$(SILENT) rm -rf $(OBJDIR)
else
	$(SILENT) if exist $(subst /,\\,$(TARGET)) del $(subst /,\\,$(TARGET))
	$(SILENT) $(if $(IMPLIB),if exist "$(subst /,\\,$(IMPLIB))" del "$(subst /,\\,$(IMPLIB))")
	$(SILENT) $(foreach f,$(subst /,\\,$(GENERATED)),if exist $(f) del /s /q $(f) >nul &)
	$(SILENT) if exist $(subst /,\\,$(OBJDIR)) rmdir /s /q $(subst /,\\,$(OBJDIR))
endif
		]]
	end

	function suite.importLibrary_isInConfiguration()
		local cfg = test.getconfig(prj, "Debug")
		test.contains(gmake.cpp.importLibrary, gmake.cpp.elements.configuration(cfg))
	end

	-- Only the DLLs of Release and Profile keep the import library: SameDll goes
	-- with Debug's own DLL, and Msc has its import library elsewhere.

	function suite.importLibrary_onSharedByConfigurations()
		p.escaper(gmake.esc)
		configurations { "Profile", "SameDll", "Msc" }
		kind "SharedLib"
		system "Windows"
		targetname "My [1]"
		implibdir "lib"
		filter "configurations:SameDll"
			targetdir "bin/Debug"
		filter "configurations:Msc"
			toolset "msc"
		gmake.cpp.importLibrary(test.getconfig(prj, "Debug"))
		test.capture [[
IMPLIB = $(if $(wildcard bin/Release/My\ \[1].dll bin/Profile/My\ \[1].dll),,lib/My [1].lib)
		]]
	end

	local function captureWithoutImportLibrary()
		test.capture [[
clean:
	@echo Cleaning MyProject
ifeq (posix,$(SHELLTYPE))
	$(SILENT) rm -f  $(TARGET)
	$(SILENT) rm -rf $(GENERATED)
	$(SILENT) rm -rf $(OBJDIR)
else
	$(SILENT) if exist $(subst /,\\,$(TARGET)) del $(subst /,\\,$(TARGET))
	$(SILENT) $(foreach f,$(subst /,\\,$(GENERATED)),if exist $(f) del /s /q $(f) >nul &)
	$(SILENT) if exist $(subst /,\\,$(OBJDIR)) rmdir /s /q $(subst /,\\,$(OBJDIR))
endif
		]]
	end

	function suite.cleanRules_onUseImportLibOff()
		kind "SharedLib"
		system "Windows"
		useimportlib "Off"
		prepareClean()
		captureWithoutImportLibrary()
	end

	function suite.cleanRules_onMsc()
		kind "SharedLib"
		system "Windows"
		toolset "msc"
		prepareClean()
		captureWithoutImportLibrary()
	end

	function suite.cleanRules_onWindowsStaticLib()
		kind "StaticLib"
		system "Windows"
		prepareClean()
		captureWithoutImportLibrary()
	end

	function suite.cleanRules_onLinuxSharedLib()
		kind "SharedLib"
		system "Linux"
		prepareClean()
		captureWithoutImportLibrary()
	end


--
-- Directory creation should tolerate a parallel build where another project
-- creates the same directory first.
--

	function suite.mkdirRules_onWindows()
		gmake.mkdirRules("$(TARGETDIR)")
		test.capture [[
$(TARGETDIR):
	@echo Creating $(TARGETDIR)
ifeq (posix,$(SHELLTYPE))
	$(SILENT) mkdir -p $(TARGETDIR)
else
	$(SILENT) mkdir $(subst /,\\,$(TARGETDIR)) 2>nul || if exist $(subst /,\\,$(TARGETDIR))\\NUL (exit /b 0) else (exit /b 1)
endif
		]]
	end


--
-- Check rules for an OS X Cocoa application.
--

	function suite.osxWindowedAppRules()
		system "MacOSX"
		kind "WindowedApp"
		prepare()
		test.capture [[
all: $(TARGET) $(dir $(TARGETDIR))PkgInfo $(dir $(TARGETDIR))Info.plist
	@:

$(dir $(TARGETDIR))PkgInfo:
$(dir $(TARGETDIR))Info.plist:
		]]
	end

--
-- Utility projects run build events without a binary target.
--

	function suite.utilityBuildEvents()
		kind "Utility"
		local cfg = test.getconfig(prj, "Debug")
		gmake.utility.initialize(cfg.project)
		gmake.utility.createFileTable(cfg.project)
		gmake.utility.allRules(cfg)
		test.capture [[
.PHONY: all
all: | prebuild
	$(PRELINKCMDS)
	$(POSTBUILDCMDS)
		]]
	end

	function suite.utilityFileWaitsForPrebuild()
		gmake.utility.outputFileRules(nil, {
			source = "input.txt",
			buildinputs = { "settings.txt" },
			buildoutputs = { "output.txt" },
		})
		test.capture [[
output.txt: input.txt settings.txt | prebuild
		]]
	end
