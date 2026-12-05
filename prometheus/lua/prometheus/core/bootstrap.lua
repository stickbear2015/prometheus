-- Author: rafael Natan
-- Description: startup.
CurrentGlobalSound = 1
CurrentRoomSound = 2
CurrentCombatSound = 3
Workspace = string.gsub(GetInfo(66), "\\", "/")
SoundFolder = string.gsub(GetInfo(74), "\\", "/")
PPI = require("ppi")
Audio = PPI.Load("aedf0cb0be5bf045860d54b7")
if not Audio then
  error("Dependency plugin not installed!")
end

-- version.info and build.info (Kendal, 2026-12-04): the release tool makes build.info for each
-- build. Line 1 is the full build players see, like 26.0.5.3, line 2 the commit it was built
-- from. version.info stays three numbers, because the game won't register a pack with anything
-- longer. Without build.info (a copy straight from the repo), the build is just the version.
-- Read from disk every time they're shown or sent (Kendal, 2026-12-05): an update that changes no
-- Lua or plugin file doesn't reload the pack, so numbers kept from when it loaded would be old.
local function read_file(file)
  local f = io.open(Workspace..file, "r")
  if not f then return nil end
  local text = f:read("*a") or ""
  f:close()
  return text
end

function Pack_Version()
  local text = read_file("version.info")
  if text then
    version = text
    SetVariable("version", version)
  end
  local build, commit
  local f = io.open(Workspace.."build.info", "r")
  if f then
    build = f:read("*l")
    commit = f:read("*l")
    f:close()
  end
  build = build and build:match("^%s*(.-)%s*$") or ""
  commit = commit and commit:match("^%s*(.-)%s*$") or ""
  if build == "" then build = (version or ""):match("^%s*(.-)%s*$") end
  SetVariable("build", build)
  SetVariable("commit", commit)
  return build, commit
end

Pack_Version()

function getAudio() return Audio end