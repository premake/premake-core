---
-- tests/base/test_os.lua
-- Automated test suite for the new OS functions.
-- Copyright (c) 2008-2017 Jess Perkins and the Premake project
---

	local suite = test.declare("base_os")

	local cwd
	local real_io_open = io.open

	local tmpname = function()
		local p = os.tmpname()
		if p:startswith("\\") then
			p = "." .. p
		end
		os.remove(p) -- just needed on POSIX
		return p
	end

	local tmpfile = function()
		local p = tmpname()
		local f = assert(real_io_open(p, "w"))
		f:close()
		return p
	end

	local tmpdir = function()
		local p = tmpname()
		os.mkdir(p)
		return p
	end

	function suite.setup()
		cwd = os.getcwd()
		os.chdir(_TESTS_DIR)
	end

	function suite.teardown()
		os.chdir(cwd)
	end

	local function create_mock_os_getenv(map)
		return function (key) return map[key] end
	end

	local function get_LD_PATH_variable_name()
		if os.istarget("windows") then
			return 'PATH'
		elseif os.istarget("haiku") then
			return 'LIBRARY_PATH'
		elseif os.istarget("darwin") then
			return 'DYLD_LIBRARY_PATH'
		else
			return 'LD_LIBRARY_PATH'
		end
	end

	local function get_surrounded_env_path(dir)
		if os.istarget("windows") then
			return "c:\\anyPath;" .. path.getabsolute(dir) .. ";c:\\otherpath"
		else
			return "/any_path:" .. path.getabsolute(dir) .. ":/other_path"
		end
	end

