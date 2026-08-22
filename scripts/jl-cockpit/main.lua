-- Hybrid cockpit for FrSky X20 / ETHOS.
--
-- Install this folder as:
--   /scripts/jl-cockpit/main.lua

local SENSOR_KEYS = {
    "rssi24",
    "vfr24",
    "rssi900",
    "vfr900",
    "escVoltage",
    "escCurrent",
    "escRpm",
    "escTemp",
    "escConsumption",
    "becVoltage",
    "becCurrent",
    "radioVoltage",
    "rtcVoltage",
    "radioClock",
    "radioRam",
    "channel1",
    "channel2",
    "channel3",
    "channel4",
}

local SWITCH_KEYS = {
    "channel1",
    "channel2",
    "channel3",
    "channel4",
}

local SWITCH_LABEL_KEYS = {
    "switchLabel1",
    "switchLabel2",
    "switchLabel3",
    "switchLabel4",
}

local COLORS = {
    background = lcd.RGB(9, 14, 18),
    panel = lcd.RGB(23, 29, 35),
    panelDark = lcd.RGB(13, 18, 24),
    border = lcd.RGB(92, 108, 118),
    text = lcd.RGB(238, 242, 245),
    dim = lcd.RGB(148, 160, 170),
    green = lcd.RGB(70, 220, 125),
    amber = lcd.RGB(255, 180, 45),
    red = lcd.RGB(255, 72, 65),
    cyan = lcd.RGB(90, 205, 235),
    white = lcd.RGB(255, 255, 255),
}

local READS_PER_WAKEUP = 4

local function widgetName()
    return "Neuron Relojes"
end

local function clamp(value, minimum, maximum)
    if value < minimum then
        return minimum
    end

    if value > maximum then
        return maximum
    end

    return value
end

local function formatNumber(value, decimals)
    decimals = decimals or 0

    if decimals == 0 then
        return tostring(math.floor((value or 0) + 0.5))
    end

    return string.format("%." .. decimals .. "f", value or 0)
end

local function setFont(font)
    if font then
        lcd.font(font)
    end
end

local function drawText(x, y, value, flags, color, font)
    setFont(font)
    lcd.color(color or COLORS.text)
    lcd.drawText(x, y, tostring(value), flags or 0)
end

local function drawPanel(x, y, width, height, title)
    lcd.color(COLORS.panel)
    lcd.drawFilledRectangle(x, y, width, height)

    lcd.color(COLORS.border)
    lcd.drawRectangle(x, y, width, height)

    if title then
        drawText(x + 6, y + 3, title, 0, COLORS.dim, FONT_XS)
    end
end

local function sourceLabel(source, fallback)
    if not source then
        return fallback
    end

    local methodNames = { "name", "label", "getName" }

    for _, methodName in ipairs(methodNames) do
        local method = source[methodName]

        if method then
            local ok, label = pcall(function()
                return method(source)
            end)

            if ok and label and tostring(label) ~= "" then
                return tostring(label)
            end
        end
    end

    return fallback
end

local function switchTitle(widget, index, source)
    local label = widget.labels and widget.labels[SWITCH_LABEL_KEYS[index]]

    if label and label ~= "" then
        return label
    end

    return sourceLabel(source, "--")
end

local function valueColor(value, amberLimit, redLimit, highIsBad)
    if highIsBad then
        if value >= redLimit then
            return COLORS.red
        end

        if value >= amberLimit then
            return COLORS.amber
        end

        return COLORS.green
    end

    if value <= redLimit then
        return COLORS.red
    end

    if value <= amberLimit then
        return COLORS.amber
    end

    return COLORS.green
end

local function qualityColor(value, amberLimit, redLimit)
    return valueColor(value, amberLimit, redLimit, false)
end

local function temperatureColor(value)
    return valueColor(value, 75, 90, true)
end

local function drawBar(x, y, width, height, value, minimum, maximum, color)
    local fillRatio = clamp(((value or 0) - minimum) / (maximum - minimum), 0, 1)
    local fillWidth = math.floor(width * fillRatio)

    lcd.color(COLORS.panelDark)
    lcd.drawFilledRectangle(x, y, width, height)

    lcd.color(color)
    lcd.drawFilledRectangle(x, y, fillWidth, height)

    lcd.color(COLORS.border)
    lcd.drawRectangle(x, y, width, height)
end

local function anglePoint(cx, cy, radius, angleDeg)
    local angle = math.rad(angleDeg)

    return cx + math.cos(angle) * radius, cy + math.sin(angle) * radius
