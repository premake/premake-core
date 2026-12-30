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
