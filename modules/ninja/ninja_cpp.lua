--
-- ninja_cpp.lua
-- Define the ninja cpp functionality
-- Author: Nick Clark
-- Copyright (c) 2025-2026 Jess Perkins and the Premake project
--

	local p = premake
	local ninja = p.modules.ninja

	local tree = p.tree
	local project = p.project
	local config = p.config
	local fileconfig = p.fileconfig

	p.modules.ninja.cpp = {}
	local m = p.modules.ninja.cpp

	m.elements = {}

	m.elements.project = function(prj)
		return {
			ninja.header,
			m.rules,
			m.configurations,
			m.buildTargets,
			m.projectPhonies,
		}
	end

--
-- Generate a Ninja project build file.
--

	function m.generate(prj)
		p.callArray(m.elements.project, prj)
		_p("") -- Empty line at end of file

		-- Allow the garbage collector to clean up temporary state.
		for cfg in project.eachconfig(prj) do
			cfg._dependsOnTargets = nil
			cfg._hasPrebuild = nil
			cfg._customRuleOutputs = nil
			cfg._objectFiles = nil
			cfg._copyFiles = nil
		end
		prj._ninja_output_tracking = nil
	end

	function m.rules(prj)
		local rulesDone = {}

		for cfg in project.eachconfig(prj) do
			local toolset = ninja.gettoolset(cfg)
			local toolsetName = ninja.toolsetname(cfg)

			if not rulesDone[toolsetName] then
				m.ccrule(cfg, toolset)
				m.cxxrule(cfg, toolset)
				m.resourcerule(cfg, toolset)
				m.linkrule(cfg, toolset)
				m.pchrule(cfg, toolset)

				rulesDone[toolsetName] = true
			end
		end

		local firstCfg = project.getfirstconfig(prj)
		m.copyrule(firstCfg)
		m.prebuildcommandrule(firstCfg)
		m.prelinkcommandrule(firstCfg)
		m.postbuildcommandrule(firstCfg)
		m.customcommand(firstCfg)
		m.customrule(firstCfg, nil, prj)
	end

--
-- Convert an absolute path to be relative to the workspace root.
--

	local function wksRel(cfg, absPath)
		return path.getrelative(cfg.workspace.location, absPath)
	end


--
-- Build the path for a per-configuration event stamp target.
--

	local function eventTargetPath(cfg, suffix)
		return wksRel(cfg, cfg.objdir) .. "/" .. cfg.project.name .. "." .. suffix
	end


--
-- Format a list of implicit dependencies for a Ninja build edge.
--

	local function formatImplicitDeps(deps)
		if deps and #deps > 0 then
			return " | " .. table.concat(deps, " ")
		end
		return ""
	end


--
-- Emit a C or C++ compilation rule for a toolset.
--

	local function emitCompileRule(cfg, toolset, lang)
		toolset = toolset or ninja.gettoolset(cfg)
		local toolsetName = ninja.toolsetname(cfg)
		local isCxx = (lang == "cxx")
		local tool = toolset.gettoolname(cfg, isCxx and "cxx" or "cc")
		local rulePrefix = isCxx and "cxx" or "cc"
		local flagsVar = isCxx and "$cxxflags" or "$cflags"
		local mscLangFlag = isCxx and "/Tp" or "/Tc"
		local descLang = isCxx and "C++" or "C"

		_p("rule %s_%s", rulePrefix, toolsetName)
		if toolset == p.tools.msc then
			_p("  command = %s %s /nologo /showIncludes -c %s$in /Fo$out", tool, flagsVar, mscLangFlag)
			_p("  deps = msvc")
		else
			_p("  command = %s %s -c $in -o $out -MD -MF $out.d", tool, flagsVar)
			_p("  deps = gcc")
			_p("  depfile = $out.d")
		end
		_p("  description = Compiling %s source $in", descLang)
		_p("")
	end

	function m.ccrule(cfg, toolset)
		emitCompileRule(cfg, toolset, "cc")
	end

	function m.cxxrule(cfg, toolset)
		emitCompileRule(cfg, toolset, "cxx")
	end

	function m.resourcerule(cfg, toolset)
		toolset = toolset or ninja.gettoolset(cfg)
		local toolsetName = ninja.toolsetname(cfg)
		local rcname = toolset.gettoolname(cfg, "rc")

		_p("rule rc_%s", toolsetName)

		if toolset == p.tools.msc then
			_p("  command = %s /nologo /fo$out $in $resflags", rcname)
		else
			_p("  command = %s -i $in -o $out $resflags", rcname)
		end

		_p("  description = Compiling resource $in")
		_p("")
	end

	function m.linkrule(cfg, toolset)
		toolset = toolset or ninja.gettoolset(cfg)
		local toolsetName = ninja.toolsetname(cfg)

		if toolset == p.tools.msc then
			local arname = toolset.gettoolname(cfg, "ar")
			_p("rule ar_%s", toolsetName)
			_p("  command = %s $in /nologo -OUT:$out", arname)
			_p("  description = Archiving static library $out")
			_p("")

			local ldname = toolset.gettoolname(cfg, iif(cfg.language == "C", "cc", "cxx"))
			_p("rule link_%s", toolsetName)
			_p("  command = %s $in $links /link $ldflags /nologo /out:$out", ldname)
			_p("  description = Linking target $out")
			_p("")
		else
			local arname = toolset.gettoolname(cfg, "ar")
			_p("rule ar_%s", toolsetName)
			_p("  command = %s -rcs $out $in", arname)
			_p("  description = Archiving static library $out")
			_p("")

			local ldname = toolset.gettoolname(cfg, iif(cfg.language == "C", "cc", "cxx"))
			_p("rule link_%s", toolsetName)
			_p("  command = %s -o $out $in $links $ldflags", ldname)
			_p("  description = Linking target $out")
			_p("")
		end
	end

	function m.pchrule(cfg, toolset)
		toolset = toolset or ninja.gettoolset(cfg)
		local toolsetName = ninja.toolsetname(cfg)
		local pchname = toolset.gettoolname(cfg, cfg.language == "C" and "cc" or "cxx")

		_p("rule pch_%s", toolsetName)
		if toolset == p.tools.msc then
			-- MSVC: /Yc creates the PCH, /Fp specifies output, /Fo specifies obj output
			_p("  command = %s /nologo /Yc$pchheader /Fp$out /Fo$objdir/ $cflags /c $in", pchname)
			_p("  description = Generating precompiled header $pchheader")
		else
			-- GCC/Clang: compile header as C or C++ header
			local headerType = iif(cfg.language == "C", "c-header", "c++-header")
			_p("  command = %s -x %s $cflags -o $out -MD -MF $out.d -c $in", pchname, headerType)
			_p("  description = Generating precompiled header $in")
			_p("  depfile = $out.d")
		end
		_p("")
	end

	function m.copyrule(cfg, toolset)
		_p("rule copy")
		if os.shell() == "cmd" then
			_p('  command = cmd /V:ON /C "set "out=$out" && for %%I in ($in) do copy /B /Y "%%~fI" "!out:/=\\!""')
		else
			_p(os.translateCommands("  command = {COPYFILE} $in $out"))
		end
		_p("  description = Copying file $in to $out")
		_p("")
	end

