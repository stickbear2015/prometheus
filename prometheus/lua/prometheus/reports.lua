-- Reports from the soundpack (Kendal, 2026-11-25; every message approved by Kendal).
--
--   spreport               send a new report: kind (bug or suggestion), for a bug what kind of
--                          problem, title, what happened, the extra box that problem needs,
--                          pasted game output (bugs, except installing or updating), optional
--                          email, then a check before sending
--   spreports              your reports: choose one to read it with its replies, then add more
--   spreport add <number>  add more details to one of your reports
--
-- The real work is done by PrometheusUpdater.exe ("report"): it talks to the website, adds the
-- tester code itself, and keeps each stable report's private key, so this file never handles a
-- code or a key. Game output is only ever what the player pastes: the pack never reads the
-- output to build a report.

local ROOT = GetInfo(66)
local UPDATER = ROOT .. "PrometheusUpdater.exe"
local STATE = ROOT .. "worlds\\plugins\\state\\"
local REQUEST = STATE .. "updater-report-request.json"
local RESULT = STATE .. "updater-report.json"
local TITLE = "Prometheus soundpack report"

-- The kinds spreport offers (Kendal, 2026-12-03): "Something else" is gone, because it was used to
-- skip the game output; account help and privacy questions are on the website only.
local KINDS = { bug = "A bug: something isn't working", suggestion = "A suggestion or idea" }
-- How a kind reads in spreports, old reports' "Something else" included.
local KIND_TEXT = { bug = KINDS.bug, suggestion = KINDS.suggestion, other = "Something else" }
-- Short words for the kind in the spreports list (Kendal, 2026-11-26).
local KIND_SHORT = { bug = "a bug", suggestion = "a suggestion", other = "something else" }

-- The bug choices, in order (Kendal, 2026-12-03): the website's code for each, its words,
-- whether it needs the game output with spdebug lines, and the extra box it asks for.
local PROBLEMS = {
  { code = "nosound", text = "A sound didn't play", output = true },
  { code = "wrongsound", text = "The wrong sound played", output = true },
  { code = "soundbad", text = "A sound is too loud, too quiet, cut off or sounds bad", output = true,
    field = "sound", label = "Which sound", prompt = "Which sound?\n\nDescribe it, or say what was happening when it played.", multi = true },
  { code = "install", text = "Installing or updating went wrong", output = false,
    field = "message", label = "The exact message you saw", prompt = "The exact message you saw\n\nType or paste it exactly as it appeared.", multi = true },
  { code = "command", text = "A soundpack command or setting doesn't work", output = true,
    field = "command", label = "The command you typed", prompt = "The command you typed\n\nType it exactly as you typed it in the game." },
  { code = "otherbug", text = "Some other problem", output = true },
}

-- When a report has no email address or character name (Kendal, 2026-11-26; wording approved).
local NO_CONTACT_CHECK = "Without an email address or character name, you won't be told when someone replies or its status changes, and we have no way to reach you if we need to ask you something or have you test a fix. You can still check for replies yourself: type spreports."
local NO_CONTACT_SENT = " so you won't be told when someone replies or its status changes, and we can't reach you to ask anything. Type spreports to check for replies yourself."

-- A tester code is set: the website then takes the email address and character name from the
-- tester's own details, so the pack can't tell before sending.
local function tester_code_set()
  local f = io.open(STATE .. "updater-tester.dat", "rb")
  if not f then return false end
  f:close()
  return true
end

local Reports = { waiting = false, started = 0, after = nil }

