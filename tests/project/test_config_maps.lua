--
-- tests/project/test_config_maps.lua
-- Test mapping from workspace to project configurations.
-- Copyright (c) 2012-2014 Jess Perkins and the Premake project
--

	local suite = test.declare("project_config_maps")


--
-- Setup and teardown
--

	local wks, prj, cfg

	function suite.setup()
		wks = workspace("MyWorkspace")
		configurations { "Debug", "Release" }
	end

	local function prepare(buildcfg, platform)
		prj = wks.projects[1]
		cfg = test.getconfig(prj, buildcfg or "Debug", platform)
	end


--
-- When no configuration is specified in the project, the workspace
-- settings should map directly to a configuration object.
--

	function suite.workspaceConfig_onNoProjectConfigs()
		project ("MyProject")
		prepare()
		test.isequal("Debug", cfg.buildcfg)
	end


--
-- If a project configuration mapping exists, it should be taken into
-- account when fetching the configuration object.
--

	function suite.appliesCfgMapping_onBuildCfgMap()
		project ("MyProject")
		configmap { ["Debug"] = "Development" }
		prepare()
		test.isequal("Development", cfg.buildcfg)
	end

	function suite.appliesCfgMapping_onPlatformMap()
		platforms { "Shared", "Static" }
		project ("MyProject")
		configmap { ["Shared"] = "DLL" }
		prepare("Debug", "Shared")
		test.isequal("DLL", cfg.platform)
	end



--
-- If a configuration mapping exists, can also use the mapped value
-- to fetch the configuration.
--

	function suite.fetchesMappedCfg_onBuildCfgMap()
		project ("MyProject")
		configmap { ["Debug"] = "Development" }
		prepare("Development")
		test.isequal("Development", cfg.buildcfg)
	end

	function suite.fetchesMappedCfg_onPlatformMap()
		platforms { "Shared", "Static" }
		project ("MyProject")
		configmap { ["Shared"] = "DLL" }
		prepare("Debug", "DLL")
		test.isequal("DLL", cfg.platform)
	end


--
-- If the specified configuration has been removed from the project,
-- then nil should be returned.
--

	function suite.returnsNil_onRemovedBuildCfg()
		project ("MyProject")
		removeconfigurations { "Debug" }
		prepare()
		test.isnil(cfg)
	end

	function suite.returnsNil_onRemovedPlatform()
		platforms { "Shared", "Static" }
		project ("MyProject")
		removeplatforms { "Shared" }
		prepare("Debug", "Shared")
		test.isnil(cfg)
	end


--
-- Check mapping from a buildcfg-platform tuple to a simple single
-- value platform configuration.
--

	function suite.canMap_tupleToSingle()
		platforms { "Win32", "Linux" }
		project ("MyProject")
		removeconfigurations "*"
		removeplatforms "*"
		configurations { "Debug Win32", "Release Win32", "Debug Linux", "Release Linux" }
		configmap {
			[{"Debug", "Win32"}] = "Debug Win32",
			[{"Debug", "Linux"}] = "Debug Linux",
			[{"Release", "Win32"}] = "Release Win32",
			[{"Release", "Linux"}] = "Release Linux"
		}
		prepare("Debug", "Linux")
		test.isequal("Debug Linux", cfg.buildcfg)
	end


--
-- Check mapping from a buildcfg-platform tuple to new project
-- configuration tuple.
--

	function suite.canMap_tupleToTuple()
		platforms { "Win32", "Linux" }
		project ("MyProject")
		removeconfigurations "*"
		removeplatforms "*"
		configurations { "Development", "Production" }
		platforms { "x86", "x86_64" }

		configmap {
			[{"Debug", "Win32"}] = { "Development", "x86" },
			[{"Debug", "Linux"}] = { "Development", "x86_64" },
			[{"Release", "Win32"}] = { "Production", "x86" },
			[{"Release", "Linux"}] = { "Production", "x86_64" },
		}
		prepare("Debug", "Linux")
		test.isequal({ "Development", "x86_64" }, { cfg.buildcfg, cfg.platform })
	end


