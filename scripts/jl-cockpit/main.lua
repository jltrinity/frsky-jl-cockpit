-- Hybrid cockpit for FrSky X20 / ETHOS.
--
-- Install this folder as:
--   /scripts/jl-cockpit/main.lua

local SENSOR_KEYS = {
    "lt1Source",
    "lt2Source",
    "lb1Source",
    "lb2Source",
    "rt1Source",
    "rt2Source",
    "rb1Source",
    "rb2Source",
    "gauge1",
    "gauge2",
    "gauge3",
    "center1",
    "center2",
    "center3",
    "switch1",
    "switch2",
    "switch3",
    "switch4",
}

local SWITCH_KEYS = {
    "switch1",
    "switch2",
    "switch3",
    "switch4",
}

local SWITCH_LABEL_KEYS = {
    "switchLabel1",
    "switchLabel2",
    "switchLabel3",
    "switchLabel4",
}

local SIDE_PANEL_TITLE_KEYS = {
    left = {
        "panelTitleLT",
        "panelTitleLB",
    },
    right = {
        "panelTitleRT",
        "panelTitleRB",
    },
}

local SIDE_BLOCK_KEYS = {
    left = {
        { "lt1Source", "lt2Source" },
        { "lb1Source", "lb2Source" },
    },
    right = {
        { "rt1Source", "rt2Source" },
        { "rb1Source", "rb2Source" },
    },
}

local SIDE_BLOCK_TITLE_KEYS = {
    lt1Source = "lt1Title",
    lt2Source = "lt2Title",
    lb1Source = "lb1Title",
    lb2Source = "lb2Title",
    rt1Source = "rt1Title",
    rt2Source = "rt2Title",
    rb1Source = "rb1Title",
    rb2Source = "rb2Title",
}

local LABEL_KEYS = {
    "switchLabel1",
    "switchLabel2",
    "switchLabel3",
    "switchLabel4",
    "panelTitleLT",
    "panelTitleLB",
    "panelTitleRT",
    "panelTitleRB",
    "lt1Title",
    "lt2Title",
    "lb1Title",
    "lb2Title",
    "rt1Title",
    "rt2Title",
    "rb1Title",
    "rb2Title",
    "gauge1Title",
    "gauge2Title",
    "gauge3Title",
    "gauge1Min",
    "gauge2Min",
    "gauge3Min",
    "gauge1Max",
    "gauge2Max",
    "gauge3Max",
    "centerTitle",
    "center1Title",
    "center2Title",
    "center3Title",
}

local CENTER_GAUGE_KEYS = {
    "gauge1",
    "gauge2",
    "gauge3",
}

local CENTER_VALUE_KEYS = {
    "center1",
    "center2",
    "center3",
}

local CENTER_GAUGE_TITLE_KEYS = {
    gauge1 = "gauge1Title",
    gauge2 = "gauge2Title",
    gauge3 = "gauge3Title",
}

local CENTER_GAUGE_MIN_KEYS = {
    gauge1 = "gauge1Min",
    gauge2 = "gauge2Min",
    gauge3 = "gauge3Min",
}

local CENTER_GAUGE_MAX_KEYS = {
    gauge1 = "gauge1Max",
    gauge2 = "gauge2Max",
    gauge3 = "gauge3Max",
}