--
-- Emit a Ninja rule that invokes a single command variable.
--

	local function emitCommandRule(name, varName, description)
		_p("rule %s", name)
		_p("  command = $%s", varName)
		_p("  description = %s", description)
		_p("")
	end

	function m.prebuildcommandrule(cfg, toolset)
		emitCommandRule("prebuild", "prebuildcommands", "Running pre-build commands")
	end

	function m.prelinkcommandrule(cfg, toolset)
		emitCommandRule("prelink", "prelinkcommands", "Running pre-link commands")
	end

	function m.postbuildcommandrule(cfg, toolset)
		emitCommandRule("postbuild", "postbuildcommands", "Running post-build commands")
	end

	function m.customcommand(cfg, toolset)
		emitCommandRule("custom", "customcommand", "Running custom command: $customcommand")
	end

	function m.customrule(cfg, toolset, prj)
		if not prj.rules or #prj.rules == 0 then
			return
		end

		for _, ruleName in ipairs(prj.rules) do
			local rule = p.global.getRule(ruleName)
			if rule then
				local ruleNameEscaped = ruleName:gsub("[^%w_]", "_"):lower()
				_p("rule %s", ruleNameEscaped)
				_p("  command = $%s_command", ruleNameEscaped)
				_p("  description = $%s_description", ruleNameEscaped)
				_p("")
			end
		end
	end

	local function kindHasOutputFile(kind)
		return kind == p.STATICLIB or kind == p.SHAREDLIB or kind == p.CONSOLEAPP or kind == p.WINDOWSAPP
	end

	local function gatherDepTargets(cfg)
		local depTargets = {}
		for _, depname in ipairs(cfg.dependson) do
			local depprj = p.workspace.findproject(cfg.workspace, depname)
			if depprj then
				local depcfg = project.getconfig(depprj, cfg.buildcfg, cfg.platform)
				if depcfg then
					-- Dependency hierarchy is as follows:
					-- 1) If the dependent config has post-build commands, depend on the post-build target
					-- 2) If the dependent config produces an output file (exe/dll/lib), depend on that
					-- 3) If the dependent config has pre-link commands, depend on the pre-link target
					-- 4) If the dependent config has pre-build commands, depend on the pre-build target

					if depcfg.postbuildcommands and #depcfg.postbuildcommands > 0 then
						table.insert(depTargets, eventTargetPath(depcfg, "postbuild"))
					elseif kindHasOutputFile(depcfg.kind) then
						table.insert(depTargets, wksRel(cfg, depcfg.buildtarget.directory) .. "/" .. depcfg.buildtarget.name)
					elseif depcfg.prelinkcommands and #depcfg.prelinkcommands > 0 then
						table.insert(depTargets, eventTargetPath(depcfg, "prelinkevents"))
					elseif depcfg.prebuildcommands and #depcfg.prebuildcommands > 0 then
						table.insert(depTargets, eventTargetPath(depcfg, "prebuild"))
					end
				end
			end
		end
		return depTargets
	end

	function m.buildDependsOnTarget(cfg)
		if not cfg.dependson or #cfg.dependson == 0 then
			return nil
		end

		local depTargets = gatherDepTargets(cfg)

		if #depTargets == 0 then
			return nil
		end

		return depTargets
	end

	function m.configurations(prj)
		for cfg in project.eachconfig(prj) do
			_p("# Configuration: %s", ninja.key(cfg))
			_p("")

			m.configurationVariables(cfg)

			local depsTargets = m.buildDependsOnTarget(cfg)
			cfg._dependsOnTargets = depsTargets

			m.buildFiles(cfg)
			m.linkTarget(cfg)

			_p("")
		end
	end

	function m.configurationVariables(cfg)
		local toolset = ninja.gettoolset(cfg)

		local cflags = m.getCFlags(cfg, toolset)
		if #cflags > 0 then
			_p("cflags_%s = %s", ninja.key(cfg), table.concat(cflags, " "))
		end

		local cxxflags = m.getCxxFlags(cfg, toolset)
		if #cxxflags > 0 then
			_p("cxxflags_%s = %s", ninja.key(cfg), table.concat(cxxflags, " "))
		end

		local ldflags = m.getLdFlags(cfg, toolset)
		if #ldflags > 0 then
			_p("ldflags_%s = %s", ninja.key(cfg), table.concat(ldflags, " "))
		end

		local links = toolset.getlinks(cfg)
		if #links > 0 then
			_p("links_%s = %s", ninja.key(cfg), table.concat(links, " "))
		end

		_p("objdir_%s = %s", ninja.key(cfg), project.getrelative(cfg.project, cfg.objdir))
		_p("targetdir_%s = %s", ninja.key(cfg), project.getrelative(cfg.project, cfg.buildtarget.directory))
		_p("target_%s = %s", ninja.key(cfg), cfg.buildtarget.name)

		_p("")
	end

	local function getCompileAsFlag(filecfg, toolset)
		if filecfg and filecfg.compileas and toolset and toolset.shared and toolset.shared.compileas then
			if p.languages.isc(filecfg.compileas) then
				return toolset.shared.compileas["C"]
			elseif p.languages.iscpp(filecfg.compileas) then
				return toolset.shared.compileas["C++"]
			end
		end
		return nil
	end

