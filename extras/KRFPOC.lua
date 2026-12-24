-- KRFPOC.lua
-- Kraken Pocket+ | RadioMaster Pocket | EdgeTX 2.12.x
--
-- Install: /SCRIPTS/TELEMETRY/KRFPOC.lua
-- Then assign it to a telemetry screen in Model Setup > Telemetry.
-- Telemetry script filenames must be six characters or fewer.
--
-- Sensors:
--   RQly = ExpressLRS link quality (usually 0-100%)
--   1RSS = receiver RSSI (often shown in dBm)
-- Sensor names can differ by receiver / firmware. Edit the lists below.
--
-- This displays signal measurements only. It is NOT a direction finder,
-- distance meter, or guarantee that a model is getting closer/farther away.

local SAMPLE_TICKS = 50       -- 0.5 s; getTime() ticks are 10 ms
local TREND_THRESHOLD = 1.5   -- sensor units per sample

local LQ_SENSOR_NAMES = { "RQly", "LQ" }
local RSSI_SENSOR_NAMES = { "1RSS", "RSSI" }

local PAGE_SIGNAL = 1
local PAGE_HELP = 2
local page = PAGE_SIGNAL

local lqValue, lqName, lqCurrent, lqFresh = nil, nil, false, false
local rssiValue, rssiName, rssiCurrent, rssiFresh = nil, nil, false, false
local previousRssi, trendValue = nil, 0
local lastSampleTick, lastDrawTick = nil, -100

local function clamp(value, low, high)
  if value < low then return low end
  if value > high then return high end
  return value
end

-- getSourceValue() distinguishes an unknown/missing sensor from a valid zero.
-- It also reports whether the sensor is current and freshly updated.
local function readSensor(names)
  if type(getSourceValue) ~= "function" then
    return nil, nil, false, false
  end

  for i = 1, #names do
    local ok, value, isCurrent, isFresh = pcall(getSourceValue, names[i])
    if ok and type(value) == "number" then
      return value, names[i], isCurrent == true, isFresh == true
    end
  end
  return nil, nil, false, false
end

local function sampleTelemetry()
  local now = getTime()

  lqValue, lqName, lqCurrent, lqFresh = readSensor(LQ_SENSOR_NAMES)
  rssiValue, rssiName, rssiCurrent, rssiFresh = readSensor(RSSI_SENSOR_NAMES)

  if rssiValue == nil or not rssiCurrent then
    previousRssi = nil
    trendValue = 0
    lastSampleTick = now
  elseif previousRssi == nil then
    previousRssi = rssiValue
    lastSampleTick = now
  elseif lastSampleTick == nil or now - lastSampleTick >= SAMPLE_TICKS then
    local delta = rssiValue - previousRssi
    trendValue = trendValue * 0.6 + delta * 0.4
    previousRssi = rssiValue
    lastSampleTick = now
  end

  return now
end

local function hasEvent(event, name)
  return _G[name] ~= nil and event == _G[name]
end

local function nextPageEvent(event)
  return hasEvent(event, "EVT_VIRTUAL_NEXT_PAGE") or
         hasEvent(event, "EVT_PAGEDN_BREAK") or
         hasEvent(event, "EVT_PAGE_BREAK")
end

local function previousPageEvent(event)
  return hasEvent(event, "EVT_VIRTUAL_PREV_PAGE") or
         hasEvent(event, "EVT_PAGEUP_BREAK")
end

local function drawHeader(title, status)
  lcd.drawText(1, 0, "KRAKEN POCKET+", SMLSIZE + BOLD)
  lcd.drawText(127, 0, status, SMLSIZE + RIGHT)
  lcd.drawLine(0, 10, 127, 10, SOLID, FORCE)
  lcd.drawText(1, 13, title, SMLSIZE + INVERS)
end