local CENTER_VALUE_TITLE_KEYS = {
    center1 = "center1Title",
    center2 = "center2Title",
    center3 = "center3Title",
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
local CENTER_VALUE_FONT = FONT_XL or FONT_L

local function widgetName()
    return "jl-cockpit"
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

local function formatTelemetryValue(value)
    local number = value or 0

    if math.abs(number) < 100 then
        return formatNumber(number, 1)
    end

    return formatNumber(number, 0)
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

    return sourceLabel(source, "Switch " .. tostring(index))
end

local function defaultTelemetryTitle(key)
    local prefix, number = key:match("^(%a+)(%d+)$")

    if prefix == "gauge" then
        return "Gauge " .. number
    end

    if prefix == "center" then
        return "Center value " .. number
    end

    if prefix == "left" or prefix == "right" then
        return prefix .. "-" .. number
    end

    return key
end

local function anglePoint(cx, cy, radius, angleDeg)
    local angle = math.rad(angleDeg)

    return cx + math.cos(angle) * radius, cy + math.sin(angle) * radius
end

local function drawGauge(x, y, width, height, title, value, minimum, maximum, unit, color)
    value = value or 0
    color = color or COLORS.cyan
    minimum = minimum or 0
    maximum = maximum or 100

    if maximum <= minimum then
        maximum = minimum + 1
    end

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

    drawText(x + 7, y + height - 12, formatTelemetryValue(minimum), 0, COLORS.dim, FONT_XXS)
    drawText(x + width - 7, y + height - 12, formatTelemetryValue(maximum), RIGHT, COLORS.dim, FONT_XXS)
    drawText(cx, y + height - 25, formatTelemetryValue(value), CENTERED, COLORS.white, FONT_STD)
end

local function sidePanelTitle(widget, side, index)
    local key = SIDE_PANEL_TITLE_KEYS[side][index]
    local label = widget.labels and widget.labels[key]

    if label and label ~= "" then
        return label
    end

    return side .. "-" .. tostring(index)
end

local function sideBlockTitle(widget, key)
    local titleKey = SIDE_BLOCK_TITLE_KEYS[key]
    local label = widget.labels and widget.labels[titleKey]

    if label and label ~= "" then
        return label
    end

    return sourceLabel(widget.sources[key], defaultTelemetryTitle(key))
end

local function drawSideBlock(x, y, width, height, title, value, configured)
    lcd.color(COLORS.panelDark)
    lcd.drawFilledRectangle(x, y, width, height)

    lcd.color(COLORS.border)
    lcd.drawRectangle(x, y, width, height)

    drawText(x + 6, y + 5, title, 0, COLORS.dim, FONT_XS)

    if configured then
        drawText(x + width - 6, y + height - 28, formatTelemetryValue(value), RIGHT, COLORS.white, FONT_L)
    else
        drawText(x + width - 6, y + height - 28, "--", RIGHT, COLORS.dim, FONT_L)
    end
end

local function drawSidePanel(x, y, width, height, title, firstKey, secondKey, widget)
    local blockGap = 4
    local blockHeight = math.floor((height - 25 - blockGap) / 2)
    local blockX = x + 6
    local blockWidth = width - 12
    local firstY = y + 20

    drawPanel(x, y, width, height, title)
    drawSideBlock(blockX, firstY, blockWidth, blockHeight, sideBlockTitle(widget, firstKey), widget.values[firstKey], widget.sources[firstKey] ~= nil)
    drawSideBlock(blockX, firstY + blockHeight + blockGap, blockWidth, blockHeight, sideBlockTitle(widget, secondKey), widget.values[secondKey], widget.sources[secondKey] ~= nil)
end

local function drawSideColumn(x, y, width, height, gap, side, widget)
    local panelHeight = math.floor((height - gap) / 2)
    local panels = SIDE_BLOCK_KEYS[side]

    drawSidePanel(x, y, width, panelHeight, sidePanelTitle(widget, side, 1), panels[1][1], panels[1][2], widget)
    drawSidePanel(x, y + panelHeight + gap, width, panelHeight, sidePanelTitle(widget, side, 2), panels[2][1], panels[2][2], widget)
end

local function centerGaugeTitle(widget, key)
    local titleKey = CENTER_GAUGE_TITLE_KEYS[key]
    local label = widget.labels and widget.labels[titleKey]

    if label and label ~= "" then
        return label
    end

    return sourceLabel(widget.sources[key], defaultTelemetryTitle(key))
end

local function centerValueTitle(widget, key)
    local titleKey = CENTER_VALUE_TITLE_KEYS[key]
    local label = widget.labels and widget.labels[titleKey]

    if label and label ~= "" then
        return label
    end

    return sourceLabel(widget.sources[key], defaultTelemetryTitle(key))
end

local function centerGaugeRange(widget, key, defaultMinimum, defaultMaximum)
    local minimumKey = CENTER_GAUGE_MIN_KEYS[key]
    local maximumKey = CENTER_GAUGE_MAX_KEYS[key]
    local minimum = tonumber(widget.labels and widget.labels[minimumKey]) or defaultMinimum
    local maximum = tonumber(widget.labels and widget.labels[maximumKey]) or defaultMaximum

    if maximum <= minimum then
        maximum = minimum + 1
    end

    return minimum, maximum
end

local function centerPanelTitle(widget)
    local label = widget.labels and widget.labels.centerTitle

    if label and label ~= "" then
        return label
    end

    return "center-title"
end

local function drawCenterValueBlock(x, y, width, height, title, value, configured)
    lcd.color(COLORS.panelDark)
    lcd.drawFilledRectangle(x + 2, y + 2, width - 4, height - 4)

    lcd.color(COLORS.border)
    lcd.drawRectangle(x + 2, y + 2, width - 4, height - 4)

    drawText(x + 8, y + 7, title, 0, COLORS.dim, FONT_XS)

    if configured then
        drawText(x + width - 8, y + math.floor(height / 2) - 5, formatTelemetryValue(value), RIGHT, COLORS.white, CENTER_VALUE_FONT)
    else
        drawText(x + width - 8, y + math.floor(height / 2) - 5, "--", RIGHT, COLORS.dim, CENTER_VALUE_FONT)
    end
end

local function drawCenterPanel(x, y, width, height, widget)
    local values = widget.values
    local cellWidth = math.floor((width - 18) / 3)
    local cellHeight = math.floor((height - 28) / 2)
    local firstX = x + 6
    local firstY = y + 20
    local secondY = firstY + cellHeight

    drawPanel(x, y, width, height, centerPanelTitle(widget))

    for index, key in ipairs(CENTER_GAUGE_KEYS) do
        local gaugeX = firstX + ((index - 1) * (cellWidth + 3))
        local minimum, maximum = centerGaugeRange(widget, key, 0, 100)
        local color = (index == 1 and COLORS.cyan) or (index == 2 and COLORS.amber) or COLORS.white

        drawGauge(gaugeX, firstY, cellWidth, cellHeight - 3, centerGaugeTitle(widget, key), values[key], minimum, maximum, "", color)
    end

    for index, key in ipairs(CENTER_VALUE_KEYS) do
        local blockX = firstX + ((index - 1) * (cellWidth + 3))

        drawCenterValueBlock(blockX, secondY, cellWidth, cellHeight - 3, centerValueTitle(widget, key), values[key], widget.sources[key] ~= nil)
    end
end

local function switchPosition(value)
    value = value or 0

    if value > 30 then
        return "TOP", -1, COLORS.green
    end

    if value < -30 then
        return "DOWN", 1, COLORS.red
    end

    return "CENTER", 0, COLORS.amber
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
        labels = {},
    }

    for _, key in ipairs(SENSOR_KEYS) do
        widget.values[key] = 0
        widget.sources[key] = nil
    end

    for _, key in ipairs(SWITCH_LABEL_KEYS) do
        widget.labels[key] = ""
    end

    for _, key in ipairs(LABEL_KEYS) do
        widget.labels[key] = widget.labels[key] or ""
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