end

local function drawGauge(x, y, width, height, title, value, minimum, maximum, unit, decimals, color)
    value = value or 0
    decimals = decimals or 0
    color = color or COLORS.cyan

    local cx = x + math.floor(width / 2)
    local cy = y + math.floor(height * 0.58)
    local radius = math.floor(math.min(width, height) * 0.38)
    local startAngle = 140
    local endAngle = 400
    local clampedValue = clamp(value, minimum, maximum)
    local ratio = (clampedValue - minimum) / (maximum - minimum)
    local needleAngle = startAngle + ratio * (endAngle - startAngle)

    lcd.color(COLORS.panelDark)
    lcd.drawFilledRectangle(x + 2, y + 2, width - 4, height - 4)

    lcd.color(COLORS.border)
    lcd.drawRectangle(x + 2, y + 2, width - 4, height - 4)

    for tick = 0, 8 do
        local tickRatio = tick / 8
        local tickAngle = startAngle + tickRatio * (endAngle - startAngle)
        local outerX, outerY = anglePoint(cx, cy, radius - 2, tickAngle)
        local innerRadius = radius - ((tick % 4 == 0) and 14 or 8)
        local innerX, innerY = anglePoint(cx, cy, innerRadius, tickAngle)

        lcd.color((tick == 0 or tick == 8) and COLORS.amber or COLORS.dim)
        lcd.drawLine(math.floor(innerX), math.floor(innerY), math.floor(outerX), math.floor(outerY))
    end

    local needleX, needleY = anglePoint(cx, cy, radius - 16, needleAngle)
    lcd.color(color)
    lcd.drawLine(cx, cy, math.floor(needleX), math.floor(needleY))
    lcd.drawLine(cx - 3, cy, cx + 3, cy)
    lcd.drawLine(cx, cy - 3, cx, cy + 3)

    if unit and unit ~= "" then
        drawText(cx, y + 4, title .. " (" .. unit .. ")", CENTERED, COLORS.dim, FONT_XS)
    else
        drawText(cx, y + 4, title, CENTERED, COLORS.dim, FONT_XS)
    end

    drawText(x + 7, y + height - 12, formatNumber(minimum, 0), 0, COLORS.dim, FONT_XXS)
    drawText(x + width - 7, y + height - 12, formatNumber(maximum, 0), RIGHT, COLORS.dim, FONT_XXS)
    drawText(cx, y + height - 24, formatNumber(value, decimals), CENTERED, COLORS.white, FONT_STD)
end

local function drawLinkPanel(x, y, width, height, title, rssi, rssiMinimum, vfr)
    local rssiColor = qualityColor(rssi, 60, 45)
    local vfrColor = qualityColor(vfr, 80, 50)
    local minimumText = "--"

    if rssiMinimum and rssiMinimum > 0 then
        minimumText = formatNumber(rssiMinimum, 0) .. " dB"
    end

    drawPanel(x, y, width, height, title)

    drawText(x + 8, y + 24, "RSSI", 0, COLORS.dim, FONT_XS)
    drawText(x + width - 8, y + 20, formatNumber(rssi, 0) .. " dB", RIGHT, rssiColor, FONT_L)
    drawBar(x + 8, y + 51, width - 16, 9, rssi, 30, 100, rssiColor)

    drawText(x + 8, y + 68, "VFR", 0, COLORS.dim, FONT_XS)
    drawText(x + width - 8, y + 64, formatNumber(vfr, 0) .. " %", RIGHT, vfrColor, FONT_L)
    drawBar(x + 8, y + 95, width - 16, 9, vfr, 0, 100, vfrColor)
    drawText(x + 8, y + height - 17, "MIN " .. minimumText, 0, COLORS.dim, FONT_XS)
end