local function read_all(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function write_all(path, text)
  local f = io.open(path, "wb")
  if not f then return false end
  f:write(text)
  f:close()
  return true
end

-- Shows a message in the output and speaks it (the tts plugin's quotes can't hold " marks).
-- Speech is always one line: Execute would send any later lines to the game as typed commands.
local function tell(text)
  Note(text)
  Execute("tts_interrupt " .. (string.gsub(string.gsub(text, '"', "'"), "%s*[\r\n]+%s*", " ")))
end

local function trim(s)
  return (string.gsub(s or "", "^%s+", ""):gsub("%s+$", ""))
end

-- Asks the updater, then calls after(result) with the website's answer, or
-- {status = "unreachable"} if nothing came back.
local function ask(request, after)
  if Reports.waiting then return end
  os.remove(RESULT)
  local json = require("json")
  local f = io.open(UPDATER, "rb")
  if not f then
    tell("The soundpack's updater is missing. Please download the full installer from https://stickbear.me/prometheus.")
    return
  end
  f:close()
  if not write_all(REQUEST, json.encode(request)) then
    after({ status = "unreachable" })
    return
  end
  utils.shellexecute(UPDATER, "report", ROOT, "open", 0)
  Reports.waiting, Reports.started, Reports.after = true, os.time(), after
  AddTimer("ReportsPoll", 0, 0, 0.1, "", timer_flag.Enabled + timer_flag.Replace + timer_flag.Temporary, "Reports_Poll")
end

function Reports_Poll()
  local text = read_all(RESULT)
  local result
  if text then
    os.remove(RESULT)
    local ok, r = pcall(require("json").decode, text)
    result = (ok and type(r) == "table") and r or { status = "unreachable" }
  elseif os.time() - Reports.started > 60 then
    result = { status = "unreachable" }
  else
    return
  end
  -- MUSHclient won't delete a timer while it's running this function, so switch it off
  -- instead (the next AddTimer replaces it). Off first, so an error below can't repeat.
  EnableTimer("ReportsPoll", false)
  DeleteTimer("ReportsPoll")
  local after = Reports.after
  Reports.waiting, Reports.after = false, nil
  if after then after(result) end
end

-- Blocked: say so, and offer to tell Kendal (the updater's appeal, as for spupdate).
local function blocked(result, attempt)
  local say = result.message or "Your connection has been blocked from reports."
  tell(say)
  local answer = utils.msgbox(say .. "\n\nTell Kendal you think this is a mistake?", TITLE, "yesno", "?")
  if answer == "yes" then Updater_Appeal(attempt) end
end

-- Reads out the website's own sentences for problems with what was typed.
local function problems(result)
  local said = false
  if type(result.problems) == "table" then
    for _, sentence in pairs(result.problems) do
      tell(sentence)
      said = true
    end
  end
  if not said and result.message then tell(result.message) end
end

local DEBUG_MISSING = "This game output doesn't have the spdebug lines. In the game, type spdebug, do whatever caused the problem again, then copy the output including the lines that start with [debug]."

local function has_debug(output)
  return string.find("\n" .. output, "\n%s*%[debug%]") ~= nil
end

-- ---------- spreport: a new report ----------

function Reports_Send()
  local kind = utils.listbox("What kind of report is this?", TITLE, KINDS)
  if not kind then return tell("Report not sent.") end
  -- For a bug, what kind of problem (numbered so the list keeps its order).
  local problem
  if kind == "bug" then
    local choices = {}
    for i, p in ipairs(PROBLEMS) do choices[tostring(i)] = i .. ". " .. p.text end
    local pick = utils.listbox("What kind of problem?", TITLE, choices)
    if not pick then return tell("Report not sent.") end
    problem = PROBLEMS[tonumber(pick)]
    if not problem then return tell("Report not sent.") end
  end
  local title = utils.inputbox("A short title\n\nFor example: No sound when my ship launches torpedoes.", TITLE, "")
  if not title then return tell("Report not sent.") end
  local details = utils.editbox(kind == "bug"
    and "What happened, or your idea\n\nWhat you did, what happened, and what you expected to happen."
    or "What happened, or your idea", TITLE, "")
  if not details then return tell("Report not sent.") end
  local extra = ""
  if problem and problem.field then
    if problem.multi then
      extra = utils.editbox(problem.prompt, TITLE, "")
    else
      extra = utils.inputbox(problem.prompt, TITLE, "")
    end
    if not extra then return tell("Report not sent.") end
    extra = trim(extra)
    if extra == "" then return tell("Report not sent. " .. problem.label .. " can't be empty. Type spreport to start again.") end
  end
  local output = ""
  if kind == "bug" and problem.output then
    output = utils.editbox("Paste the exact game output, including the spdebug lines.", TITLE, "")
    if not output then return tell("Report not sent.") end
    if not has_debug(output) then return tell(DEBUG_MISSING) end
  end
  local email = utils.inputbox("Your email address (optional)\n\nOnly so we can email you your private link and tell you when someone replies or its status changes. Leave it empty if you'd rather not.", TITLE, "")
  if not email then return tell("Report not sent.") end
  title, details, output, email = trim(title), trim(details), trim(output), trim(email)

  local review = "Kind of report: " .. KINDS[kind]
  if problem then review = review .. "\r\n\r\nProblem: " .. problem.text end
  review = review .. "\r\n\r\nTitle: " .. title .. "\r\n\r\nWhat happened, or your idea:\r\n" .. details
  if problem and problem.field then review = review .. "\r\n\r\n" .. problem.label .. ": " .. extra end
  if problem and problem.output then review = review .. "\r\n\r\nGame output:\r\n" .. output end
  review = review .. "\r\n\r\nEmail address: " .. (email ~= "" and email or "Not given")
  if email == "" and not tester_code_set() then review = review .. "\r\n\r\n" .. NO_CONTACT_CHECK end
  if not utils.editbox("Check your report", "Check your report", string.gsub(review, "\r?\n", "\r\n"), nil, nil, { read_only = true }) then
    return tell("Report not sent.")
  end
  if utils.msgbox("Send it now?", TITLE, "yesno", "?") ~= "yes" then return tell("Report not sent.") end

  tell("Sending your report.")
  -- The full build and its commit go with the report for staff (Kendal, 2026-12-04); the updater
  -- adds pack_version itself.
  local build, commit = Pack_Version()
  local request = { op = "send", kind = kind, title = title, details = details, game_output = output, email = email,
    pack_build = build or "", pack_commit = commit or "" }
  if problem then
    request.problem = problem.code
    if problem.field then request[problem.field] = extra end
  end
  ask(request, function(r)
    if r.status == "sent" then
      local label = string.lower(r.label or "")
      local no_contact = r.has_email == false and r.has_character == false
      if string.find(label, "^tester") then
        tell("Your report is sent: " .. label .. ". You can also find it under Your reports on your testers page."
          .. (no_contact and (" Your tester details have no email address or character name," .. NO_CONTACT_SENT) or ""))
      elseif no_contact then
        tell("Your report is sent: " .. label .. ". You didn't give an email address," .. NO_CONTACT_SENT)
      else
        tell("Your report is sent: " .. label .. ". Type spreports to see replies." .. (email ~= "" and " We've emailed you its private link." or ""))
      end
    elseif r.status == "blocked" then
      blocked(r, "pack_report")
    elseif r.status == "problems" or r.message then
      problems(r)
    else
      tell("Your report couldn't be sent just now. Please try again later.")
    end
  end)
end

-- ---------- adding to a report ----------

local function add_to(number, label)
  local text = utils.editbox("What you want to add", TITLE, "")
  if not text then return end
  local more = utils.editbox("More game output (optional)", TITLE, "")
  if not more then return end
  ask({ op = "add", number = number, details = trim(text), game_output = trim(more) }, function(r)
    if r.status == "added" then
      tell("Thank you. Your details are added to " .. string.lower(r.label or label or ("report " .. number)) .. ".")
    elseif r.status == "unknown" then
      tell("You don't have a report with that number in this soundpack.")
    elseif r.status == "blocked" then
      blocked(r, "pack_reply")
    elseif r.status == "closed" or r.status == "problems" or r.message then
      problems(r)
    else
      tell("Your report couldn't be sent just now. Please try again later.")
    end
  end)
end

-- spreport add <number>: check the report is one of yours (and still open) before asking anything.
function Reports_AddAlias(name, line, wildcards)
  local number = tonumber(wildcards[1])
  ask({ op = "read", number = number }, function(r)
    if r.status == "unknown" then return tell("You don't have a report with that number in this soundpack.") end
    if r.status ~= "ok" then return tell("Your reports couldn't be read just now. Please try again later.") end
    if r.closed then
      return tell("This report is closed, so it can't take any more replies. If there's more to say, or something new, please send a new report.")
    end
    add_to(number, r.label)
  end)
end

-- ---------- spreports: your reports ----------

local function show(number)
  ask({ op = "read", number = number }, function(r)
    if r.status == "unknown" then return tell("You don't have a report with that number in this soundpack.") end
    if r.status ~= "ok" then return tell("Your reports couldn't be read just now. Please try again later.") end
    local lines = { "Kind: " .. (r.kind_text or KIND_TEXT[r.kind] or "") }
    if r.problem_text and r.problem_text ~= "" then table.insert(lines, "Problem: " .. r.problem_text) end
    table.insert(lines, "Status: " .. (r.report_status_text or "") .. ". Sent " .. (r.sent_text or "") .. ".")
    table.insert(lines, "")
    table.insert(lines, r.details or "")
    if r.game_output and r.game_output ~= "" then
      table.insert(lines, "")
      table.insert(lines, "Game output you sent:")
      table.insert(lines, r.game_output)
    end
    table.insert(lines, "")
    table.insert(lines, "Replies and additions:")
    if type(r.replies) ~= "table" or #r.replies == 0 then
      table.insert(lines, "Nothing yet.")
    else
      for _, x in ipairs(r.replies) do
        table.insert(lines, "")
        table.insert(lines, (x.from == "you" and "You added, " or "Reply from the soundpack team, ") .. (x.at_text or "") .. ":")
        table.insert(lines, x.text or "")
      end
    end
    local heading = (r.label or "") .. ": " .. (r.title or "")
    local text = string.gsub(table.concat(lines, "\n"), "\r?\n", "\r\n")
    -- MUSHclient refuses a box title over 100 characters (and a message over 1000), so the
    -- window title is just "Tester report 13"; the whole heading is the first thing in the box.
    local title = (r.label and r.label ~= "") and r.label or ("Report " .. number)
    utils.editbox(string.sub(heading, 1, 1000), string.sub(title, 1, 100), text, nil, nil, { read_only = true })
    if r.closed then
      return tell("This report is closed, so it can't take any more replies. If there's more to say, or something new, please send a new report.")
    end
    if utils.msgbox("Add more details to this report?", TITLE, "yesno", "?") == "yes" then
      add_to(number, r.label)
    end
  end)
end

function Reports_List()
  ask({ op = "list" }, function(r)
    if r.status ~= "ok" or type(r.reports) ~= "table" then
      return tell("Your reports couldn't be read just now. Please try again later.")
    end
    if #r.reports == 0 then return tell("You haven't sent any reports from this soundpack yet.") end
    local choices = {}
    for i, x in ipairs(r.reports) do
      local kind = KIND_SHORT[x.kind]
      choices[i] = (x.label or "") .. ": " .. (x.title or "") .. " (" .. (kind and (kind .. ", ") or "") .. (x.report_status_text or "") .. ")"
    end
    local i = utils.listbox("Your reports", "Your reports", choices)
    if i then show(r.reports[i].number) end
  end)
end

return Reports