local function paint(widget)
    local screenWidth, screenHeight = lcd.getWindowSize()
    local gap = 5
    local flightHeight = math.floor(screenHeight * 0.22)
    local contentHeight = screenHeight - flightHeight - (gap * 3)
    local sideWidth = math.floor(screenWidth * 0.20)
    local mainX = (gap * 2) + sideWidth
    local escWidth = screenWidth - (sideWidth * 2) - (gap * 4)
    local rightX = mainX + escWidth + gap

    lcd.color(COLORS.background)
    lcd.drawFilledRectangle(0, 0, screenWidth, screenHeight)

    drawSideColumn(gap, gap, sideWidth, contentHeight, gap, "left", widget)
    drawCenterPanel(mainX, gap, escWidth, contentHeight, widget)
    drawSideColumn(rightX, gap, sideWidth, contentHeight, gap, "right", widget)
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

        widget.readIndex = widget.readIndex + 1

        if widget.readIndex > keyCount then
            widget.readIndex = 1
            break
        end
    end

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
    addTextField(widget, "Panel title LT", "panelTitleLT")
    addSourceField(widget, "LT1 Source", "lt1Source")
    addTextField(widget, "LT1 Title", "lt1Title")
    addSourceField(widget, "LT2 Source", "lt2Source")
    addTextField(widget, "LT2 Title", "lt2Title")

    addTextField(widget, "Panel title LB", "panelTitleLB")
    addSourceField(widget, "LB1 Source", "lb1Source")
    addTextField(widget, "LB1 Title", "lb1Title")
    addSourceField(widget, "LB2 Source", "lb2Source")
    addTextField(widget, "LB2 Title", "lb2Title")

    addTextField(widget, "Panel title RT", "panelTitleRT")
    addSourceField(widget, "RT1 Source", "rt1Source")
    addTextField(widget, "RT1 Title", "rt1Title")
    addSourceField(widget, "RT2 Source", "rt2Source")
    addTextField(widget, "RT2 Title", "rt2Title")

    addTextField(widget, "Panel title RB", "panelTitleRB")
    addSourceField(widget, "RB1 Source", "rb1Source")
    addTextField(widget, "RB1 Title", "rb1Title")
    addSourceField(widget, "RB2 Source", "rb2Source")
    addTextField(widget, "RB2 Title", "rb2Title")

    addTextField(widget, "Center title", "centerTitle")

    addSourceField(widget, "Gauge 1 source", "gauge1")
    addTextField(widget, "Gauge 1 title", "gauge1Title")
    addTextField(widget, "Gauge 1 min", "gauge1Min")
    addTextField(widget, "Gauge 1 max", "gauge1Max")

    addSourceField(widget, "Gauge 2 source", "gauge2")
    addTextField(widget, "Gauge 2 title", "gauge2Title")
    addTextField(widget, "Gauge 2 min", "gauge2Min")
    addTextField(widget, "Gauge 2 max", "gauge2Max")

    addSourceField(widget, "Gauge 3 source", "gauge3")
    addTextField(widget, "Gauge 3 title", "gauge3Title")
    addTextField(widget, "Gauge 3 min", "gauge3Min")
    addTextField(widget, "Gauge 3 max", "gauge3Max")

    addSourceField(widget, "Center value 1 source", "center1")
    addTextField(widget, "Center value 1 title", "center1Title")
    addSourceField(widget, "Center value 2 source", "center2")
    addTextField(widget, "Center value 2 title", "center2Title")
    addSourceField(widget, "Center value 3 source", "center3")
    addTextField(widget, "Center value 3 title", "center3Title")

    addSourceField(widget, "Switch 1", "switch1")
    addTextField(widget, "Switch text 1", "switchLabel1")
    addSourceField(widget, "Switch 2", "switch2")
    addTextField(widget, "Switch text 2", "switchLabel2")
    addSourceField(widget, "Switch 3", "switch3")
    addTextField(widget, "Switch text 3", "switchLabel3")
    addSourceField(widget, "Switch 4", "switch4")
    addTextField(widget, "Switch text 4", "switchLabel4")
end

local function read(widget)
    for _, key in ipairs(SENSOR_KEYS) do
        widget.sources[key] = storage.read(key)
    end

    widget.labels = widget.labels or {}

    for _, key in ipairs(LABEL_KEYS) do
        widget.labels[key] = storage.read(key) or ""
    end
end

local function write(widget)
    for _, key in ipairs(SENSOR_KEYS) do
        storage.write(key, widget.sources[key])
    end

    widget.labels = widget.labels or {}

    for _, key in ipairs(LABEL_KEYS) do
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