local function drawEscPanel(x, y, width, height, values)
    local cellWidth = math.floor((width - 18) / 3)
    local cellHeight = math.floor((height - 28) / 2)
    local firstX = x + 6
    local secondX = firstX + cellWidth + 3
    local thirdX = secondX + cellWidth + 3
    local firstY = y + 20
    local secondY = firstY + cellHeight

    drawPanel(x, y, width, height, "ESC NEURON")

    drawGauge(firstX, firstY, cellWidth, cellHeight - 3, "TENSION", values.escVoltage, 0, 30, "V", 1, COLORS.cyan)
    drawGauge(secondX, firstY, cellWidth, cellHeight - 3, "AMP", values.escCurrent, 0, 120, "A", 1, COLORS.amber)
    drawGauge(thirdX, firstY, cellWidth, cellHeight - 3, "POT", values.escPower, 0, 2500, "W", 0, COLORS.white)

    drawGauge(firstX, secondY, cellWidth, cellHeight - 3, "RPM", values.escRpm, 0, 20000, "rpm", 0, COLORS.green)
    drawGauge(secondX, secondY, cellWidth, cellHeight - 3, "TEMP", values.escTemp, 0, 120, "C", 0, temperatureColor(values.escTemp))
    drawGauge(thirdX, secondY, cellWidth, cellHeight - 3, "mAh", values.escConsumption, 0, 8000, "mAh", 0, COLORS.white)
end

local function drawCompactMetricCell(x, y, width, height, title, value, unit, decimals, color)
    local displayValue = formatNumber(value, decimals)

    if unit and unit ~= "" then
        displayValue = displayValue .. " " .. unit
    end

    lcd.color(COLORS.panelDark)
    lcd.drawFilledRectangle(x, y, width, height)

    drawText(x + 6, y + 4, title, 0, COLORS.dim, FONT_XS)
    drawText(x + width - 5, y + 18, displayValue, RIGHT, color or COLORS.white, FONT_STD)
end

local function formatClock(value)
    local seconds = math.floor((value or 0) + 0.5)

    if seconds > 100000000000 then
        seconds = math.floor(seconds / 1000)
    end

    seconds = seconds % 86400

    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60

    return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

local function drawClockMetricCell(x, y, width, height, title, value, color)
    lcd.color(COLORS.panelDark)
    lcd.drawFilledRectangle(x, y, width, height)

    drawText(x + 6, y + 4, title, 0, COLORS.dim, FONT_XS)
    drawText(x + width - 5, y + 18, formatClock(value), RIGHT, color or COLORS.white, FONT_STD)
end

local function drawBecPanel(x, y, width, height, voltage, current)
    local rowHeight = math.floor((height - 26) / 2)

    drawPanel(x, y, width, height, "BEC")

    drawCompactMetricCell(x + 7, y + 20, width - 14, rowHeight - 3, "Voltaje", voltage, "V", 1, COLORS.cyan)
    drawCompactMetricCell(x + 7, y + 20 + rowHeight, width - 14, rowHeight - 3, "Corriente", current, "A", 1, COLORS.amber)
end

local function drawRadioPanel(x, y, width, height, values)
    local cellHeight = math.floor((height - 32) / 4)
    local cellX = x + 7
    local cellWidth = width - 14
    local firstY = y + 20

    drawPanel(x, y, width, height, "EMISORA")

    drawCompactMetricCell(cellX, firstY, cellWidth, cellHeight - 3, "Bateria", values.radioVoltage, "V", 1, COLORS.cyan)
    drawCompactMetricCell(cellX, firstY + cellHeight, cellWidth, cellHeight - 3, "RTC", values.rtcVoltage, "V", 2, COLORS.white)
    drawClockMetricCell(cellX, firstY + (cellHeight * 2), cellWidth, cellHeight - 3, "Clock", values.radioClock, COLORS.amber)
    drawCompactMetricCell(cellX, firstY + (cellHeight * 3), cellWidth, cellHeight - 3, "RAM", values.radioRam, "KB", 0, COLORS.green)
end

local function switchPosition(value)
    value = value or 0

    if value > 30 then
        return "ARRIBA", -1, COLORS.green
    end

    if value < -30 then
        return "ABAJO", 1, COLORS.red
    end

    return "CENTRO", 0, COLORS.amber
end