--
-- os.findlib() tests
--

	function suite.findlib_FindSystemLib()
		if os.istarget("macosx") then
			-- macOS no longer stores system libraries on filesystem; see
			-- https://developer.apple.com/documentation/macos-release-notes/macos-big-sur-11_0_1-release-notes
		elseif os.istarget("windows") then
			test.istrue(os.findlib("user32"))
		elseif os.istarget("haiku") then
			test.istrue(os.findlib("root"))
		elseif os.istarget("bsd") and os.getversion().description == "OpenBSD" then
			-- OpenBSD doesn't have a 'libm.so' symlink like other systems,
			-- it only has the versioned files, 'libm.so.X.Y' which will
			-- change between versions of OpenBSD. os.findlib currently won't
			-- find these versioned files without the version info.

			-- libm should be '/usr/lib/libm.so.X.Y' find the exact filename
			-- and use that.
			local libms = os.matchfiles("/usr/lib/libm.so.*")
			test.isfalse(0 == #libms)
			test.istrue(os.findlib(path.getname(libms[1])))
		else
			test.istrue(os.findlib("m"))
		end
	end

	function suite.findlib_FailsOnBadLibName()
		test.isfalse(os.findlib("NoSuchLibraryAsThisOneHere"))
	end

	function suite.findlib_provided()
		test.isequal(path.getabsolute("folder/subfolder/lib"),
					 os.findlib("test", path.getabsolute("folder/subfolder/lib")))
	end

	function suite.findlib_frompath()
		local os_getenv = os.getenv
		os.getenv = create_mock_os_getenv({ [get_LD_PATH_variable_name()] = get_surrounded_env_path("folder/subfolder/lib") })

		test.isequal(path.getabsolute("folder/subfolder/lib"), os.findlib("test"))

		os.getenv = os_getenv
	end

	function suite.findheader_stdheaders()
		if not os.istarget("windows") and not os.istarget("macosx") then
			test.istrue(os.findheader("stdlib.h"))
		end
	end

	function suite.findheader_failure()
		test.isfalse(os.findheader("Knights/who/say/Ni.hpp"))
	end

	function suite.findheader_provided()
		test.isequal(path.getabsolute("folder/subfolder/include"),
					 os.findheader("test.h", path.getabsolute("folder/subfolder/include")))
	end

	function suite.findsubdirheader_provided_relative()
		local os_getenv = os.getenv
		os.getenv = create_mock_os_getenv({ [get_LD_PATH_variable_name()] = get_surrounded_env_path("folder/subfolder/lib") })

		test.isequal(path.getabsolute("folder/subfolder/include/testlib"), os.findsubdirheader("testlib2.h", "testlib"))

		os.getenv = os_getenv
	end

	function suite.findsubdirheader_failure()
		test.isfalse(os.findsubdirheader("Knights/who/say/Ni.hpp", "nonexistent"))
	end

	function suite.findsubdirheader_provided_absolute()
		test.isequal(path.getabsolute("folder/subfolder/include"),
					 os.findsubdirheader("test.h", path.getabsolute("folder/subfolder/include")))
	end

	function suite.findsubdirheader_mixed_with_empty()
		local os_getenv = os.getenv
		os.getenv = create_mock_os_getenv({ [get_LD_PATH_variable_name()] = get_surrounded_env_path("folder/subfolder/lib") })

		-- "testlib" finds testlib2.h; "" allows test.h to be found in the base include dir
		test.isequal(path.getabsolute("folder/subfolder/include/testlib"), os.findsubdirheader("testlib2.h", {"testlib", ""}))
		test.isequal(path.getabsolute("folder/subfolder/include"), os.findsubdirheader("test.h", {"testlib", ""}))

		os.getenv = os_getenv
	end

	function suite.findheader_frompath_lib()
		local os_getenv = os.getenv
		os.getenv = create_mock_os_getenv({ [get_LD_PATH_variable_name()] = get_surrounded_env_path("folder/subfolder/lib") })

		test.isequal(path.getabsolute("folder/subfolder/include"), os.findheader("test.h"))

		os.getenv = os_getenv
	end

	function suite.findheader_frompath_bin()
		local os_getenv = os.getenv
		os.getenv = create_mock_os_getenv({ [get_LD_PATH_variable_name()] = get_surrounded_env_path("folder/subfolder/bin") })

		test.isequal(path.getabsolute("folder/subfolder/include"), os.findheader("test.h"))

		os.getenv = os_getenv
	end

--
-- os.isfile() tests
--

	function suite.isfile_ReturnsTrue_OnExistingFile()
		test.istrue(os.isfile("_tests.lua"))
	end

	function suite.isfile_ReturnsFalse_OnNonexistantFile()
		test.isfalse(os.isfile("no_such_file.lua"))
	end

--
-- Files of 2 GB and more, whose size does not fit in 32 bits
--

	if os.ishost("windows") then
		local function with_large_file(callback)
			local filename = tmpname()
			os.executef('fsutil file createnew "%s" 2147483648 > nul', filename)
			local ok, err = pcall(callback, filename)
			os.remove(filename)
			if not ok then
				error(err, 0)
			end
		end

		function suite.isfile_ReturnsTrue_OnLargeFile()
			with_large_file(function(filename)
				test.istrue(os.isfile(filename))
			end)
		end

		function suite.stat_ReturnsSize_OnLargeFile()
			with_large_file(function(filename)
				local info = os.stat(filename)
				test.isnotnil(info)
				test.isequal(2147483648, info.size)
			end)
		end
	end

--
-- os.linkdir() and os.linkfile() tests
--

	function suite.linkdir()
		test.istrue(os.linkdir("folder/subfolder", "folder/subfolder2"))
		test.istrue(os.islink("folder/subfolder2"))
		test.istrue(os.rmdir("folder/subfolder2"))
		test.isfalse(os.islink("folder/subfolder2"))
	end

	function suite.linkfile()
		test.istrue(os.linkfile("folder/ok.lua", "folder/ok2.lua"))
		test.istrue(os.islink("folder/ok2.lua"))
		test.istrue(os.remove("folder/ok2.lua"))
		test.isfalse(os.islink("folder/ok2.lua"))
	end

--
-- os.mkdir() tests
--

	function suite.mkdir_ReturnsError_OnExistingFile()
		local filename = tmpfile()
		local ok, err = os.mkdir(filename)
		os.remove(filename)
		test.isnil(ok)
		test.isequal("string", type(err))
	end

--
-- os.matchdirs() tests
--

	function suite.matchdirs_skipsDottedDirs()
		local result = os.matchdirs("*")
		test.isfalse(table.contains(result, ".."))
	end



--
-- os.matchfiles() tests
--

	function suite.matchfiles_OnNonRecursive()
		local result = os.matchfiles("*.lua")
		test.istrue(table.contains(result, "_tests.lua"))
		test.isfalse(table.contains(result, "folder/ok.lua"))
	end

	function suite.matchfiles_Recursive()
		local result = os.matchfiles("**.lua")
		test.istrue(table.contains(result, "folder/ok.lua"))
	end

	function suite.matchfiles_SkipsDotDirs_OnRecursive()
		local result = os.matchfiles("**.lua")
		test.isfalse(table.contains(result, ".svn/text-base/testfx.lua.svn-base"))
	end

	function suite.matchfiles_OnSubfolderMatch()
		local result = os.matchfiles("**/subfolder/*")
		test.istrue(table.contains(result, "folder/subfolder/hello.txt"))
		test.isfalse(table.contains(result, "premake4.lua"))
	end

	function suite.matchfiles_OnDotSlashPrefix()
		local result = os.matchfiles("./**.lua")
		test.istrue(table.contains(result, "folder/ok.lua"))
	end

	function suite.matchfiles_OnImplicitEndOfString()
		local result = os.matchfiles("folder/*.lua")
		test.istrue(table.contains(result, "folder/ok.lua"))
		test.isfalse(table.contains(result, "folder/ok.lua.2"))
	end

	function suite.matchfiles_OnLeadingDotSlashWithPath()
		local result = os.matchfiles("./folder/*.lua")
		test.istrue(table.contains(result, "folder/ok.lua"))
	end

	function suite.matchfiles_OnDottedFile()
		local result = os.matchfiles("base/.*")
		test.istrue(table.contains(result, "base/.testDotFile"))
	end

	function suite.matchfiles_onComboSearch()
		local result = os.matchfiles("folder/**/*.txt")
		test.istrue(table.contains(result, "folder/subfolder/hello.txt"))
	end

	function suite.matchfiles_onSymbolicLink()
		if os.istarget("macosx")
			or os.istarget("linux")
			or os.istarget("solaris")
			or os.istarget("bsd")
		then
			os.execute("cd folder && ln -s subfolder symlinkfolder && cd ..")
			local result = os.matchfiles("folder/**/*.txt")
			os.execute("rm folder/symlinkfolder")
			premake.modules.self_test.print(table.tostring(result))
			test.istrue(table.contains(result, "folder/symlinkfolder/hello.txt"))
		end
	end


--
-- os.pathsearch() tests
--

	function suite.pathsearch_ReturnsNil_OnNotFound()
		test.istrue(os.pathsearch("nosuchfile", "aaa;bbb;ccc") == nil)
	end

	function suite.pathsearch_ReturnsPath_OnFound()
		test.isequal(_TESTS_DIR, os.pathsearch("_tests.lua", _TESTS_DIR))
	end

	function suite.pathsearch_FindsFile_OnComplexPath()
		test.isequal(_TESTS_DIR, os.pathsearch("_tests.lua", "aaa;" .. _TESTS_DIR .. ";bbb"))
	end

	function suite.pathsearch_NilPathsAllowed()
		test.isequal(_TESTS_DIR, os.pathsearch("_tests.lua", nil, _TESTS_DIR, nil))
	end


--
-- os.outputof() tests
--

	-- Check if outputof returns the command exit code
	-- in addition of the command output
	function suite.outputof_commandExitCode()
		if os.istarget("macosx")
			or os.istarget("linux")
			or os.istarget("solaris")
			or os.istarget("bsd")
		then
			-- Assumes 'true' and 'false' commands exist
			-- which should be the case on all *nix platforms
			for cmd, exitcode in pairs ({
				["true"] = 0,
				["false"] = 1
			})
			do
				local o, e = os.outputof(cmd)
				test.isequal(e, exitcode)
			end
		end
	end

	-- Check outputof content
	function suite.outputof_streams_output()
		if (os.istarget("macosx")
			or os.istarget("linux")
			or os.istarget("solaris")
			or os.istarget("bsd"))
			and os.isdir (_TESTS_DIR)
		then
			local ob, e = os.outputof ("ls " .. _TESTS_DIR .. "/base")
			local oo, e = os.outputof ("ls " .. _TESTS_DIR .. "/base", "output")
			test.isequal (oo, ob)
			local s, e = string.find (oo, "test_os.lua")
			test.istrue(s ~= nil)

			local o, e = os.outputof ("ls " .. cwd .. "/base", "error")
			test.istrue(o == nil or #o == 0)
		end
	end

--
-- os.translateCommand() tests
--

	function suite.translateCommand_onNoToken()
		test.isequal("cp a b", os.translateCommands("cp a b"))
	end

	function suite.translateCommand_callsProcessor()
		os.commandTokens.test = {
			copy = function(value) return "test " .. value end
		}
		test.isequal("test a b", os.translateCommands("{COPY} a b", "test"))
	end

	function suite.translateCommand_callsProcessor_multipleTokens()
		os.commandTokens.test = {
			copy = function(value) return "test " .. value end
		}
		test.isequal("test a b; test c d; test e f;", os.translateCommands("{COPY} a b; {COPY} c d; {COPY} e f;", "test"))
	end


--
-- os.translateCommand() COPYFILEIFNEWER tests
--
	function suite.translateCommand_windowsCopyFileIfNewer()
		test.isequal('xcopy /D /Y a b*', os.translateCommands('{COPYFILEIFNEWER} a b', "windows"))
	end

	function suite.translateCommand_windowsCopyFileIfNewerWithSpaces()
		test.isequal('xcopy /D /Y "a a" "b b*"', os.translateCommands('{COPYFILEIFNEWER} "a a" "b b"', "windows"))
	end

	function suite.translateCommand_windowsCopyFileIfNewerWithPaths()
		test.isequal('xcopy /D /Y "src\\dir\\file.txt" "dst\\dir\\file.txt*"', os.translateCommandsAndPaths('{COPYFILEIFNEWER} %[src/dir/file.txt] %[dst/dir/file.txt]', '.', '.', "windows"))
	end

	function suite.translateCommand_windowsCopyFileIfNewerDirDst()
		test.isequal('xcopy /D /Y "src\\Core.dll" "dst\\outdir\\Core.dll*"', os.translateCommandsAndPaths('{COPYFILEIFNEWER} %[src/Core.dll] %[dst/outdir/]', '.', '.', "windows"))
	end

	function suite.translateCommand_windowsCopyFileIfNewerDirDstQuoted()
		test.isequal('xcopy /D /Y "src dir\\Core.dll" "dst dir\\Core.dll*"', os.translateCommandsAndPaths('{COPYFILEIFNEWER} %[src dir/Core.dll] %[dst dir/]', '.', '.', "windows"))
	end

	function suite.translateCommand_posixCopyFileIfNewer()
		test.isequal('cp -u a b', os.translateCommands('{COPYFILEIFNEWER} a b', "posix"))
	end

	function suite.translateCommand_posixCopyFileIfNewerWithSpaces()
		test.isequal('cp -u "a a" "b b"', os.translateCommands('{COPYFILEIFNEWER} "a a" "b b"', "posix"))
	end

--
-- os.translateCommand() LINKDIR/LINKFILE tests
--
	function suite.translateCommand_windowsLinkDir()
		test.isequal('mklink /d a b', os.translateCommands('{LINKDIR} a b', "windows"))
	end

	function suite.translateCommand_windowsLinkFile()
		test.isequal('mklink a b', os.translateCommands('{LINKFILE} a b', "windows"))
	end

	function suite.translateCommand_posixLinkDir()
		test.isequal('ln -s b a', os.translateCommands('{LINKDIR} a b', "posix"))
	end

	function suite.translateCommand_posixLinkFile()
		test.isequal('ln -s b a', os.translateCommands('{LINKFILE} a b', "posix"))
	end

	function suite.translateCommand_posixLinkDirWithSpaces()
		test.isequal('ln -s "b b" "a a"', os.translateCommands('{LINKDIR} "a a" "b b"', "posix"))
	end
--
-- os.getWindowsRegistry windows tests
--
	function suite.getreg_nonExistentValue()
		if os.ishost("windows") then
			local x = os.getWindowsRegistry("HKCU:Should\\Not\\Exist\\At\\All")
			test.isequal(nil, x)
		end
	end

	function suite.getreg_nonExistentDefaultValue()
		if os.ishost("windows") then
			local x = os.getWindowsRegistry("HKCU:Should\\Not\\Exist\\At\\All\\")
			test.isequal(nil, x)
		end
	end

	function suite.getreg_noSeparators()
		if os.ishost("windows") then
			local x = os.getWindowsRegistry("HKCU:ShouldNotExistAtAll")
			test.isequal(nil, x)
		end
	end

	function suite.getreg_namedValue()
		if os.ishost("windows") then
			local x = os.getWindowsRegistry("HKCU:Environment\\TEMP")
			test.istrue(x ~= nil)
		end
	end

	function suite.getreg_namedValueOptSeparator()
		if os.ishost("windows") then
			local x = os.getWindowsRegistry("HKCU:\\Environment\\TEMP")
			test.istrue(x ~= nil)
		end
	end

	function suite.getreg_defaultValue()
		if os.ishost("windows") then
			local x = os.getWindowsRegistry("HKLM:SYSTEM\\CurrentControlSet\\Control\\SafeBoot\\Minimal\\AppInfo\\")
			test.isequal("Service", x)
		end
	end


--
-- os.listWindowsRegistry windows tests
--
	function suite.listreg_nonExistentKey()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKCU:Should\\Not\\Exist\\At\\All")
			test.isequal(nil, x)
		end
	end

	function suite.listreg_nonExistentKeyTrailingBackslash()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKCU:Should\\Not\\Exist\\At\\All\\")
			test.isequal(nil, x)
		end
	end

	function suite.listreg_noSeparators()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKCU:ShouldNotExistAtAll")
			test.isequal(nil, x)
		end
	end

	function suite.listreg_noSeparatorExistingPath()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKCU:Environment")
			test.istrue(x ~= nil and x["TEMP"] ~= nil)
		end
	end

	function suite.listreg_optSeparators()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKCU:\\Environment\\")
			test.istrue(x ~= nil and x["TEMP"] ~= nil)
		end
	end

	function suite.listreg_keyDefaultValueAndStringValueFormat()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKLM:SYSTEM\\CurrentControlSet\\Control\\SafeBoot\\Minimal\\AppInfo")
			test.isequal(x[""]["value"], "Service")
			test.isequal(x[""]["type"], "REG_SZ")
		end
	end

	function suite.listreg_numericValueFormat()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKCU:Console")
			test.isequal(type(x["FullScreen"]["value"]), "number")
			test.isequal(x["FullScreen"]["type"], "REG_DWORD")
		end
	end

	function suite.listreg_subkeyFormat()
		if os.ishost("windows") then
			local x = os.listWindowsRegistry("HKLM:")
			test.isequal(type(x["SOFTWARE"]), "table")
			test.isequal(next(x["SOFTWARE"]), nil)
		end
	end

--
-- os.getversion tests.
--

	function suite.getversion()
		local version = os.getversion();
		test.istrue(version ~= nil)
	end



--
-- os.translateCommandsAndPaths.
--

	function suite.translateCommandsAndPaths()
		test.isequal('cmdtool "../foo/path1"', os.translateCommandsAndPaths("cmdtool %[path1]", '../foo', '.', 'osx'))
	end

	function suite.translateCommandsAndPaths_PreserveSlash()
		test.isequal('cmdtool "../foo/path1/"', os.translateCommandsAndPaths("cmdtool %[path1/]", '../foo', '.', 'osx'))
	end

	function suite.translateCommandsAndPaths_MultipleTokens()
		test.isequal('cmdtool "../foo/path1" "../foo/path2/"', os.translateCommandsAndPaths("cmdtool %[path1] %[path2/]", '../foo', '.', 'osx'))
	end

	function suite.translateCommandsAndPaths_RelativePath()
		test.isequal('cmdtool "path1" "../bar/path2/"', os.translateCommandsAndPaths("cmdtool %[../foo/path1] %[path2/]", './bar', './foo', 'osx'))
	end

--
-- Helpers
--

	-- Save the real function before test runner installs its stub.
	local real_writefile_ifnotequal = os.writefile_ifnotequal

	local function real_readfile(filepath)
		local f = real_io_open(filepath, "rb")
		if not f then return nil end
		local content = f:read("*a")
		f:close()
		return content
	end

--
-- os.writefile_ifnotequal() tests.
--

	function suite.writefile_ifnotequal_WritesNewFile()
		local filepath = tmpname()
		local content = "Hello, World!"
		local ok, err = real_writefile_ifnotequal(content, filepath)
		test.isequal(1, ok)
		test.isnil(err)
		test.istrue(os.isfile(filepath))
		test.isequal(content, real_readfile(filepath))
		os.remove(filepath)
	end

	function suite.writefile_ifnotequal_SkipsIdenticalContent()
		local filepath = tmpname()
		local content = "Identical content"
		-- Write the file first
		local ok1, err1 = real_writefile_ifnotequal(content, filepath)
		test.isequal(1, ok1)
		test.isnil(err1)
		-- Try to write identical content
		local ok2, err2 = real_writefile_ifnotequal(content, filepath)
		test.isequal(0, ok2)
		test.isnil(err2)
		test.isequal(content, real_readfile(filepath))
		os.remove(filepath)
	end

	function suite.writefile_ifnotequal_UpdatesWhenContentDiffers()
		local filepath = tmpname()
		local content1 = "First content"
		local content2 = "Second content"
		-- Write the file first
		local ok1, err1 = real_writefile_ifnotequal(content1, filepath)
		test.isequal(1, ok1)
		test.isnil(err1)
		-- Write different content
		local ok2, err2 = real_writefile_ifnotequal(content2, filepath)
		test.isequal(1, ok2)
		test.isnil(err2)
		test.isequal(content2, real_readfile(filepath))
		os.remove(filepath)
	end

	function suite.writefile_ifnotequal_ReturnsError_OnInvalidPath()
		local dir = tmpdir()
		local ok, err = real_writefile_ifnotequal("Hello, World!", dir)
		test.isequal(ok, -1) -- cannot write to dir
		test.isequal("string", type(err))
		test.isequal(err, "unable to write file to '" .. dir .. "'")
		os.remove(dir)
	end

--
-- os.remove() tests.
--

	function suite.remove_OnSymlink_RemovesLinkNotTarget()
		-- Create a real file with content
		local realfile = tmpfile()

		-- Create a symlink pointing to the real file
		local linkpath = tmpname()
		os.linkfile(realfile, linkpath)

		-- Verify setup
		test.istrue(os.islink(linkpath))
		test.istrue(os.isfile(realfile))

		-- Remove the symlink - should remove only the link, not the target
		test.istrue(os.remove(linkpath))

		-- Symlink must be gone
		test.isfalse(os.islink(linkpath))

		-- Target file must still exist (link was not followed)
		test.istrue(os.isfile(realfile))

		-- Cleanup
		os.remove(realfile)
	end

	function suite.remove_ReturnsError_OnNonExistingPath()
		local ok, err, exitcode = os.remove(tmpname())
		test.isnil(ok)
		test.isequal("string", type(err))
		test.isequal("number", type(exitcode))
		test.istrue(0 ~= exitcode)
	end

	function suite.remove_ReturnsError_OnDirectory()
		local ok, err, exitcode = os.remove(tmpdir())
		test.isnil(ok)
		test.isequal("string", type(err))
		test.isequal("number", type(exitcode))
		test.istrue(0 ~= exitcode)
	end

	function suite.remove_ReturnsTrue_OnFile()
		local ok, err, exitcode = os.remove(tmpfile())
		test.isequal(true, ok)
		test.isnil(err)
		test.isnil(exitcode)
	end


--
-- os.rmdir() tests.
--

	function suite.rmdir_OnSymlink_RemovesLinkNotTarget()
		-- Create a symlink pointing to folder/subfolder (which contains hello.txt)
		test.istrue(os.linkdir("folder/subfolder", "folder/symlink_nofollow"))

		-- Verify setup
		test.istrue(os.islink("folder/symlink_nofollow"))
		test.istrue(os.isfile("folder/subfolder/hello.txt"))

		-- Remove the symlink - should remove only the link, not the target
		test.istrue(os.rmdir("folder/symlink_nofollow"))

		-- Symlink must be gone
		test.isfalse(os.islink("folder/symlink_nofollow"))
		test.isfalse(os.isdir("folder/symlink_nofollow"))

		-- Target directory and its contents must still exist (link was not followed)
		test.istrue(os.isdir("folder/subfolder"))
		test.istrue(os.isfile("folder/subfolder/hello.txt"))
	end

	function suite.rmdir_ReturnsError_OnNonExistingPath()
		local ok, err = os.rmdir(tmpname())
		test.isnil(ok)
		test.isequal("string", type(err))
	end

	function suite.rmdir_ReturnsError_OnFile()
		local ok, err = os.rmdir(tmpfile())
		test.isnil(ok)
		test.isequal("string", type(err))
	end

	function suite.rmdir_ReturnsTrue_OnDirectory()
		local ok, err = os.rmdir(tmpdir())
		test.isequal(true, ok)
		test.isnil(err)
	end


--
-- os.getnumcpus() tests.
--

	function suite.numcpus()
		local numcpus = os.getnumcpus()
		test.istrue(numcpus > 0)
	end


--
-- os.host() tests.
--

function suite.host()
	local host = os.host()
	test.istrue(string.len(host) > 0)

	if _COSMOPOLITAN then
		test.istrue(host ~= "cosmopolitan")
	end
end


--
-- os.hostarch() tests.
--

	function suite.hostarch()
		local arch = os.hostarch()
		test.istrue(string.len(arch) > 0)
	end


--
-- os.targetarch() tests.
--

function suite.targetarch()
	-- nil by default for backwards compatibility
	test.isequal(nil, os.targetarch())

	_TARGET_ARCH = "x64"
	test.isequal(_TARGET_ARCH, os.targetarch())

	-- --arch has priority over _TARGET_ARCH
	_OPTIONS["arch"] = "AARCH64"
	test.isequal(_OPTIONS["arch"], os.targetarch())
end
