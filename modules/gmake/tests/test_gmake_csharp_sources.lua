--
-- Verify that make prerequisites and the C# compiler see the same files.
--

	local suite = test.declare("gmake_csharp_sources")
	local p = premake
	local gmake = p.modules.gmake
	local wks

	function suite.setup()
		_TARGET_OS = "linux"
		wks = test.createWorkspace()
		language "C#"
		files { "common.cs", "%{cfg.buildcfg}/file.cs", "ignored.txt", "excluded.cs", "none.cs" }
		filter "files:excluded.cs"
			excludefrombuild "On"
		filter "files:none.cs"
			buildaction "None"
		filter {}
	end

	function suite.configSpecificDependencies()
		gmake.csSources(test.getproject(wks, 1), p.tools.dotnet)
		test.capture [[
ifneq (,$(filter debug,$(config)))
SOURCES += Debug/file.cs
endif
ifneq (,$(filter release,$(config)))
SOURCES += Release/file.cs
endif
SOURCES += common.cs
		]]
	end

	function suite.configSpecificResponseFile()
		local prj = test.getproject(wks, 1)
		gmake.csResponseRules(prj)
		test.capture [[
$(RESPONSE): MyProject.make | $(OBJDIR)
	@echo Generating response file
ifeq (posix,$(SHELLTYPE))
	$(SILENT) : > $(RESPONSE)
else
	$(SILENT) type nul > $(RESPONSE)
endif
ifneq (,$(filter debug,$(config)))
	@echo Debug/file.cs >> $(RESPONSE)
endif
ifneq (,$(filter release,$(config)))
	@echo Release/file.cs >> $(RESPONSE)
endif
	@echo common.cs >> $(RESPONSE)
		]]
	end