--
-- Compute compiler flags for a configuration or per-file configuration.
--

	local function computeFlags(cfg, filecfg, toolset, isCxx)
		toolset = toolset or ninja.gettoolset(cfg)
		local activeCfg = filecfg and p.fileconfig.proxy(cfg, filecfg) or cfg
		local toolFlags = isCxx and toolset.getcxxflags(activeCfg) or toolset.getcflags(activeCfg)

		if filecfg then
			local compileasFlag = getCompileAsFlag(filecfg, toolset)
			if compileasFlag then
				toolFlags = table.filter(toolFlags, function(flag) return flag ~= compileasFlag end)
			end
		end

		local escaper = p.escaper(p.quote)
		local definesList = filecfg and table.join(cfg.defines, filecfg.defines) or cfg.defines
		local undefinesList = filecfg and table.join(cfg.undefines, filecfg.undefines) or cfg.undefines
		local includedirsList = filecfg and table.join(cfg.includedirs, filecfg.includedirs) or cfg.includedirs
		local extIncludedirsList = filecfg and table.join(cfg.externalincludedirs, filecfg.externalincludedirs) or cfg.externalincludedirs
		local frameworkdirsList = filecfg and table.join(cfg.frameworkdirs, filecfg.frameworkdirs) or cfg.frameworkdirs
		local includedirsAfterList = filecfg and table.join(cfg.includedirsafter, filecfg.includedirsafter) or cfg.includedirsafter
		local forceincludesList = filecfg and table.join(cfg.forceincludes, filecfg.forceincludes) or cfg.forceincludes
		local buildopts = filecfg and table.join(cfg.buildoptions, filecfg.buildoptions) or cfg.buildoptions

		local forceincludeCfg = activeCfg
		if filecfg then
			forceincludeCfg = { project = cfg.project, workspace = cfg.workspace, forceincludes = forceincludesList }
		end

		local flags = table.join(
			toolFlags,
			toolset.getdefines(definesList, activeCfg),
			toolset.getundefines(undefinesList),
			toolset.getincludedirs(activeCfg, includedirsList, extIncludedirsList, frameworkdirsList, includedirsAfterList),
			toolset.getforceincludes(forceincludeCfg),
			buildopts
		)
		p.escaper(escaper)

		return flags
	end

	function m.getCFlags(cfg, toolset)
		return computeFlags(cfg, nil, toolset, false)
	end

	function m.getFileCFlags(cfg, filecfg, toolset)
		return computeFlags(cfg, filecfg, toolset, false)
	end

	function m.getCxxFlags(cfg, toolset)
		return computeFlags(cfg, nil, toolset, true)
	end

	function m.getFileCxxFlags(cfg, filecfg, toolset)
		return computeFlags(cfg, filecfg, toolset, true)
	end

	function m.hasPerFileConfiguration(cfg, filecfg, rule)
		if not filecfg then
			return false
		end

		local toolset = ninja.gettoolset(cfg)
		if not rule or rule == "cc" then
			if table.concat(computeFlags(cfg, nil, toolset, false), " ") ~= table.concat(computeFlags(cfg, filecfg, toolset, false), " ") then
				return true
			end
		end

		if not rule or rule == "cxx" then
			if table.concat(computeFlags(cfg, nil, toolset, true), " ") ~= table.concat(computeFlags(cfg, filecfg, toolset, true), " ") then
				return true
			end
		end

		return false
	end

	function m.getLdFlags(cfg, toolset)
		local flags = {}
		toolset = toolset or ninja.gettoolset(cfg)

		local toolFlags = toolset.getldflags(cfg)
		flags = table.join(flags, toolFlags)

		local linkopts = cfg.linkoptions or {}
		flags = table.join(flags, linkopts)

		local libdirs = toolset.getLibraryDirectories(cfg)
		flags = table.join(flags, libdirs)

		local sections = toolset.getsections(cfg)
		flags = table.join(flags, sections)

		if toolset.getrunpathdirs then
			local runpathdirs = table.join(cfg.runpathdirs, config.getsiblingtargetdirs(cfg))
			local rpaths = toolset.getrunpathdirs(cfg, runpathdirs)
			flags = table.join(flags, rpaths)
		end

		return flags
	end

	function m.getPchPath(cfg)
		if not cfg.pchheader or cfg.enablepch == p.OFF then
			return nil
		end

		local toolset = ninja.gettoolset(cfg)
		local objdir = path.getrelative(cfg.project.location, cfg.objdir)

		if toolset == p.tools.msc then
			return objdir .. "/" .. path.getbasename(cfg.pchheader) .. ".pch"
		else
			local pch = toolset.getpch and toolset.getpch(cfg)
			if pch then
				return objdir .. "/" .. path.getname(pch) .. ".gch"
			else
				return objdir .. "/" .. path.getbasename(cfg.pchheader) .. ".h.gch"
			end
		end
	end

	function m.buildPch(cfg)
		if not cfg.pchheader or cfg.enablepch == p.OFF then
			return nil
		end

		local toolset = ninja.gettoolset(cfg)
		local toolsetName = ninja.toolsetname(cfg)
		local pchPath = m.getPchPath(cfg)
		local depfile = pchPath .. ".d"

		if not pchPath then
			return nil
		end

		local implicitDeps = ""
		if cfg._dependsOnTargets then
			implicitDeps = " | " .. table.concat(cfg._dependsOnTargets, " ")
		end

		if toolset == p.tools.msc then
			local pchSource = cfg.pchsource
			if not pchSource then
				return nil
			end

			local relPath = path.getrelative(cfg.workspace.location, pchSource)
			local objdir = path.getrelative(cfg.workspace.location, cfg.objdir)
			local objFile = objdir .. "/" .. path.getbasename(pchSource) .. ".obj"

			local wksRelPchPath = path.getrelative(cfg.workspace.location, path.join(cfg.project.location, pchPath))

			_p("build %s | %s: pch_%s %s%s", wksRelPchPath, objFile, toolsetName, relPath, implicitDeps)
			_p("  pchheader = %s", cfg.pchheader)
			_p("  objdir = %s", objdir)
			if cfg.language == "C" then
				_p("  cflags = $cflags_%s", ninja.key(cfg))
			else
				_p("  cflags = $cxxflags_%s", ninja.key(cfg))
			end

			return wksRelPchPath
		else
			local pch = toolset.getpch(cfg)
			local relPath

			if pch then
				-- pch is workspace-relative because ninja.getrelative is active when this runs
				relPath = pch
			else
				relPath = cfg.pchheader
			end

			local wksRelPchPath = path.getrelative(cfg.workspace.location, path.join(cfg.project.location, pchPath))
			local wksRelPchDepPath = path.getrelative(cfg.workspace.location, path.join(cfg.project.location, depfile))

			_p("build %s | %s: pch_%s %s%s", wksRelPchPath, wksRelPchDepPath, toolsetName, relPath, implicitDeps)

			if cfg.language == "C" then
				_p("  cflags = $cflags_%s", ninja.key(cfg))
				_p("  depfile = %s", wksRelPchDepPath)
			else
				_p("  cflags = $cxxflags_%s", ninja.key(cfg))
				_p("  depfile = %s", wksRelPchDepPath)
			end

			return wksRelPchPath
		end
	end