local function drawSwitch(x, y, width, height, title, value, configured)
    local label, position, color = switchPosition(value)
    local cx = x + math.floor(width / 2)
    local slotTop = y + 25
    local slotHeight = height - 48
    local slotBottom = slotTop + slotHeight
    local pivotY = slotTop + math.floor(slotHeight / 2)
    local handleY = pivotY + (position * math.floor(slotHeight * 0.34))
    local handleX = cx + (position * 9)

    drawText(x + 6, y + 4, title, 0, COLORS.dim, FONT_XS)

    if not configured then
        drawText(x + width - 6, y + 4, "--", RIGHT, COLORS.dim, FONT_XS)
        return
    end

    lcd.color(COLORS.panelDark)
    lcd.drawFilledRectangle(x + 8, y + 21, width - 16, height - 27)

    lcd.color(COLORS.border)
    lcd.drawRectangle(x + 8, y + 21, width - 16, height - 27)
    lcd.drawLine(cx, slotTop, cx, slotBottom)
    lcd.drawLine(cx - 12, slotTop, cx + 12, slotTop)
    lcd.drawLine(cx - 10, pivotY, cx + 10, pivotY)
    lcd.drawLine(cx - 12, slotBottom, cx + 12, slotBottom)

    lcd.color(color)
    lcd.drawLine(cx, pivotY, handleX, handleY)
    lcd.drawLine(cx - 1, pivotY, handleX - 1, handleY)
    lcd.drawFilledRectangle(handleX - 5, handleY - 3, 10, 6)

    drawText(x + width - 6, y + 4, label, RIGHT, color, FONT_XS)
    drawText(cx, y + height - 18, formatNumber(value, 0), CENTERED, COLORS.white, FONT_XS)
end

local function drawSwitchPanel(x, y, width, height, widget)
    local columnWidth = math.floor(width / 4)

    drawPanel(x, y, width, height)

    for index = 1, 4 do
        local columnX = x + ((index - 1) * columnWidth)
        local key = SWITCH_KEYS[index]
        local switchX = columnX + 3
        local switchWidth = columnWidth - 6

        if index > 1 then
            lcd.color(COLORS.border)
            lcd.drawLine(columnX, y + 20, columnX, y + height - 6)
        end

        drawSwitch(
            switchX,
            y,
            switchWidth,
            height,
            switchTitle(widget, index, widget.sources[key]),
            widget.values[key],
            widget.sources[key] ~= nil
        )
    end
end

local function create()
    local widget = {
        values = {},
        sources = {},
        readIndex = 1,
        minimums = {},
        labels = {},
    }

    for _, key in ipairs(SENSOR_KEYS) do
        widget.values[key] = 0
        widget.sources[key] = nil
    end

    for _, key in ipairs(SWITCH_LABEL_KEYS) do
        widget.labels[key] = ""
    end

    return widget
end

local function readSource(source, previousValue)
    if not source or not source.value then
        return previousValue or 0
    end

    local ok, value = pcall(function()
        return source:value()
    end)

    if not ok or value == nil then
        return previousValue or 0
    end

    return value
end

local function updateValue(widget, key, value)
    local oldValue = widget.values[key]

    if value ~= oldValue then
        widget.values[key] = value
        return true
    end

    return false
end

local function updateMinimum(widget, key, value)
    if (key ~= "rssi24" and key ~= "rssi900") or not value or value <= 0 then
        return false
    end

    widget.minimums = widget.minimums or {}

    if not widget.minimums[key] or value < widget.minimums[key] then
        widget.minimums[key] = value
        return true
    end

    return false
end

local function paint(widget)
    local screenWidth, screenHeight = lcd.getWindowSize()
    local gap = 5
    local flightHeight = math.floor(screenHeight * 0.22)
    local contentHeight = screenHeight - flightHeight - (gap * 3)
    local linkWidth = math.floor(screenWidth * 0.25)
    local linkHeight = math.floor((contentHeight - gap) / 2)
    local mainX = (gap * 2) + linkWidth
    local mainWidth = screenWidth - mainX - gap
    local becWidth = math.floor(mainWidth * 0.23)
    local escWidth = mainWidth - becWidth - gap
    local rightX = mainX + escWidth + gap
    local becHeight = math.floor((contentHeight - gap) * 0.36)
    local radioHeight = contentHeight - becHeight - gap

    widget.minimums = widget.minimums or {}

    lcd.color(COLORS.background)
    lcd.drawFilledRectangle(0, 0, screenWidth, screenHeight)

    drawLinkPanel(gap, gap, linkWidth, linkHeight, "ENLACE 2.4 GHz", widget.values.rssi24, widget.minimums.rssi24, widget.values.vfr24)
    drawLinkPanel(gap, (gap * 2) + linkHeight, linkWidth, linkHeight, "ENLACE 900 MHz", widget.values.rssi900, widget.minimums.rssi900, widget.values.vfr900)
    drawEscPanel(mainX, gap, escWidth, contentHeight, widget.values)
    drawBecPanel(rightX, gap, becWidth, becHeight, widget.values.becVoltage, widget.values.becCurrent)
    drawRadioPanel(rightX, (gap * 2) + becHeight, becWidth, radioHeight, widget.values)
    drawSwitchPanel(gap, (gap * 2) + contentHeight, screenWidth - (gap * 2), flightHeight, widget)