local function drawQualityBar(value)
  local x0, y0 = 4, 33
  local segmentWidth, gap, count = 10, 2, 10
  local filled = 0
  if value ~= nil then
    filled = clamp(math.floor(clamp(value, 0, 100) / 10 + 0.5), 0, count)
  end

  for i = 1, count do
    local x = x0 + (i - 1) * (segmentWidth + gap)
    lcd.drawRectangle(x, y0, segmentWidth, 8, FORCE)
    if i <= filled then
      lcd.drawFilledRectangle(x + 1, y0 + 1, segmentWidth - 2, 6, FORCE)
    end
  end
end

local function trendLabel()
  if rssiValue == nil or not rssiCurrent then return "NO TREND" end
  if trendValue >= TREND_THRESHOLD then return "UP" end
  if trendValue <= -TREND_THRESHOLD then return "DOWN" end
  return "STABLE"
end

local function signalStatus()
  local anyCurrent = (lqValue ~= nil and lqCurrent) or
                     (rssiValue ~= nil and rssiCurrent)
  local anyValue = lqValue ~= nil or rssiValue ~= nil
  if not anyValue then return "NO DATA" end
  if not anyCurrent then return "STALE" end
  if (lqValue ~= nil and not lqFresh) or
     (rssiValue ~= nil and not rssiFresh) then
    return "HOLD"
  end
  return "LIVE"
end

local function drawSignalPage()
  local status = signalStatus()
  drawHeader("SIGNAL", status)

  lcd.drawText(3, 25, "LINK QUALITY", SMLSIZE)
  if lqValue ~= nil then
    lcd.drawText(125, 22, string.format("%.0f%%", clamp(lqValue, 0, 100)),
                 MIDSIZE + RIGHT)
  else
    lcd.drawText(125, 22, "--", MIDSIZE + RIGHT)
  end
  drawQualityBar(lqValue)

  if rssiValue ~= nil then
    if rssiValue < 0 then
      lcd.drawText(3, 44, string.format("RSSI %.0f dBm", rssiValue), SMLSIZE)
    else
      lcd.drawText(3, 44, string.format("%s %.0f", rssiName or "RSSI", rssiValue), SMLSIZE)
    end
  else
    lcd.drawText(3, 44, "RSSI --", SMLSIZE)
  end

  lcd.drawText(125, 44, trendLabel(), SMLSIZE + RIGHT)
  lcd.drawLine(0, 55, 127, 55, SOLID, FORCE)
  lcd.drawText(1, 57, "PAGE: INFO", SMLSIZE)
end

local function drawInfoPage()
  drawHeader("SENSOR DETAILS", signalStatus())

  lcd.drawText(2, 24, "LQ: " .. (lqName or "not found"), SMLSIZE)
  lcd.drawText(2, 34, "RSSI: " .. (rssiName or "not found"), SMLSIZE)
  lcd.drawText(2, 44, "RSSI UP = stronger reading", SMLSIZE)

  lcd.drawLine(0, 55, 127, 55, SOLID, FORCE)
  lcd.drawText(1, 57, "Not a direction arrow", SMLSIZE)
end

local function draw()
  lcd.clear()
  if page == PAGE_SIGNAL then
    drawSignalPage()
  else
    drawInfoPage()
  end
end

local function init()
  page = PAGE_SIGNAL
  lqValue, lqName, lqCurrent, lqFresh = nil, nil, false, false
  rssiValue, rssiName, rssiCurrent, rssiFresh = nil, nil, false, false
  previousRssi, trendValue = nil, 0
  lastSampleTick, lastDrawTick = nil, -100
end

local function run(event)
  local now = sampleTelemetry()

  if nextPageEvent(event) then
    page = PAGE_HELP
    draw()
    lastDrawTick = now
    return 0
  elseif previousPageEvent(event) then
    page = PAGE_SIGNAL
    draw()
    lastDrawTick = now
    return 0
  end

  -- A 100 ms redraw cap keeps the screen responsive without needless redraws.
  if now - lastDrawTick >= 10 then
    draw()
    lastDrawTick = now
  end
  return 0
end

return { run = run, init = init }