--
-- Classify a project file into its Ninja build role.
--

	function m.classifyFile(cfg, node, filecfg, toolset)
		if not filecfg or filecfg.buildaction == "None" or filecfg.excludefrombuild then
			return { kind = "skip" }
		end

		toolset = toolset or ninja.gettoolset(cfg)
		if cfg.pchsource and node.abspath == cfg.pchsource and toolset == p.tools.msc then
			return { kind = "skip" }
		end

		local rule = p.global.getRuleForFile(node.abspath, cfg.project.rules or {})
		if rule then
			return { kind = "custom_rule", rule = rule }
		end

		if filecfg.buildcommands and #filecfg.buildcommands > 0 and
		   filecfg.buildoutputs and #filecfg.buildoutputs > 0 then
			return { kind = "custom_build" }
		end

		if filecfg.buildaction == "Copy" then
			return { kind = "copy" }
		end

		local compileRule = nil
		local compileasFlag = nil

		if filecfg.compileas and filecfg.compileas ~= "Default" then
			if p.languages.isc(filecfg.compileas) then
				compileRule = "cc"
				compileasFlag = getCompileAsFlag(filecfg, toolset)
			elseif p.languages.iscpp(filecfg.compileas) then
				compileRule = "cxx"
				compileasFlag = getCompileAsFlag(filecfg, toolset)
			end
		elseif filecfg.buildaction == "Compile" then
			compileRule = p.languages.isc(cfg.language) and "cc" or "cxx"
		else
			if path.iscfile(node.abspath) then
				compileRule = "cc"
			elseif path.iscppfile(node.abspath) then
				compileRule = "cxx"
			end
		end

		if compileRule then
			return { kind = "compile", rule = compileRule, compileasFlag = compileasFlag }
		end

		return { kind = "skip" }
	end