end

local function wakeup(widget)
    local changed = false
    local keyCount = #SENSOR_KEYS

    widget.readIndex = widget.readIndex or 1

    for _ = 1, READS_PER_WAKEUP do
        local key = SENSOR_KEYS[widget.readIndex]
        local newValue = readSource(widget.sources[key], widget.values[key])

        changed = updateValue(widget, key, newValue) or changed
        changed = updateMinimum(widget, key, newValue) or changed

        widget.readIndex = widget.readIndex + 1

        if widget.readIndex > keyCount then
            widget.readIndex = 1
            break
        end
    end

    changed = updateValue(widget, "escPower", (widget.values.escVoltage or 0) * (widget.values.escCurrent or 0)) or changed

    if changed then
        lcd.invalidate()
    end
end

local function addSourceField(widget, label, key)
    local line = form.addLine(label)

    form.addSourceField(
        line,
        nil,
        function()
            return widget.sources[key]
        end,
        function(value)
            widget.sources[key] = value
        end
    )
end

local function addTextField(widget, label, key)
    if not form.addTextField then
        return
    end

    widget.labels = widget.labels or {}

    local line = form.addLine(label)
    local getter = function()
        return widget.labels[key] or ""
    end
    local setter = function(value)
        widget.labels[key] = value or ""
    end

    local ok = pcall(function()
        form.addTextField(line, nil, getter, setter)
    end)

    if ok then
        return
    end

    pcall(function()
        form.addTextField(line, getter, setter)
    end)
end

local function configure(widget)
    addSourceField(widget, "RSSI 2.4 GHz", "rssi24")
    addSourceField(widget, "VFR 2.4 GHz", "vfr24")
    addSourceField(widget, "RSSI 900 MHz", "rssi900")
    addSourceField(widget, "VFR 900 MHz", "vfr900")

    addSourceField(widget, "Neuron: voltaje ESC", "escVoltage")
    addSourceField(widget, "Neuron: corriente ESC", "escCurrent")
    addSourceField(widget, "Neuron: RPM", "escRpm")
    addSourceField(widget, "Neuron: temperatura", "escTemp")
    addSourceField(widget, "Neuron: consumo", "escConsumption")
    addSourceField(widget, "Neuron: voltaje BEC", "becVoltage")
    addSourceField(widget, "Neuron: corriente BEC", "becCurrent")

    addSourceField(widget, "Emisora: voltaje", "radioVoltage")
    addSourceField(widget, "Emisora: voltaje RTC", "rtcVoltage")
    addSourceField(widget, "Emisora: clock", "radioClock")
    addSourceField(widget, "Emisora: RAM", "radioRam")

    addSourceField(widget, "Interruptor 1", "channel1")
    addTextField(widget, "Texto interruptor 1", "switchLabel1")
    addSourceField(widget, "Interruptor 2", "channel2")
    addTextField(widget, "Texto interruptor 2", "switchLabel2")
    addSourceField(widget, "Interruptor 3", "channel3")
    addTextField(widget, "Texto interruptor 3", "switchLabel3")
    addSourceField(widget, "Interruptor 4", "channel4")
    addTextField(widget, "Texto interruptor 4", "switchLabel4")
end

local function read(widget)
    for _, key in ipairs(SENSOR_KEYS) do
        widget.sources[key] = storage.read(key)
    end

    widget.labels = widget.labels or {}

    for _, key in ipairs(SWITCH_LABEL_KEYS) do
        widget.labels[key] = storage.read(key) or ""
    end
end

local function write(widget)
    for _, key in ipairs(SENSOR_KEYS) do
        storage.write(key, widget.sources[key])
    end

    widget.labels = widget.labels or {}

    for _, key in ipairs(SWITCH_LABEL_KEYS) do
        storage.write(key, widget.labels[key] or "")
    end
end

local widgetDefinition = {
    key = "gauges",
    name = widgetName,
    create = create,
    paint = paint,
    wakeup = wakeup,
    configure = configure,
    read = read,
    write = write,
}

local function init()
    if system and system.registerWidget then
        system.registerWidget({
            key = widgetDefinition.key,
            name = widgetDefinition.name,
            create = widgetDefinition.create,
            paint = widgetDefinition.paint,
            wakeup = widgetDefinition.wakeup,
            configure = widgetDefinition.configure,
            read = widgetDefinition.read,
            write = widgetDefinition.write,
        })
    end
end

widgetDefinition.init = init

return widgetDefinition
