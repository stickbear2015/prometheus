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

version = io.open(Workspace.."version.info","r"):read("*a")
SetVariable("version", version)
-- build.info (Kendal, 2026-12-04): made by the release tool for each build. Line 1 is the full
-- build players see, like 26.0.5.3, line 2 the commit it was built from. version.info stays three
-- numbers, because the game won't register a pack with anything longer. Without build.info (a
-- copy straight from the repo), the build is just the version.
do
  local build, commit
  local f = io.open(Workspace.."build.info", "r")
  if f then
    build = f:read("*l")
    commit = f:read("*l")
    f:close()
  end
  build = build and build:match("^%s*(.-)%s*$") or ""
  commit = commit and commit:match("^%s*(.-)%s*$") or ""
  if build == "" then build = version:match("^%s*(.-)%s*$") end
  SetVariable("build", build)
  SetVariable("commit", commit)
end
function getAudio() return Audio end