--
-- Resolve the build outputs produced by compiling a source file.
--

	local function resolveBuildOutputs(cfg, node, filecfg, info)
		if info.kind ~= "compile" then
			return nil
		end

		local toolset = ninja.gettoolset(cfg)
		local objdir = wksRel(cfg, cfg.objdir)
		local objname = filecfg.objname or path.getbasename(node.abspath)
		local objext = toolset.gettooloutputext("cc")
		local objFile = objdir .. "/" .. objname .. objext

		local implicitOutputs = {}
		local assemblyFile
		if toolset.getassemblyflags and toolset.getassemblyoutput then
			local assemblyCfg = filecfg.generateassembly and filecfg or cfg
			assemblyFile = toolset.getassemblyoutput(assemblyCfg, objFile)
			if assemblyFile then
				table.insert(implicitOutputs, assemblyFile)
			end
		end

		return {
			objFile = objFile,
			assemblyFile = assemblyFile,
			implicitOutputs = implicitOutputs,
		}
	end


--
-- Resolve the compiler flags and variable binding for a compiled source file.
--

	local function resolveCompileFlags(cfg, filecfg, info, outputs, usePch, baseFlags)
		local toolset = ninja.gettoolset(cfg)
		local rule = info.rule
		local isCxx = (rule == "cxx")
		local extraFlags = {}

		if info.compileasFlag then
			table.insert(extraFlags, info.compileasFlag)
		end

		if toolset.getassemblyflags then
			local assemblyCfg = filecfg.generateassembly and filecfg or cfg
			local assemblyFile = outputs and outputs.assemblyFile
			table.insertflat(extraFlags, toolset.getassemblyflags(assemblyCfg, assemblyFile and p.quoted(assemblyFile)))
		end

		if usePch then
			if toolset == p.tools.msc then
				table.insert(extraFlags, "/Yu" .. cfg.pchheader)
				local pchPath = m.getPchPath(cfg)
				if pchPath then
					table.insert(extraFlags, "/Fp" .. wksRel(cfg, path.join(cfg.project.location, pchPath)))
				end
			else
				local pch = toolset.getpch(cfg)
				if pch then
					local pchPlaceholder = wksRel(cfg, cfg.objdir) .. "/" .. path.getname(pch)
					local pchDir = path.getdirectory(pch)
					if pchDir and pchDir ~= "" and pchDir ~= "." then
						table.insert(extraFlags, "-I " .. pchDir)
					end
					table.insert(extraFlags, "-include " .. pchPlaceholder)
				end
			end
		end

		local fileFlags = computeFlags(cfg, filecfg, toolset, isCxx)
		local base = baseFlags and baseFlags[rule] or table.concat(computeFlags(cfg, nil, toolset, isCxx), " ")
		local hasPerFileConfig = (table.concat(fileFlags, " ") ~= base)

		if hasPerFileConfig then
			table.insertflat(fileFlags, extraFlags)
		end

		return {
			flagKey = isCxx and "cxxflags" or "cflags",
			varName = (isCxx and "cxxflags_" or "cflags_") .. ninja.key(cfg),
			flags = fileFlags,
			extraFlags = extraFlags,
			hasPerFileConfig = hasPerFileConfig,
		}
	end