--
-- A mapped value should not be mapped again if it is also the name of
-- another workspace configuration in the same map.
--

	function suite.mapsOnlyOnce_onBuildCfgMap()
		project ("MyProject")
		configmap { ["Debug"] = "Release", ["Release"] = "Debug" }
		prepare("Debug")
		test.isequal("Release", cfg.buildcfg)
		prepare("Release")
		test.isequal("Debug", cfg.buildcfg)
	end

	function suite.mapsOnlyOnce_onPlatformMap()
		platforms { "Shared", "Static" }
		project ("MyProject")
		configmap { ["Shared"] = "Static", ["Static"] = "Shared" }
		prepare("Debug", "Shared")
		test.isequal("Static", cfg.platform)
		prepare("Debug", "Static")
		test.isequal("Shared", cfg.platform)
	end

	function suite.mapsOnlyOnce_onTuples()
		platforms { "Win32", "Linux" }
		project ("MyProject")
		configmap {
			[{"Debug", "Win32"}] = { "Release", "Linux" },
			[{"Release", "Linux"}] = { "Debug", "Win32" },
		}
		prepare("Debug", "Win32")
		test.isequal({ "Release", "Linux" }, { cfg.buildcfg, cfg.platform })
		prepare("Release", "Linux")
		test.isequal({ "Debug", "Win32" }, { cfg.buildcfg, cfg.platform })
	end

	function suite.mapsBothNames_onSingleMap()
		platforms { "Shared", "Static" }
		project ("MyProject")
		configmap { ["Debug"] = "Development", ["Shared"] = "DLL" }
		prepare("Debug", "Shared")
		test.isequal({ "Development", "DLL" }, { cfg.buildcfg, cfg.platform })
	end


--
-- Separate configuration maps are still applied one after the other,
-- in script order.
--

	function suite.appliesMapsInOrder_onSeparateMaps()
		project ("MyProject")
		configmap { ["Debug"] = "Development" }
		configmap { ["Development"] = "Profile" }
		prepare("Debug")
		test.isequal("Profile", cfg.buildcfg)
	end


--
-- If more than one entry of a map matches, the most specific one should win.
--

	function suite.prefersExactName_overWildcard()
		project ("MyProject")
		configmap { ["*"] = "Other", ["Deb*"] = "Development", ["Release"] = "Production" }
		prepare("Release")
		test.isequal("Production", cfg.buildcfg)
		prepare("Debug")
		test.isequal("Development", cfg.buildcfg)
	end

	function suite.prefersTuple_overSingle()
		platforms { "Win32", "Linux" }
		project ("MyProject")
		configmap {
			["Debug"] = "Development",
			["Win32"] = "x86",
			[{"Debug", "Win32"}] = { "Production", "x86_64" },
		}
		prepare("Debug", "Win32")
		test.isequal({ "Production", "x86_64" }, { cfg.buildcfg, cfg.platform })
		prepare("Debug", "Linux")
		test.isequal({ "Development", "Linux" }, { cfg.buildcfg, cfg.platform })
	end


--
-- The closest match should not map a value a second time either.
--

	function suite.findClosestMatch_mapsOnlyOnce()
		platforms { "Win32", "Linux" }
		project ("MyProject")
		removeplatforms "*"
		platforms { "Embedded" }
		configmap { ["Debug"] = "Release", ["Release"] = "Debug" }
		prepare("Debug", "Embedded")
		cfg = premake.project.findClosestMatch(cfg.project, "Debug", "Win32")
		test.isequal({ "Release", "Embedded" }, { cfg.buildcfg, cfg.platform })
	end

	function suite.findClosestMatch_mapsFirstValue_onNoMatch()
		platforms { "Win32", "Linux" }
		project ("MyProject")
		configmap { ["Debug"] = "Development", ["Win32"] = "x86" }
		prepare("Debug", "Win32")
		cfg = premake.project.findClosestMatch(cfg.project, "Unknown", "Unknown")
		test.isequal({ "Development", "x86" }, { cfg.buildcfg, cfg.platform })
	end


--
-- To allow some measure of global configuration, config maps that are contained
-- in configuration blocks are allowed to bubble up to the project level.
--

	function suite.canBubbleUp_onConfiguration()
		platforms { "XCUA", "XCUB" }

		filter { "platforms:CCU" }
		configmap { XCUA = "CCU", XCUB = "CCU" }

		project "MyProject"
		platforms { "CCU" }

		prepare("Debug", "XCUA")
		test.isequal({"Debug", "CCU"}, {cfg.buildcfg, cfg.platform})
	end