--
-- Emit the Ninja build edge and flags for a compiled source file.
--

	local function emitCompileBuild(ctx, item)
		local cfg = ctx.cfg
		local info = item.info
		local outputs = item.outputs
		local relPath = wksRel(cfg, item.node.abspath)
		local usePch = cfg.pchheader and cfg.enablepch ~= p.OFF and item.filecfg.enablepch ~= p.OFF

		local deps = {}
		if usePch and ctx.pchFile then
			table.insert(deps, ctx.pchFile)
		end
		if ctx.prebuildTarget then
			table.insert(deps, ctx.prebuildTarget)
		end
		if cfg._customRuleOutputs then
			for _, output in ipairs(cfg._customRuleOutputs) do
				table.insert(deps, output)
			end
		end
		if cfg._dependsOnTargets then
			for _, target in ipairs(cfg._dependsOnTargets) do
				table.insert(deps, target)
			end
		end

		local implicitDeps = formatImplicitDeps(deps)
		local implicitOutput = (#outputs.implicitOutputs > 0) and (" | " .. table.concat(outputs.implicitOutputs, " ")) or ""

		_p("build %s%s: %s_%s %s%s", outputs.objFile, implicitOutput, info.rule, ctx.toolsetName, relPath, implicitDeps)

		local flagInfo = resolveCompileFlags(cfg, item.filecfg, info, outputs, usePch, ctx.baseFlags)
		if flagInfo.hasPerFileConfig then
			if #flagInfo.flags > 0 then
				_p("  %s = %s", flagInfo.flagKey, table.concat(flagInfo.flags, " "))
			end
		elseif #flagInfo.extraFlags > 0 then
			_p("  %s = $%s %s", flagInfo.flagKey, flagInfo.varName, table.concat(flagInfo.extraFlags, " "))
		else
			_p("  %s = $%s", flagInfo.flagKey, flagInfo.varName)
		end
	end

	function m.buildFiles(cfg)
		local tr = project.getsourcetree(cfg.project)
		local toolset = ninja.gettoolset(cfg)
		local objList = {}
		local copyList = {}
		local pchFile = m.buildPch(cfg)

		local prebuildTarget = m.buildPreBuildEvents(cfg)
		cfg._hasPrebuild = (prebuildTarget ~= nil)

		cfg.project._ninja_output_tracking = cfg.project._ninja_output_tracking or {}
		local outputTracking = cfg.project._ninja_output_tracking
		cfg._customRuleOutputs = cfg._customRuleOutputs or {}

		local customItems = {}
		local fileItems = {}

		tree.traverse(tr, {
			onleaf = function(node, depth)
				local filecfg = fileconfig.getconfig(node, cfg)
				local info = m.classifyFile(cfg, node, filecfg, toolset)
				if info.kind == "custom_rule" or info.kind == "custom_build" then
					table.insert(customItems, { node = node, filecfg = filecfg, info = info })
				elseif info.kind == "copy" or info.kind == "compile" then
					table.insert(fileItems, { node = node, filecfg = filecfg, info = info })
				end
			end
		}, false, 1)

		for _, item in ipairs(customItems) do
			if item.info.kind == "custom_rule" then
				local customRuleFile = m.checkCustomRuleFile(cfg, item.node, item.filecfg, outputTracking)
				if customRuleFile and customRuleFile.outputs then
					for _, output in ipairs(customRuleFile.outputs) do
						table.insert(cfg._customRuleOutputs, output)
						if path.islinkable(output) then
							table.insert(objList, output)
						end
					end
				end
			else
				local outputs = m.buildCustomFile(cfg, item.node, item.filecfg, outputTracking)
				if outputs then
					local shouldLink = (item.filecfg.linkbuildoutputs ~= false)
					for _, output in ipairs(outputs) do
						table.insert(cfg._customRuleOutputs, output)
						if shouldLink and path.islinkable(output) then
							table.insert(objList, output)
						end
					end
				end
			end
		end

		local ctx = {
			cfg = cfg,
			toolset = toolset,
			toolsetName = ninja.toolsetname(cfg),
			pchFile = pchFile,
			prebuildTarget = prebuildTarget,
			baseFlags = {
				cc = table.concat(computeFlags(cfg, nil, toolset, false), " "),
				cxx = table.concat(computeFlags(cfg, nil, toolset, true), " "),
			},
		}

		for _, item in ipairs(fileItems) do
			if item.info.kind == "copy" then
				local output = m.buildCopyFile(cfg, item.node, item.filecfg)
				if output then
					table.insert(copyList, output)
					if item.filecfg.linkbuildoutputs ~= false and path.islinkable(output) then
						table.insert(objList, output)
					end
				end
			else
				local outputs = resolveBuildOutputs(cfg, item.node, item.filecfg, item.info)
				item.outputs = outputs
				table.insert(objList, outputs.objFile)
				emitCompileBuild(ctx, item)
			end
		end

		-- If there is a PCH and this is MSVC, make sure the PCH obj is in the object list
		if pchFile and toolset == p.tools.msc then
			local pchObjFile = wksRel(cfg, cfg.objdir) .. "/" .. path.getbasename(cfg.pchsource) .. ".obj"
			table.insert(objList, 1, pchObjFile)
		end

		cfg._objectFiles = objList
		cfg._copyFiles = copyList
	end

	function m.objectFile(cfg, node, filecfg)
		local info = m.classifyFile(cfg, node, filecfg)
		local outputs = resolveBuildOutputs(cfg, node, filecfg, info)
		return outputs and outputs.objFile or nil
	end

	function m.buildFile(cfg, node, filecfg, objFile, pchFile, prebuildTarget)
		local toolset = ninja.gettoolset(cfg)
		local info = m.classifyFile(cfg, node, filecfg, toolset)
		if info.kind ~= "compile" then
			return
		end

		local outputs = resolveBuildOutputs(cfg, node, filecfg, info)
		outputs.objFile = objFile

		local ctx = {
			cfg = cfg,
			toolset = toolset,
			toolsetName = ninja.toolsetname(cfg),
			pchFile = pchFile,
			prebuildTarget = prebuildTarget,
		}

		emitCompileBuild(ctx, {
			node = node,
			filecfg = filecfg,
			info = info,
			outputs = outputs,
		})
	end

	local function trackOutput(outputTracking, cfg, outputs)
		local alreadyGenerated = false
		if outputTracking then
			for _, output in ipairs(outputs) do
				if outputTracking[output] then
					alreadyGenerated = true
					break
				end
			end
		end

		if alreadyGenerated then
			return true
		end

		if outputTracking then
			for _, output in ipairs(outputs) do
				outputTracking[output] = outputTracking[output] or {}
				table.insert(outputTracking[output], ninja.key(cfg))
			end
		end

		return alreadyGenerated
	end

	local function touchCommand(file)
		return os.translateCommands("{TOUCH} \"" .. file .. "\"")
	end

	local function buildCommandString(cmds, message, touchFile)
		local shell = os.shell()

		local allcmds = table.deepcopy(cmds)
		if message then
			table.insert(allcmds, 1, os.translateCommands('{ECHO} "' .. message .. '"'))
		end

		if touchFile then
			table.insert(allcmds, touchCommand(touchFile))
		end

		if shell == "posix" then
			return "sh -c '" .. table.concat(allcmds, " && ") .. "'"
		elseif shell == "cmd" then
			local joined = table.concat(allcmds, " && ")
			-- Escape double quotes
			joined = joined:gsub('"', '^"')
			return "cmd /C \"" .. joined .. "\""
		else
			return table.concat(allcmds, " && ")
		end
	end

	function m.checkCustomRuleFile(cfg, node, filecfg, outputTracking)
		if not cfg.project.rules or #cfg.project.rules == 0 then
			return nil
		end

		local rule = p.global.getRuleForFile(node.abspath, cfg.project.rules)
		if not rule then
			return nil
		end

		local environ = table.shallowcopy(filecfg.environ)

		if rule.propertydefinition then
			p.rule.prepareEnvironment(rule, environ, cfg)
			p.rule.prepareEnvironment(rule, environ, filecfg)
		end

		local shadowContext = p.context.extent(rule, environ)

		local buildoutputs = shadowContext.buildoutputs
		local buildmessage = shadowContext.buildmessage
		local buildcommands = shadowContext.buildcommands
		local buildinputs = shadowContext.buildinputs

		if not buildoutputs or #buildoutputs == 0 then
			return nil
		end

		local outputs = {}
		for _, output in ipairs(buildoutputs) do
			local absOutput = path.getabsolute(path.join(cfg.project.basedir, output))
			local relOutput = path.getrelative(cfg.workspace.location, absOutput)
			table.insert(outputs, relOutput)
		end

		local alreadyGenerated = trackOutput(outputTracking, cfg, outputs)
		if alreadyGenerated then
			return { outputs = outputs }
		end

		local relPath = path.getrelative(cfg.workspace.location, node.abspath)
		local ruleNameEscaped = rule.name:gsub("[^%w_]", "_"):lower()

		local deps = ""
		if buildinputs and #buildinputs > 0 then
			local depList = {}
			for _, dep in ipairs(buildinputs) do
				local absDep = path.getabsolute(path.join(cfg.project.basedir, dep))
				local relDep = path.getrelative(cfg.workspace.location, absDep)
				table.insert(depList, relDep)
			end
			if #depList > 0 then
				deps = " | " .. table.concat(depList, " ")
			end
		end

		if cfg._dependsOnTargets and not cfg._hasPrebuild then
			if deps == "" then
				deps = " |"
			end
			deps = deps .. " " .. table.concat(cfg._dependsOnTargets, " ")
		end

		local commands = {}
		if buildcommands then
			local translatedCommands = os.translateCommandsAndPaths(buildcommands, cfg.workspace.basedir, cfg.workspace.location)
			for _, cmd in ipairs(translatedCommands) do
				table.insert(commands, cmd)
			end
		end

		local commandStr = buildCommandString(commands, nil, nil)

		local messageStr = buildmessage or ("Processing " .. node.name)

		_p("build %s: %s %s%s", table.concat(outputs, " "), ruleNameEscaped, relPath, deps)
		_p("  %s_command = %s", ruleNameEscaped, commandStr)
		_p("  %s_description = %s", ruleNameEscaped, messageStr)

		return { outputs = outputs }
	end

	function m.buildCustomFile(cfg, node, filecfg, outputTracking)
		if not filecfg.buildcommands or #filecfg.buildcommands == 0 then
			return nil
		end

		if not filecfg.buildoutputs or #filecfg.buildoutputs == 0 then
			return nil
		end

		local relPath = path.getrelative(cfg.workspace.location, node.abspath)

		local outputs = {}
		for _, output in ipairs(filecfg.buildoutputs) do
			local absOutput = path.getabsolute(path.join(cfg.project.basedir, output))
			local relOutput = path.getrelative(cfg.workspace.location, absOutput)
			table.insert(outputs, relOutput)
		end

		local alreadyGenerated = trackOutput(outputTracking, cfg, outputs)
		if alreadyGenerated then
			return outputs
		end

		local deps = ""
		if filecfg.buildinputs and #filecfg.buildinputs > 0 then
			local depList = {}
			for _, dep in ipairs(filecfg.buildinputs) do
				local absDep = path.getabsolute(path.join(cfg.project.basedir, dep))
				local relDep = path.getrelative(cfg.workspace.location, absDep)
				table.insert(depList, relDep)
			end
			if #depList > 0 then
				deps = " | " .. table.concat(depList, " ")
			end
		end

		-- Add dependson targets if they exist and no prebuild (prebuild already has the dep)
		-- Use pre-computed dependency targets if available, otherwise compute them inline
		local hasPrebuild = cfg._hasPrebuild
		if not hasPrebuild then
			hasPrebuild = #cfg.prebuildcommands > 0 or cfg.prebuildmessage
		end

		if not hasPrebuild then
			local depTargets = cfg._dependsOnTargets
			if not depTargets and cfg.dependson and #cfg.dependson > 0 then
				depTargets = gatherDepTargets(cfg)
			end

			if depTargets then
				if deps == "" then
					deps = " |"
				end
				for _, depTarget in ipairs(depTargets) do
					deps = deps .. " " .. depTarget
				end
			end
		end

		local commands = os.translateCommandsAndPaths(filecfg.buildcommands, cfg.workspace.basedir, cfg.workspace.location)
		local cmdStr = buildCommandString(commands, nil, nil)

		_p("build %s: custom %s%s", table.concat(outputs, " "), relPath, deps)
		_p("  customcommand = %s", cmdStr)

		if filecfg.buildmessage then
			_p("  description = %s", filecfg.buildmessage)
		end

		return outputs
	end

	function m.buildCopyFile(cfg, node, filecfg)
		local relPath = path.getrelative(cfg.workspace.location, node.abspath)
		local targetdir = path.getrelative(cfg.workspace.location, cfg.buildtarget.directory)
		local output = targetdir .. "/" .. node.name

		_p("build %s: copy %s", output, relPath)

		return output
	end

	function m.linkTarget(cfg)
		local hasPostBuild = #cfg.postbuildcommands > 0 or cfg.postbuildmessage
		if not cfg._objectFiles or #cfg._objectFiles == 0 then
			if hasPostBuild then
				m.buildPostBuildEvents(cfg, nil)
			end
			return
		end

		local toolset = ninja.gettoolset(cfg)
		local toolsetName = ninja.toolsetname(cfg)
		local targetPath = wksRel(cfg, cfg.buildtarget.directory) .. "/" .. cfg.buildtarget.name
		local prelinkTarget = m.buildPreLinkEvents(cfg, cfg._objectFiles)
		local rule = iif(cfg.kind == p.STATICLIB, "ar", "link")

		local deps = config.getlinks(cfg, "siblings", "fullpath")
		local depTargets = cfg._dependsOnTargets
		if not depTargets and cfg.dependson and #cfg.dependson > 0 then
			depTargets = gatherDepTargets(cfg)
		end

		local unlinkedCopies = {}
		if cfg._copyFiles then
			for _, copyFile in ipairs(cfg._copyFiles) do
				if not table.contains(cfg._objectFiles, copyFile) then
					table.insert(unlinkedCopies, copyFile)
				end
			end
		end

		local implicitDepsList = {}
		for _, dep in ipairs(deps) do
			table.insert(implicitDepsList, dep)
		end
		if depTargets then
			for _, depTarget in ipairs(depTargets) do
				table.insert(implicitDepsList, depTarget)
			end
		end
		if prelinkTarget then
			table.insert(implicitDepsList, prelinkTarget)
		end
		for _, copyFile in ipairs(unlinkedCopies) do
			table.insert(implicitDepsList, copyFile)
		end

		local implicitDeps = formatImplicitDeps(implicitDepsList)
		local implicitoutputs = {}

		if cfg.system == p.WINDOWS and cfg.kind == p.SHAREDLIB then
			local baseName = cfg.buildtarget.name:gsub("%.[^%.]+$", "")
			local targetDir = wksRel(cfg, cfg.buildtarget.directory)
			if toolset == p.tools.msc or (toolset == p.tools.clang and toolset.linker == "link") then
				table.insert(implicitoutputs, targetDir .. "/" .. baseName .. ".exp")
			end
			if cfg.useimportlib ~= p.OFF then
				table.insert(implicitoutputs, targetDir .. "/" .. baseName .. ".lib")
			end
		end

		local implicitOutStr = (#implicitoutputs > 0) and (" | " .. table.concat(implicitoutputs, " ")) or ""
		_p("build %s%s: %s_%s %s%s", targetPath, implicitOutStr, rule, toolsetName, table.concat(cfg._objectFiles, " "), implicitDeps)

		if cfg.kind ~= p.STATICLIB then
			_p("  ldflags = $ldflags_%s", ninja.key(cfg))
			local links = toolset.getlinks(cfg)
			if #links > 0 then
				_p("  links = $links_%s", ninja.key(cfg))
			end
		end

		if cfg.kind == p.SHAREDLIB then
			_p("  restat = 1")
		end

		if hasPostBuild then
			m.buildPostBuildEvents(cfg, targetPath)
		end
	end

--
-- Emit a pre-build, pre-link, or post-build event edge.
--

	local function emitBuildEvent(cfg, suffix, ruleName, varName, cmds, message, explicitDeps, implicitDeps)
		local hasMessage = (message ~= nil)
		local hasCommands = (#cmds > 0)
		if not hasMessage and not hasCommands then
			return nil
		end

		local target = eventTargetPath(cfg, suffix)
		local translated = hasCommands and os.translateCommandsAndPaths(cmds, cfg.workspace.basedir, cfg.workspace.location) or {}
		local cmdstr = buildCommandString(translated, message, target)

		local depStr = ""
		if explicitDeps then
			depStr = " " .. explicitDeps
		end
		if implicitDeps ~= "" then
			depStr = depStr .. implicitDeps
		end

		_p("build %s: %s%s", target, ruleName, depStr)
		_p("  %s = %s", varName, cmdstr)
		return target
	end

	function m.buildPreBuildEvents(cfg)
		local implicitDeps = formatImplicitDeps(cfg._dependsOnTargets)
		return emitBuildEvent(cfg, "prebuild", "prebuild", "prebuildcommands", cfg.prebuildcommands, cfg.prebuildmessage, nil, implicitDeps)
	end

	function m.buildPreLinkEvents(cfg, objectFiles)
		local objDeps = (objectFiles and #objectFiles > 0) and table.concat(objectFiles, " ") or nil
		return emitBuildEvent(cfg, "prelinkevents", "prelink", "prelinkcommands", cfg.prelinkcommands, cfg.prelinkmessage, objDeps, "")
	end

	function m.buildPostBuildEvents(cfg, targetPath)
		local implicitDeps = targetPath and (" | " .. targetPath) or formatImplicitDeps(table.join(cfg._copyFiles or {}, cfg._customRuleOutputs or {}, cfg._dependsOnTargets or {}))
		emitBuildEvent(cfg, "postbuild", "postbuild", "postbuildcommands", cfg.postbuildcommands, cfg.postbuildmessage, nil, implicitDeps)
	end

--
-- Return the final target path used by phony targets for a configuration.
--

	local function cfgPhonyTarget(cfg)
		local hasPostBuild = #cfg.postbuildcommands > 0 or cfg.postbuildmessage
		if hasPostBuild then
			return eventTargetPath(cfg, "postbuild")
		end
		return wksRel(cfg, cfg.buildtarget.directory) .. "/" .. cfg.buildtarget.name
	end

	function m.buildTargets(prj)
		_p("# Build targets")
		_p("")

		for cfg in project.eachconfig(prj) do
			_p("build %s: phony %s", ninja.key(cfg), cfgPhonyTarget(cfg))
		end

		_p("")
	end

	function m.projectPhonies(prj)
		_p("# Project phony targets")
		_p("")

		local firstCfg = project.getfirstconfig(prj)
		if firstCfg then
			_p("build %s: phony %s", prj.name, cfgPhonyTarget(firstCfg))
		end

		_p("")
	end
