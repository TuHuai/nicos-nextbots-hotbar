if game.GameId ~= 3717264063 and game.GameId ~= 3800167095 then return end
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
if not game:IsLoaded() then game.Loaded:Wait() end
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local env = (getgenv and getgenv()) or _G
local CONFIG_FILE = "nnb_Hotbar_Config.json"
local DELETE_CONFIG_ON_UNLOAD = false
local FOLDERS = {
    userIcon = "nnb_Hotbar_Icon",
    menuIcon = "nnb_Hotbar_MenuIconCache",
    gif = "nnb_Hotbar_GifCache",
    tiff = "nnb_Hotbar_TiffCache",
}
function FOLDERS.ensure(name)
    if not makefolder then return false end
    return (pcall(function()
        if not (isfolder and isfolder(name)) then makefolder(name) end
    end))
end
FOLDERS.ensure(FOLDERS.userIcon)
if env.__NicoHotbar and env.__NicoHotbar.unload then
    pcall(env.__NicoHotbar.unload)
end
local unloaded = false
local notify = function(_) end
local applyMode, resetAll, unload
local rewriteApply = nil
local DEFAULTS = {
    native = false,
    rewrite = false,
    slotSize = 60,
    slotSpacing = 5,
    cornerRadius = 10,
    posX = 50,
    posY = -1,
    displayOrder = 120,
    iconScale = 80,
    slotIcons = { "", "", "", "", "", "", "", "", "", "" },
    slotA = 25, slotR = 0, slotG = 0, slotB = 0,
    showNumber = true,
    numberSize = 14,
    numberA = 50, numberR = 255, numberG = 255, numberB = 255,
    showNameFallback = true,
    nameSize = 14,
    nameA = 100, nameR = 255, nameG = 255, nameB = 255,
    showEquipHighlight = true,
    highlightScale = 110,
    highlightA = 25, highlightR = 255, highlightG = 255, highlightB = 255,
    itemDragging = true,
    showTooltip = true,
    showBorder = false,
    borderThickness = 2,
    borderA = 100, borderR = 255, borderG = 255, borderB = 255,
}
local RANGES = {
    slotSize = { 0, 120 },
    slotSpacing = { 0, 30 },
    cornerRadius = { 0, 50 },
    posX = { 0, 100 },
    posY = { 0, 100 },
    displayOrder = { 0, 1000 },
    iconScale = { 0, 100 },
    numberSize = { 8, 32 },
    nameSize = { 8, 32 },
    highlightScale = { 80, 130 },
    borderThickness = { 1, 10 },
}
local ALPHA_KEYS = {}
for _, p in ipairs({ "slot", "number", "name", "highlight", "border" }) do
    RANGES[p .. "A"] = { 0, 100 }
    RANGES[p .. "R"] = { 0, 255 }
    RANGES[p .. "G"] = { 0, 255 }
    RANGES[p .. "B"] = { 0, 255 }
    ALPHA_KEYS[p .. "A"] = true
end
local function copyValue(v)
    if type(v) == "table" then return table.clone(v) end
    return v
end
local function loadConfig()
    local cfg = {}
    for k, v in pairs(DEFAULTS) do cfg[k] = copyValue(v) end
    if isfile and readfile then
        local ok, data = pcall(function()
            if isfile(CONFIG_FILE) then
                return HttpService:JSONDecode(readfile(CONFIG_FILE))
            end
        end)
        if ok and type(data) == "table" then
            for k, def in pairs(DEFAULTS) do
                local v = data[k]
                if type(def) == "boolean" then
                    if type(v) == "boolean" then cfg[k] = v end
                elseif type(def) == "table" then
                    if type(v) == "table" then
                        for i = 1, #def do
                            if type(v[i]) == "string" then cfg[k][i] = v[i] end
                        end
                    end
                elseif type(v) == "number" and v == v then
                    if k == "posY" and v < 0 then
                        cfg[k] = -1
                    elseif ALPHA_KEYS[k] then
                        cfg[k] = math.clamp(v, 0, 100)
                    else
                        cfg[k] = math.clamp(math.floor(v + 0.5), RANGES[k][1], RANGES[k][2])
                    end
                end
            end
        end
    end
    if cfg.native and cfg.rewrite then cfg.rewrite = false end
    return cfg
end
local state = loadConfig()
local startNativeMode, startRewriteMode = state.native, state.rewrite
state.native, state.rewrite = false, false
local function saveConfig()
    if not writefile then return end
    local ok = pcall(function()
        local data = {}
        for k in pairs(DEFAULTS) do data[k] = state[k] end
        writefile(CONFIG_FILE, HttpService:JSONEncode(data))
    end)
    if not ok then notify("Failed to save config") end
end
local saveToken, savePending = 0, false
local function scheduleSave()
    savePending = true
    saveToken = saveToken + 1
    local my = saveToken
    task.delay(0.4, function()
        if unloaded or saveToken ~= my or not savePending then return end
        savePending = false
        saveConfig()
    end)
end
local function rgb(prefix)
    return Color3.fromRGB(state[prefix .. "R"], state[prefix .. "G"], state[prefix .. "B"])
end
local function alpha(prefix)
    return 1 - state[prefix .. "A"] / 100
end
local function nativeGap(screenH)
    local s = DEFAULTS.slotSpacing
    return screenH * 0.025 + s - (state.slotSize + s * 2) * 0.025
end
local function createImageLibrary()
    local GIF_PREFIX = "nnb_GifFrame_"
    local TIFF_PREFIX = "nnb_TiffImage_"
    local GIF_MAX_SIDE = 2048
    local GIF_MAX_FRAMES = 120
    local GIF_THUMB_SIDE = 512
    local GIF_THUMB_FRAMES = 60
    local TIFF_MAX_SIDE = 2048
    local TIFF_THUMB_SIDE = 512
    local EXTENSIONS = {
        png = true, jpg = true, jpeg = true, gif = true, bmp = true, tga = true,
        tif = true, tiff = true, webp = true, heic = true, heif = true, avif = true,
    }
    local ENGINE_UNSURE = { webp = true, heic = true, heif = true, avif = true }
    local getAsset = getcustomasset or getsynasset
    local cache = {}
    local library = {}
    local crcTable = table.create(256, 0)
    for n = 0, 255 do
        local c = n
        for _ = 1, 8 do
            if bit32.band(c, 1) == 1 then
                c = bit32.bxor(0xEDB88320, bit32.rshift(c, 1))
            else
                c = bit32.rshift(c, 1)
            end
        end
        crcTable[n + 1] = c
    end
    local function writeBig(buf, offset, value)
        buffer.writeu8(buf, offset, bit32.extract(value, 24, 8))
        buffer.writeu8(buf, offset + 1, bit32.extract(value, 16, 8))
        buffer.writeu8(buf, offset + 2, bit32.extract(value, 8, 8))
        buffer.writeu8(buf, offset + 3, bit32.extract(value, 0, 8))
    end
    local function crc32(buf, from, length)
        local c = 0xFFFFFFFF
        for i = from, from + length - 1 do
            c = bit32.bxor(crcTable[bit32.band(bit32.bxor(c, buffer.readu8(buf, i)), 255) + 1], bit32.rshift(c, 8))
        end
        return bit32.bxor(c, 0xFFFFFFFF)
    end
    local function encodePng(pixels, width, height)
        local rowSize = width * 4 + 1
        local rawSize = rowSize * height
        local raw = buffer.create(rawSize)
        for y = 0, height - 1 do
            buffer.copy(raw, y * rowSize + 1, pixels, y * width * 4, width * 4)
        end
        local blocks = math.ceil(rawSize / 65535)
        local idatSize = 2 + blocks * 5 + rawSize + 4
        local out = buffer.create(8 + 25 + 12 + idatSize + 12)
        buffer.writestring(out, 0, "\137PNG\r\n\26\n")
        writeBig(out, 8, 13)
        buffer.writestring(out, 12, "IHDR")
        writeBig(out, 16, width)
        writeBig(out, 20, height)
        buffer.writeu8(out, 24, 8)
        buffer.writeu8(out, 25, 6)
        writeBig(out, 29, crc32(out, 12, 17))
        writeBig(out, 33, idatSize)
        buffer.writestring(out, 37, "IDAT")
        buffer.writeu8(out, 41, 0x78)
        buffer.writeu8(out, 42, 0x01)
        local offset, position = 43, 0
        for block = 1, blocks do
            local length = math.min(65535, rawSize - position)
            buffer.writeu8(out, offset, block == blocks and 1 or 0)
            buffer.writeu16(out, offset + 1, length)
            buffer.writeu16(out, offset + 3, 65535 - length)
            buffer.copy(out, offset + 5, raw, position, length)
            offset = offset + 5 + length
            position = position + length
        end
        local a, b = 1, 0
        for i = 0, rawSize - 1 do
            a = a + buffer.readu8(raw, i)
            if a >= 65521 then a = a - 65521 end
            b = (b + a) % 65521
        end
        writeBig(out, offset, b * 65536 + a)
        offset = offset + 4
        writeBig(out, offset, crc32(out, 37, idatSize + 4))
        offset = offset + 4
        writeBig(out, offset, 0)
        buffer.writestring(out, offset + 4, "IEND")
        writeBig(out, offset + 8, crc32(out, offset + 4, 4))
        return buffer.tostring(out)
    end
    local function parseGif(data)
        local width, height = string.unpack("<I2I2", data, 7)
        local packed = string.byte(data, 11)
        local position = 14
        local globalPalette, globalCount
        if bit32.btest(packed, 128) then
            globalCount = bit32.lshift(2, bit32.band(packed, 7))
            globalPalette = position
            position = position + globalCount * 3
        end
        local function readBlocks()
            local parts = {}
            while true do
                local length = string.byte(data, position)
                if not length or length == 0 then
                    position = position + 1
                    break
                end
                table.insert(parts, string.sub(data, position + 1, position + length))
                position = position + length + 1
            end
            return table.concat(parts)
        end
        local frames = {}
        local control = nil
        while position <= #data do
            local marker = string.byte(data, position)
            if marker == 0x21 then
                local label = string.byte(data, position + 1)
                position = position + 2
                local block = readBlocks()
                if label == 0xF9 and #block >= 4 then
                    local flags, low, high, index = string.byte(block, 1, 4)
                    control = {
                        disposal = bit32.extract(flags, 2, 3),
                        transparent = bit32.btest(flags, 1) and index or nil,
                        delay = low + high * 256,
                    }
                end
            elseif marker == 0x2C then
                local left, top, w, h = string.unpack("<I2I2I2I2", data, position + 1)
                local flags = string.byte(data, position + 9)
                position = position + 10
                local palette, count = globalPalette, globalCount
                if bit32.btest(flags, 128) then
                    count = bit32.lshift(2, bit32.band(flags, 7))
                    palette = position
                    position = position + count * 3
                end
                local minCode = string.byte(data, position)
                position = position + 1
                table.insert(frames, {
                    left = left, top = top, width = w, height = h,
                    interlaced = bit32.btest(flags, 64),
                    palette = palette, count = count,
                    minCode = minCode, codes = readBlocks(),
                    control = control or { disposal = 0, delay = 10 },
                })
                control = nil
            else
                break
            end
        end
        return width, height, frames
    end
    local function decodeLzw(codes, minCode, total)
        local output = buffer.create(total)
        local clearCode = bit32.lshift(1, minCode)
        local endCode = clearCode + 1
        local prefix, suffix = table.create(4096, 0), table.create(4096, 0)
        local first, lengths = table.create(4096, 0), table.create(4096, 0)
        for i = 0, clearCode - 1 do
            suffix[i + 1], first[i + 1], lengths[i + 1] = i, i, 1
        end
        local codeSize, nextCode = minCode + 1, clearCode + 2
        local accumulator, bits, position, written = 0, 0, 1, 0
        local previous = nil
        while written < total do
            while bits < codeSize do
                local byte = string.byte(codes, position)
                if not byte then return output end
                accumulator = accumulator + bit32.lshift(byte, bits)
                bits = bits + 8
                position = position + 1
            end
            local code = bit32.band(accumulator, bit32.lshift(1, codeSize) - 1)
            accumulator = bit32.rshift(accumulator, codeSize)
            bits = bits - codeSize
            if code == clearCode then
                codeSize, nextCode = minCode + 1, clearCode + 2
                previous = nil
            elseif code == endCode then
                break
            elseif previous == nil then
                buffer.writeu8(output, written, suffix[code + 1])
                written = written + 1
                previous = code
            else
                if code > nextCode then break end
                local head = code < nextCode and first[code + 1] or first[previous + 1]
                if nextCode < 4096 then
                    prefix[nextCode + 1] = previous
                    suffix[nextCode + 1] = head
                    first[nextCode + 1] = first[previous + 1]
                    lengths[nextCode + 1] = lengths[previous + 1] + 1
                    nextCode = nextCode + 1
                    if nextCode == bit32.lshift(1, codeSize) and codeSize < 12 then
                        codeSize = codeSize + 1
                    end
                end
                local length = lengths[code + 1]
                local walk = code
                for i = written + length - 1, written, -1 do
                    if i < total then buffer.writeu8(output, i, suffix[walk + 1]) end
                    walk = prefix[walk + 1]
                end
                written = written + length
                previous = code
            end
        end
        return output
    end
    local function renderGif(data, maxSide, maxFrames, emit)
        local width, height, frames = parseGif(data)
        assert(width > 0 and height > 0 and width * height <= 4194304, "GIF is too large")
        assert(#frames > 0, "GIF has no frames")
        local scale = math.min(1, maxSide / math.max(width, height))
        local outW = math.max(1, math.floor(width * scale + 0.5))
        local outH = math.max(1, math.floor(height * scale + 0.5))
        local canvas = buffer.create(width * height * 4)
        local stride = math.max(1, math.ceil(#frames / maxFrames))
        local delays, pendingDelay = {}, 0
        local lastYield = os.clock()
        for index, frame in ipairs(frames) do
            if unloaded then error("Cancelled") end
            local control = frame.control
            local backup = nil
            if control.disposal == 3 then
                backup = buffer.create(width * height * 4)
                buffer.copy(backup, 0, canvas)
            end
            local indices = decodeLzw(frame.codes, frame.minCode, frame.width * frame.height)
            local colors = {}
            for i = 0, (frame.count or 0) - 1 do
                local r, g, b = string.byte(data, frame.palette + i * 3, frame.palette + i * 3 + 2)
                colors[i] = (r or 0) + (g or 0) * 256 + (b or 0) * 65536 + 4278190080
            end
            local rows = {}
            if frame.interlaced then
                local starts, steps = { 0, 4, 2, 1 }, { 8, 8, 4, 2 }
                for pass = 1, 4 do
                    for y = starts[pass], frame.height - 1, steps[pass] do
                        table.insert(rows, y)
                    end
                end
            end
            for row = 0, frame.height - 1 do
                local y = frame.top + (frame.interlaced and rows[row + 1] or row)
                if y < height then
                    for column = 0, math.min(frame.width, width - frame.left) - 1 do
                        local value = buffer.readu8(indices, row * frame.width + column)
                        if value ~= control.transparent and colors[value] then
                            buffer.writeu32(canvas, (y * width + frame.left + column) * 4, colors[value])
                        end
                    end
                end
            end
            local delay = control.delay <= 1 and 0.1 or control.delay / 100
            pendingDelay = pendingDelay + delay
            if index % stride == 0 or index == #frames then
                local pixels = buffer.create(outW * outH * 4)
                for y = 0, outH - 1 do
                    local sy = math.floor((y + 0.5) * height / outH)
                    for x = 0, outW - 1 do
                        local sx = math.floor((x + 0.5) * width / outW)
                        buffer.writeu32(pixels, (y * outW + x) * 4, buffer.readu32(canvas, (sy * width + sx) * 4))
                    end
                end
                table.insert(delays, pendingDelay)
                pendingDelay = 0
                emit(#delays, encodePng(pixels, outW, outH))
            end
            if control.disposal == 2 then
                for y = frame.top, math.min(height, frame.top + frame.height) - 1 do
                    local span = math.min(frame.width, width - frame.left)
                    if span > 0 then buffer.fill(canvas, (y * width + frame.left) * 4, 0, span * 4) end
                end
            elseif backup then
                canvas = backup
            end
            if os.clock() - lastYield > 0.012 then
                task.wait()
                lastYield = os.clock()
            end
        end
        return delays
    end
    local function unpackBits(data, expected)
        local out = buffer.create(expected)
        local position, written = 1, 0
        while written < expected and position <= #data do
            local n = string.byte(data, position)
            position = position + 1
            if n < 128 then
                for i = 0, n do
                    if written < expected then
                        buffer.writeu8(out, written, string.byte(data, position + i) or 0)
                        written = written + 1
                    end
                end
                position = position + n + 1
            elseif n > 128 then
                local value = string.byte(data, position) or 0
                for _ = 1, 257 - n do
                    if written < expected then
                        buffer.writeu8(out, written, value)
                        written = written + 1
                    end
                end
                position = position + 1
            end
        end
        return out
    end
    local function tiffLzw(data, expected)
        local out = buffer.create(expected)
        local prefix, suffix = table.create(4096, 0), table.create(4096, 0)
        local first, lengths = table.create(4096, 0), table.create(4096, 0)
        for i = 0, 255 do
            suffix[i + 1], first[i + 1], lengths[i + 1] = i, i, 1
        end
        local codeSize, nextCode = 9, 258
        local accumulator, bits, position, written = 0, 0, 1, 0
        local previous = nil
        while written < expected do
            while bits < codeSize do
                local byte = string.byte(data, position)
                if not byte then return out end
                accumulator = accumulator * 256 + byte
                bits = bits + 8
                position = position + 1
            end
            bits = bits - codeSize
            local code = math.floor(accumulator / 2 ^ bits)
            accumulator = accumulator % 2 ^ bits
            if code == 256 then
                codeSize, nextCode = 9, 258
                previous = nil
            elseif code == 257 then
                break
            elseif previous == nil then
                buffer.writeu8(out, written, suffix[code + 1])
                written = written + 1
                previous = code
            else
                if code > nextCode then break end
                local head = code < nextCode and first[code + 1] or first[previous + 1]
                if nextCode < 4096 then
                    prefix[nextCode + 1] = previous
                    suffix[nextCode + 1] = head
                    first[nextCode + 1] = first[previous + 1]
                    lengths[nextCode + 1] = lengths[previous + 1] + 1
                    nextCode = nextCode + 1
                    if nextCode == bit32.lshift(1, codeSize) - 1 and codeSize < 12 then
                        codeSize = codeSize + 1
                    end
                end
                local length = lengths[code + 1]
                local walk = code
                for i = written + length - 1, written, -1 do
                    if i < expected then buffer.writeu8(out, i, suffix[walk + 1]) end
                    walk = prefix[walk + 1]
                end
                written = written + length
                previous = code
            end
        end
        return out
    end
    local function inflate(data, expected)
        local out = buffer.create(expected)
        local position, written = 3, 0
        local bitBuffer, bitCount = 0, 0
        local function take(n)
            while bitCount < n do
                local byte = string.byte(data, position)
                assert(byte, "Compressed data is incomplete")
                bitBuffer = bitBuffer + byte * 2 ^ bitCount
                bitCount = bitCount + 8
                position = position + 1
            end
            local value = bitBuffer % 2 ^ n
            bitBuffer = math.floor(bitBuffer / 2 ^ n)
            bitCount = bitCount - n
            return value
        end
        local function build(sizes)
            local counts, symbols = {}, {}
            for length = 1, 15 do counts[length] = 0 end
            for _, length in ipairs(sizes) do
                if length > 0 then counts[length] = counts[length] + 1 end
            end
            local offsets, total = {}, 0
            for length = 1, 15 do
                offsets[length] = total
                total = total + counts[length]
            end
            for symbol, length in ipairs(sizes) do
                if length > 0 then
                    offsets[length] = offsets[length] + 1
                    symbols[offsets[length]] = symbol - 1
                end
            end
            return { counts = counts, symbols = symbols }
        end
        local function decode(tree)
            local code, first, index = 0, 0, 0
            for length = 1, 15 do
                code = code + take(1)
                local count = tree.counts[length]
                if code - first < count then return tree.symbols[index + code - first + 1] end
                index = index + count
                first = (first + count) * 2
                code = code * 2
            end
            error("Compressed data is corrupted")
        end
        local function put(value)
            if written < expected then buffer.writeu8(out, written, value) end
            written = written + 1
        end
        local lengthBase = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
        local lengthExtra = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
        local distBase = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
        local distExtra = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
        local order = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }
        local final = 0
        while final == 0 and written < expected do
            final = take(1)
            local kind = take(2)
            if kind == 0 then
                bitBuffer, bitCount = 0, 0
                local low, high = string.byte(data, position, position + 1)
                position = position + 4
                for _ = 1, low + high * 256 do
                    put(string.byte(data, position) or 0)
                    position = position + 1
                end
            else
                local literalSizes, distanceSizes = {}, {}
                if kind == 1 then
                    for i = 0, 287 do
                        literalSizes[i + 1] = i < 144 and 8 or i < 256 and 9 or i < 280 and 7 or 8
                    end
                    for i = 1, 30 do distanceSizes[i] = 5 end
                else
                    local literals = take(5) + 257
                    local distances = take(5) + 1
                    local codes = take(4) + 4
                    local codeSizes = table.create(19, 0)
                    for i = 1, codes do codeSizes[order[i] + 1] = take(3) end
                    local codeTree = build(codeSizes)
                    local all = {}
                    while #all < literals + distances do
                        local symbol = decode(codeTree)
                        local value, repeats = symbol, 1
                        if symbol == 16 then
                            value, repeats = all[#all], take(2) + 3
                        elseif symbol == 17 then
                            value, repeats = 0, take(3) + 3
                        elseif symbol == 18 then
                            value, repeats = 0, take(7) + 11
                        end
                        for _ = 1, repeats do table.insert(all, value) end
                    end
                    for i = 1, literals do literalSizes[i] = all[i] end
                    for i = 1, distances do distanceSizes[i] = all[literals + i] end
                end
                local literalTree, distanceTree = build(literalSizes), build(distanceSizes)
                while written < expected do
                    local symbol = decode(literalTree)
                    if symbol < 256 then
                        put(symbol)
                    elseif symbol == 256 then
                        break
                    else
                        local i = symbol - 256
                        local length = lengthBase[i] + take(lengthExtra[i])
                        local d = decode(distanceTree) + 1
                        local distance = distBase[d] + take(distExtra[d])
                        for _ = 1, length do
                            put(written >= distance and buffer.readu8(out, written - distance) or 0)
                        end
                    end
                end
            end
        end
        return out
    end
    local function renderTiff(data, maxSide)
        local little = string.sub(data, 1, 2) == "II"
        local function u16(offset) return (string.unpack(little and "<I2" or ">I2", data, offset + 1)) end
        local function u32(offset) return (string.unpack(little and "<I4" or ">I4", data, offset + 1)) end
        local directory = u32(4)
        local tags = {}
        for i = 0, u16(directory) - 1 do
            local entry = directory + 2 + i * 12
            local tag, kind, count = u16(entry), u16(entry + 2), u32(entry + 4)
            local size = (kind == 1 and 1) or (kind == 3 and 2) or (kind == 4 and 4)
            if size and count <= 65536 then
                local offset = count * size <= 4 and entry + 8 or u32(entry + 8)
                local values = {}
                for n = 0, count - 1 do
                    local at = offset + n * size
                    values[n + 1] = size == 1 and string.byte(data, at + 1) or size == 2 and u16(at) or u32(at)
                end
                tags[tag] = values
            end
        end
        local function tag(id, default)
            return tags[id] and tags[id][1] or default
        end
        local width, height = tag(256, 0), tag(257, 0)
        local bits, compression = tag(258, 1), tag(259, 1)
        local photometric, samples = tag(262, 1), tag(277, 1)
        local predictor = tag(317, 1)
        assert(width > 0 and height > 0 and width * height <= 4194304, "TIFF is too large")
        assert(not tags[322] and tag(284, 1) == 1, "Tiled or planar TIFF is not supported")
        assert(bits == 8 and photometric <= 3 and samples <= 6, "Only 8-bit grayscale, palette or RGB TIFF is supported")
        local offsets, counts = tags[273], tags[279]
        assert(offsets and counts, "TIFF data is missing")
        local rowBytes = width * samples
        local perStrip = math.min(tag(278, height), height)
        local pixelsRaw = buffer.create(rowBytes * height)
        local lastYield = os.clock()
        for index, offset in ipairs(offsets) do
            local top = (index - 1) * perStrip
            if top >= height then break end
            local rows = math.min(perStrip, height - top)
            local expected = rows * rowBytes
            local chunk = string.sub(data, offset + 1, offset + counts[index])
            local decoded
            if compression == 1 then
                decoded = buffer.create(expected)
                buffer.writestring(decoded, 0, string.sub(chunk, 1, expected))
            elseif compression == 5 then
                decoded = tiffLzw(chunk, expected)
            elseif compression == 8 or compression == 32946 then
                decoded = inflate(chunk, expected)
            elseif compression == 32773 then
                decoded = unpackBits(chunk, expected)
            else
                error("Unsupported TIFF compression", 0)
            end
            if predictor == 2 then
                for row = 0, rows - 1 do
                    for i = row * rowBytes + samples, (row + 1) * rowBytes - 1 do
                        buffer.writeu8(decoded, i, (buffer.readu8(decoded, i) + buffer.readu8(decoded, i - samples)) % 256)
                    end
                end
            end
            buffer.copy(pixelsRaw, top * rowBytes, decoded, 0, expected)
            if os.clock() - lastYield > 0.012 then
                task.wait()
                lastYield = os.clock()
            end
        end
        local scale = math.min(1, maxSide / math.max(width, height))
        local outW = math.max(1, math.floor(width * scale + 0.5))
        local outH = math.max(1, math.floor(height * scale + 0.5))
        local pixels = buffer.create(outW * outH * 4)
        local base = photometric == 2 and 3 or 1
        local hasAlpha = photometric ~= 3 and samples > base
        local premultiplied = tag(338, 2) == 1
        local map = tags[320]
        for y = 0, outH - 1 do
            local sy = math.floor((y + 0.5) * height / outH)
            for x = 0, outW - 1 do
                local sx = math.floor((x + 0.5) * width / outW)
                local at = sy * rowBytes + sx * samples
                local v = buffer.readu8(pixelsRaw, at)
                local r, g, b, a = v, v, v, 255
                if photometric == 2 then
                    g = buffer.readu8(pixelsRaw, at + 1)
                    b = buffer.readu8(pixelsRaw, at + 2)
                elseif photometric == 3 then
                    assert(map, "TIFF palette is missing")
                    r = math.floor(map[v + 1] / 256)
                    g = math.floor(map[256 + v + 1] / 256)
                    b = math.floor(map[512 + v + 1] / 256)
                elseif photometric == 0 then
                    r, g, b = 255 - v, 255 - v, 255 - v
                end
                if hasAlpha then
                    a = buffer.readu8(pixelsRaw, at + base)
                    if premultiplied and a > 0 then
                        r = math.min(255, math.floor(r * 255 / a))
                        g = math.min(255, math.floor(g * 255 / a))
                        b = math.min(255, math.floor(b * 255 / a))
                    end
                end
                buffer.writeu32(pixels, (y * outW + x) * 4, r + g * 256 + b * 65536 + a * 16777216)
            end
        end
        return encodePng(pixels, outW, outH)
    end
    local function hashData(data)
        local h = #data % 2147483647
        local step = math.max(1, math.floor(#data / 4096))
        for i = 1, #data, step do
            h = (h * 31 + string.byte(data, i)) % 2147483647
        end
        return h
    end
    local function cachePath(data, folder, prefix)
        if FOLDERS.ensure(folder) then prefix = folder .. "/" .. prefix end
        return prefix .. #data .. "_" .. hashData(data)
    end
    local function loadGif(data, thumb)
        local gifKey = cachePath(data, FOLDERS.gif, thumb and (GIF_PREFIX .. "t_") or GIF_PREFIX)
        local gifIndexFile = gifKey .. ".json"
        local delays
        pcall(function()
            if isfile(gifIndexFile) then
                local saved = HttpService:JSONDecode(readfile(gifIndexFile))
                for i = 1, #saved do
                    assert(isfile(gifKey .. "_" .. i .. ".png"))
                end
                if #saved > 0 then delays = saved end
            end
        end)
        if not delays then
            delays = renderGif(data, thumb and GIF_THUMB_SIDE or GIF_MAX_SIDE,
                thumb and GIF_THUMB_FRAMES or GIF_MAX_FRAMES, function(i, png)
                    writefile(gifKey .. "_" .. i .. ".png", png)
                end)
            writefile(gifIndexFile, HttpService:JSONEncode(delays))
        end
        local gifFrames, gifEnds, gifTotal = {}, {}, 0
        for i, delay in ipairs(delays) do
            gifFrames[i] = getAsset(gifKey .. "_" .. i .. ".png")
            gifTotal = gifTotal + delay
            gifEnds[i] = gifTotal
        end
        pcall(function() game:GetService("ContentProvider"):PreloadAsync(gifFrames) end)
        return { gifFrames = gifFrames, gifEnds = gifEnds, gifTotal = gifTotal }
    end
    local function loadTiff(data, thumb)
        local tiffFile = cachePath(data, FOLDERS.tiff, thumb and (TIFF_PREFIX .. "thumb_") or TIFF_PREFIX) .. ".png"
        if not (isfile and isfile(tiffFile)) then
            writefile(tiffFile, renderTiff(data, thumb and TIFF_THUMB_SIDE or TIFF_MAX_SIDE))
        end
        return { image = getAsset(tiffFile) }
    end
    local function probeImage(url)
        local provider = game:GetService("ContentProvider")
        local label = Instance.new("ImageLabel")
        label.Image = url
        local status, finished = nil, false
        task.spawn(function()
            pcall(function()
                provider:PreloadAsync({ label }, function(_, result) status = result end)
            end)
            finished = true
        end)
        local started = os.clock()
        while not finished and status ~= Enum.AssetFetchStatus.Failure and os.clock() - started < 8 do
            task.wait(0.05)
        end
        label:Destroy()
        if not status then
            pcall(function() status = provider:GetAssetFetchStatus(url) end)
        end
        if status == Enum.AssetFetchStatus.Failure then return "fail" end
        if status == Enum.AssetFetchStatus.Success or finished then return "ok" end
        return "timeout"
    end
    local function loadAsset(value)
        local assetType
        pcall(function()
            assetType = game:GetService("MarketplaceService"):GetProductInfo(tonumber(value)).AssetTypeId
        end)
        local texture, isDecal = nil, assetType == 13
        if assetType ~= 1 then
            pcall(function()
                local object = game:GetObjects("rbxassetid://" .. value)[1]
                if object and object:IsA("Decal") then
                    isDecal = true
                    if object.Texture ~= "" then texture = object.Texture end
                end
            end)
        end
        local kind = isDecal and "Decal" or assetType == 1 and "Image" or "Decal/Image"
        local image = texture or ("rbxassetid://" .. value)
        local probed = probeImage(image)
        if probed ~= "ok" then
            image = "rbxthumb://type=Asset&id=" .. value .. "&w=420&h=420"
            probed = probeImage(image)
            if probed == "fail" then error("Unable to load this " .. kind .. " ID", 0) end
        end
        return { image = image, kind = kind, confirmed = probed == "ok" }
    end
    local function loadSource(source)
        local kind, value = string.match(source, "^(%a+):(.+)$")
        if kind == "id" and string.match(value, "^%d+$") then
            return loadAsset(value)
        end
        local thumb = kind == "thumb"
        assert(kind == "file" or thumb, "Unrecognized image source")
        assert(getAsset and readfile and isfile, "Your executor cannot read local images")
        local path = FOLDERS.userIcon .. "/" .. value
        assert(isfile(path), "File not found: " .. path)
        local data = readfile(path)
        local head = string.sub(data, 1, 4)
        if head == "GIF8" then
            assert(writefile, "Your executor cannot write files, so GIF cannot be played")
            return loadGif(data, thumb)
        end
        if head == "II*\0" or head == "MM\0*" then
            assert(writefile, "Your executor cannot write files, so TIFF cannot be converted")
            return loadTiff(data, thumb)
        end
        local url = getAsset(path)
        local extension = string.match(string.lower(value), "%.(%w+)$")
        local native = string.sub(data, 1, 4) == "\137PNG" or string.sub(data, 1, 2) == "\255\216"
        if ENGINE_UNSURE[extension] and not native and probeImage(url) ~= "ok" then
            error("Roblox cannot decode " .. string.upper(extension) .. ", please convert it to PNG first", 0)
        end
        return { image = url }
    end
    local function resolve(source, entry)
        local ok, result = pcall(loadSource, source)
        if ok then
            entry.status = "ready"
            entry.image = result.image
            entry.gifFrames, entry.gifEnds, entry.gifTotal = result.gifFrames, result.gifEnds, result.gifTotal
            entry.kind, entry.confirmed = result.kind, result.confirmed
        else
            entry.status = "failed"
            entry.message = tostring(result)
        end
        if unloaded then return end
        for _, fn in ipairs(entry.callbacks) do pcall(fn, entry) end
        table.clear(entry.callbacks)
    end
    function library.request(source, callback)
        local entry = cache[source]
        if entry and entry.status ~= "loading" then
            if callback then callback(entry) end
            return entry
        end
        if entry then
            if callback then table.insert(entry.callbacks, callback) end
            return entry
        end
        entry = { status = "loading", callbacks = { callback } }
        cache[source] = entry
        task.spawn(resolve, source, entry)
        return entry
    end
    local queue, working = {}, false
    function library.preview(name, callback)
        local source = "thumb:" .. name
        local entry = cache[source]
        if entry then
            if entry.status == "loading" then
                table.insert(entry.callbacks, callback)
            else
                pcall(callback, entry)
            end
            return
        end
        entry = { status = "loading", callbacks = { callback } }
        cache[source] = entry
        table.insert(queue, { source = source, entry = entry })
        if working then return end
        working = true
        task.spawn(function()
            while #queue > 0 and not unloaded do
                local job = table.remove(queue, 1)
                resolve(job.source, job.entry)
                task.wait()
            end
            working = false
        end)
    end
    function library.forget(source)
        local entry = cache[source]
        if entry and entry.status ~= "loading" then cache[source] = nil end
    end
    function library.get(source)
        return cache[source]
    end
    function library.current(source)
        local entry = cache[source]
        if not entry or entry.status ~= "ready" then return nil end
        if not entry.gifFrames then return entry.image end
        if #entry.gifFrames == 1 then return entry.gifFrames[1] end
        local now = os.clock() % entry.gifTotal
        for i, finish in ipairs(entry.gifEnds) do
            if now < finish then return entry.gifFrames[i] end
        end
        return entry.gifFrames[#entry.gifFrames]
    end
    function library.thumbnail(name)
        if not getAsset then return nil end
        local extension = string.match(string.lower(name), "%.(%w+)$")
        if extension == "gif" or extension == "tif" or extension == "tiff" or ENGINE_UNSURE[extension] then
            return nil
        end
        local ok, result = pcall(getAsset, FOLDERS.userIcon .. "/" .. name)
        return ok and result or nil
    end
    function library.list()
        local result = {}
        if not listfiles then return result, false end
        FOLDERS.ensure(FOLDERS.userIcon)
        local ok, files = pcall(listfiles, FOLDERS.userIcon)
        if not ok or type(files) ~= "table" then return result, false end
        for _, path in ipairs(files) do
            local name = string.match(path, "([^/\\]+)$")
            local extension = name and string.match(string.lower(name), "%.(%w+)$")
            if extension and EXTENSIONS[extension] then
                table.insert(result, name)
            end
        end
        table.sort(result, function(a, b) return string.lower(a) < string.lower(b) end)
        return result, true
    end
    return library
end
local isMatch = (function()
    local function clean(s: string): string
        return (string.gsub(s, "%s+", ""))
    end
    local function countChars(s: string): {[number]: number}
        local counts: {[number]: number} = {}
        s = clean(s)
        if utf8.len(s) then
            for _, cp in utf8.codes(s) do
                counts[cp] = (counts[cp] or 0) + 1
            end
        else
            for i = 1, #s do
                local b = string.byte(s, i)
                counts[b] = (counts[b] or 0) + 1
            end
        end
        return counts
    end
    local function isSubset(search: string, target: string): boolean
        local sc = countChars(search)
        local tc = countChars(target)
        for cp, n in pairs(sc) do
            if (tc[cp] or 0) < n then
                return false
            end
        end
        return true
    end
    return isSubset
end)()
local images = createImageLibrary()
local FAKE_RES = Vector2.new(1280, 720)
local cam = workspace.CurrentCamera
local active, forceAll = false, false
local isExecutorCall = checkcaller or function() return false end
local hooksReady = nil
local token = 0
local nativeActive = false
local ourGui, lastClone, lastApi
local suppressed = {}
local hiddenNew = {}
local guardConns = {}
local function findModule()
    local ps = lp:FindFirstChild("PlayerScripts")
    if not ps then return nil end
    local pm = ps:FindFirstChild("PlayerModule")
    local m = pm and pm:FindFirstChild("BackpackModule")
    if m and m:IsA("ModuleScript") then return m end
    for _, d in ipairs(ps:GetDescendants()) do
        if d:IsA("ModuleScript") and string.find(string.lower(d.Name), "backpack") then return d end
    end
    return nil
end
local function slotCount(g)
    local bp = g and g:FindFirstChild("Backpack")
    local hb = bp and bp:FindFirstChild("Hotbar")
    if not hb then return nil end
    local n = 0
    for _, c in ipairs(hb:GetChildren()) do
        if tonumber(c.Name) then n = n + 1 end
    end
    return n
end
local function installHooks()
    if not hookmetamethod then return false end
    local wrap = newcclosure or function(f) return f end
    local oldIndex, oldNamecall
    local ok = pcall(function()
        oldIndex = hookmetamethod(game, "__index", wrap(function(self, k)
            if active and (k == "TouchEnabled" or k == "ViewportSize") and (forceAll or not isExecutorCall()) then
                if k == "TouchEnabled" and rawequal(self, UIS) then return false end
                if k == "ViewportSize" and rawequal(self, cam) then return FAKE_RES end
            end
            return oldIndex(self, k)
        end))
        oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local m = getnamecallmethod()
            if active and (forceAll or not isExecutorCall())
                and m == "GetScreenResolution" and rawequal(self, GuiService) then
                return FAKE_RES
            end
            return oldNamecall(self, ...)
        end))
    end)
    if not ok then return false end
    active, forceAll = true, true
    local okT, touch = pcall(function() return UIS.TouchEnabled end)
    active, forceAll = false, false
    return okT and touch == false
end
local function ensureHooks()
    if hooksReady == nil then hooksReady = installHooks() end
    return hooksReady
end
local function retireApi(api)
    if type(api) == "table" then
        pcall(function()
            rawset(api, "IsOpen", false)
            rawset(api, "ModuleName", "BackpackRetired")
        end)
    end
end
local function viaHook(mod)
    lastClone = mod:Clone()
    lastClone.Parent = mod.Parent
    local ok, res = pcall(require, lastClone)
    if not ok then error(res, 0) end
    lastApi = res
    return res
end
local function isBackpackGui(c)
    return c:IsA("ScreenGui") and (c.Name == "BackpackGui" or c.Name == "BackpackGui_old")
end
local function suppress(g, wasEnabled)
    if g == ourGui or not g.Parent then return end
    local rec = suppressed[g]
    if not rec then
        local en = g.Enabled
        if wasEnabled ~= nil then en = wasEnabled end
        rec = {
            name = (g.Name == "BackpackGui_old") and "BackpackGui" or g.Name,
            enabled = en,
        }
        suppressed[g] = rec
        rec.conn = g:GetPropertyChangedSignal("Enabled"):Connect(function()
            if nativeActive and g ~= ourGui and g.Enabled then g.Enabled = false end
        end)
        rec.nconn = g:GetPropertyChangedSignal("Name"):Connect(function()
            if nativeActive and g ~= ourGui and g.Name ~= "BackpackGui_old" then
                g.Name = "BackpackGui_old"
            end
        end)
    end
    if g.Enabled then g.Enabled = false end
    if g.Name ~= "BackpackGui_old" then g.Name = "BackpackGui_old" end
end
local function scanGuis(force)
    if not nativeActive then return end
    for _, c in ipairs(pg:GetChildren()) do
        if isBackpackGui(c) and c ~= ourGui then
            if suppressed[c] or force then
                suppress(c)
            else
                local n = slotCount(c)
                if n and n >= 10 and not ourGui then
                    ourGui = c
                    if hiddenNew[c] then
                        hiddenNew[c] = nil
                        c.Enabled = true
                    end
                elseif n and n > 0 then
                    local was = hiddenNew[c] and true or nil
                    hiddenNew[c] = nil
                    suppress(c, was)
                end
            end
        end
    end
end
local function startGuard(my)
    table.insert(guardConns, pg.ChildAdded:Connect(function(c)
        if nativeActive and isBackpackGui(c) and c ~= ourGui and not suppressed[c] then
            pcall(function() c.Enabled = false end)
            hiddenNew[c] = true
            task.defer(scanGuis)
        end
    end))
    task.spawn(function()
        while nativeActive and token == my do
            scanGuis()
            task.wait(0.1)
        end
    end)
end
local function nativeCleanup()
    nativeActive = false
    active, forceAll = false, false
    token = token + 1
    for _, c in ipairs(guardConns) do c:Disconnect() end
    table.clear(guardConns)
    for _, rec in pairs(suppressed) do
        if rec.conn then rec.conn:Disconnect() end
        if rec.nconn then rec.nconn:Disconnect() end
    end
    if ourGui then
        pcall(function() ourGui:Destroy() end)
    end
    if lastClone then
        pcall(function() lastClone:Destroy() end)
        lastClone = nil
    end
    retireApi(lastApi)
    lastApi = nil
    for g, rec in pairs(suppressed) do
        if g.Parent then
            g.Name = rec.name
            g.Enabled = rec.enabled
        end
    end
    for g in pairs(hiddenNew) do
        if g.Parent and g ~= ourGui and not suppressed[g] then
            pcall(function() g.Enabled = true end)
        end
    end
    ourGui = nil
    table.clear(suppressed)
    table.clear(hiddenNew)
end
local function enableNative()
    token = token + 1
    local my = token
    local function cancelled() return unloaded or token ~= my end
    local mod = findModule()
    local t0 = os.clock()
    while not mod and os.clock() - t0 < 10 do
        task.wait(0.5)
        if cancelled() then return false, "Cancelled" end
        mod = findModule()
    end
    if not mod then return false, "BackpackModule not found" end
    local before = slotCount(pg:FindFirstChild("BackpackGui"))
    if before and before >= 10 then return false, "The hotbar already has " .. before .. " slots" end
    if not ensureHooks() then return false, "Your executor does not support hookmetamethod" end
    if cancelled() then return false, "Cancelled" end
    cam = workspace.CurrentCamera
    nativeActive = true
    ourGui = nil
    scanGuis(true)
    startGuard(my)
    active = true
    task.delay(4, function() if token == my then active = false end end)
    local done, runOk = false, false
    task.spawn(function()
        runOk = pcall(viaHook, mod)
        done = true
        if token ~= my then
            task.wait(1)
            if not nativeActive then
                retireApi(lastApi)
                for _, c in ipairs(pg:GetChildren()) do
                    if c:IsA("ScreenGui") and c.Name == "BackpackGui" then
                        local n = slotCount(c)
                        if n and n >= 10 then pcall(function() c:Destroy() end) end
                    end
                end
            end
        end
    end)
    local charAt
    while true do
        task.wait(0.15)
        if cancelled() then return false, "Cancelled" end
        if ourGui and ourGui.Parent then
            task.wait(0.5)
            if cancelled() then return false, "Cancelled" end
            local n = slotCount(ourGui)
            if n and n >= 10 then return true end
        end
        if done and not runOk then
            nativeCleanup()
            return false, "Failed to rewrite BackpackModule, changes reverted"
        end
        if lp.Character then
            charAt = charAt or os.clock()
            if os.clock() - charAt > 10 then
                nativeCleanup()
                return false, "Expansion failed, changes reverted"
            end
        end
    end
end
local rewriteStop = nil
local function startRewrite()
    local SLOT_COUNT = 10
    local DRAG_THRESHOLD = 10
    local PAD_ACTION = "NicoHotbarGamepadEquip"
    local CANCEL_ACTION = "NicoHotbarGamepadCancel"
    local PAD_PRIORITY = Enum.ContextActionPriority.High.Value + 50
    local KEYS = {
        [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
        [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
        [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9,
        [Enum.KeyCode.Zero] = 10,
    }
    local running = true
    local conns, bindConns = {}, {}
    local hidden = {}
    local hbGui
    local function connect(sig, fn)
        local c = sig:Connect(fn)
        table.insert(conns, c)
        return c
    end
    local function nativeFrames()
        local list = {}
        for _, g in ipairs(pg:GetChildren()) do
            if g ~= hbGui and g:IsA("ScreenGui") then
                local b = g:FindFirstChild("Backpack")
                if b and b:IsA("GuiObject") and b:FindFirstChild("Hotbar") then
                    table.insert(list, { gui = g, root = b })
                end
            end
        end
        return list
    end
    local function hideNative()
        if not running then return end
        for _, entry in ipairs(nativeFrames()) do
            local h = entry.root:FindFirstChild("Hotbar")
            if h and h:IsA("GuiObject") then
                if hidden[h] == nil then hidden[h] = h.Visible end
                if h.Visible then h.Visible = false end
            end
        end
    end
    hideNative()
    connect(pg.DescendantAdded, function(obj)
        local n = obj.Name
        if n == "Hotbar" or n == "Backpack" or n == "BackpackGui" then
            hideNative()
            task.defer(hideNative)
        end
    end)
    pcall(function()
        connect(StarterGui.CoreGuiChangedSignal, function(coreType)
            if coreType == Enum.CoreGuiType.Backpack or coreType == Enum.CoreGuiType.All then
                hideNative()
            end
        end)
    end)
    local function newGui(class, name)
        local obj = Instance.new(class)
        obj.Name = name
        obj.BackgroundColor3 = Color3.new(0, 0, 0)
        obj.BackgroundTransparency = 1
        obj.BorderSizePixel = 0
        obj.Size = UDim2.fromScale(1, 1)
        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0.025, 0)
        pad.PaddingLeft = UDim.new(0.025, 0)
        pad.PaddingRight = UDim.new(0.025, 0)
        pad.PaddingBottom = UDim.new(0.025, 0)
        pad.Parent = obj
        if class:match("Text") then
            obj.TextColor3 = Color3.new(1, 1, 1)
            obj.Text = ""
            obj.Font = Enum.Font.SourceSansSemibold
            obj.TextSize = 14
            obj.TextWrapped = true
        end
        return obj
    end
    hbGui = Instance.new("ScreenGui")
    hbGui.Name = "RewriteHotbar"
    hbGui.ResetOnSpawn = false
    hbGui.IgnoreGuiInset = true
    hbGui.DisplayOrder = state.displayOrder
    hbGui.Parent = pg
    local bar = Instance.new("Frame")
    bar.Name = "Hotbar"
    bar.BackgroundTransparency = 1
    bar.Size = UDim2.fromScale(1, 1)
    bar.Parent = hbGui
    local slots, slotOf, toolConns, buttons, shown = {}, {}, {}, {}, {}
    local backpack, character
    local dragInput, dragFrom, dragStart, grabOffset
    local dragging = false
    local suppressTap = false
    local ghost
    local dropRect
    local equippedNow
    local lastEquippedSlot
    local swapFrom
    local padKey, padTime, padSerial = nil, 0, 0
    local inventoryWasOpen = false
    local function styleSlot(button)
        button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(state.cornerRadius / 100, 0)
        local icon = button.Icon
        local k = state.iconScale / 100
        icon.Size = UDim2.fromScale(k, k)
        icon.Position = UDim2.fromScale((1 - k) / 2, (1 - k) / 2)
        icon.Visible = k > 0
        local caption = button.NameLabel
        caption.TextSize = state.nameSize
        caption.TextColor3 = rgb("name")
        caption.TextTransparency = alpha("name")
        local number = button.Number
        number.Visible = state.showNumber
        number.TextSize = state.numberSize
        number.TextColor3 = rgb("number")
        number.TextTransparency = alpha("number")
        local edge = button.Highlight.Edge
        local e = state.highlightScale / 100
        edge.Size = UDim2.fromScale(e, e)
        edge.Position = UDim2.fromScale((1 - e) / 2, (1 - e) / 2)
        edge.BackgroundColor3 = rgb("highlight")
        edge.BackgroundTransparency = alpha("highlight")
        edge:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(state.cornerRadius / 100, 0)
        local stroke = button.SlotStroke
        stroke.Enabled = state.showBorder and state.slotSize > 0
        stroke.Color = rgb("border")
        stroke.Transparency = alpha("border")
        stroke.Thickness = state.borderThickness
        if not state.showTooltip then button.ToolTip.Visible = false end
    end
    local updateButton
    updateButton = function(i)
        local button = buttons[i]
        if not button then return end
        local tool = slots[i]
        button.Visible = shown[i] == true and not (dragging and dragFrom == i)
        local icon = button.Icon
        local source = state.slotIcons[i]
        local custom = nil
        if tool and source ~= "" then
            if not images.get(source) then
                images.request(source, function()
                    if running then updateButton(i) end
                end)
            end
            custom = images.current(source)
        end
        icon.Image = custom or (tool and tool.TextureId) or ""
        icon.ScaleType = custom and Enum.ScaleType.Fit or Enum.ScaleType.Stretch
        button.NameLabel.Text = tool and tool.Name or ""
        button.NameLabel.Visible = state.showNameFallback and icon.Image == ""
        local tip = button.ToolTip
        tip.Text = tool and tool.ToolTip or ""
        if tip.Text == "" then tip.Visible = false end
        local w = tip.TextBounds.X + 6
        tip.Size = UDim2.fromOffset(w, 16)
        tip.Position = UDim2.new(0.5, -w / 2, 0, -25)
        local equipped = tool ~= nil and tool.Parent == character
        if equipped then lastEquippedSlot = i end
        button.Highlight.Visible = state.showEquipHighlight and equipped
        button.BackgroundColor3 = rgb("slot")
        button.BackgroundTransparency = alpha("slot")
        if swapFrom == i then
            local stroke = button.SlotStroke
            stroke.Enabled = true
            stroke.Color = Color3.new(1, 1, 1)
            stroke.Transparency = 0
            stroke.Thickness = 3
        end
    end
    local function equip(tool)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid then return end
        if tool and tool.Parent ~= backpack then return end
        humanoid:UnequipTools()
        if tool then tool.Parent = character end
    end
    local function toggleEquip(i)
        local tool = slots[i]
        if not tool then return end
        if tool.Parent == character then
            equip(nil)
        else
            equip(tool)
        end
    end
    local function swapSlots(from, to)
        local a, b = slots[from], slots[to]
        slots[from], slots[to] = b, a
        if a then slotOf[a] = to end
        if b then slotOf[b] = from end
    end
    local function inventoryOpen()
        for _, entry in ipairs(nativeFrames()) do
            local inventory = entry.root:FindFirstChild("Inventory")
            if inventory and inventory:IsA("GuiObject") and inventory.Visible and entry.gui.Enabled then
                return true
            end
        end
        return false
    end
    local function setSwapFrom(i)
        local previous = swapFrom
        swapFrom = i
        if previous and buttons[previous] then
            styleSlot(buttons[previous])
            updateButton(previous)
        end
        if i then
            updateButton(i)
            ContextActionService:BindActionAtPriority(CANCEL_ACTION, function(_, inputState)
                if inputState == Enum.UserInputState.Begin then
                    task.defer(setSwapFrom, nil)
                end
                return Enum.ContextActionResult.Sink
            end, false, PAD_PRIORITY, Enum.KeyCode.ButtonB)
        else
            ContextActionService:UnbindAction(CANCEL_ACTION)
        end
    end
    local function makeSlot(i)
        local button = newGui("TextButton", tostring(i))
        button.AutoButtonColor = false
        button.Visible = false
        Instance.new("UICorner", button)
        local stroke = Instance.new("UIStroke")
        stroke.Name = "SlotStroke"
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = button
        local highlight = newGui("Frame", "Highlight")
        highlight.ZIndex = 0
        highlight.Visible = false
        local edge = newGui("Frame", "Edge")
        edge.ZIndex = 0
        edge.Parent = highlight
        Instance.new("UICorner", edge)
        highlight.Parent = button
        local icon = newGui("ImageLabel", "Icon")
        icon.Parent = button
        local nameLabel = newGui("TextLabel", "NameLabel")
        nameLabel.Size = UDim2.new(1, -2, 1, -2)
        nameLabel.Position = UDim2.fromOffset(1, 1)
        nameLabel.Parent = button
        local number = newGui("TextLabel", "Number")
        number.Text = tostring(i % 10)
        number.Size = UDim2.fromScale(0.15, 0.15)
        number.Position = UDim2.fromScale(0.05, 0.05)
        number.TextWrapped = false
        number.Parent = button
        local tip = newGui("TextLabel", "ToolTip")
        tip.ZIndex = 2
        tip.TextWrapped = false
        tip.TextYAlignment = Enum.TextYAlignment.Top
        tip.BackgroundColor3 = Color3.new(0.4, 0.4, 0.4)
        tip.BackgroundTransparency = 0
        tip.Visible = false
        tip.Parent = button
        local function showTip()
            if state.showTooltip and tip.Text ~= "" then tip.Visible = true end
        end
        local function hideTip() tip.Visible = false end
        button.MouseEnter:Connect(showTip)
        button.MouseLeave:Connect(hideTip)
        button.SelectionGained:Connect(showTip)
        button.SelectionLost:Connect(hideTip)
        styleSlot(button)
        button.Activated:Connect(function()
            if suppressTap then
                suppressTap = false
                return
            end
            if state.itemDragging and GuiService.SelectedObject == button and inventoryOpen() then
                if not swapFrom then
                    if slots[i] then setSwapFrom(i) end
                else
                    local from = swapFrom
                    setSwapFrom(nil)
                    if from ~= i then
                        swapSlots(from, i)
                        updateButton(from)
                        updateButton(i)
                    end
                end
                return
            end
            toggleEquip(i)
        end)
        button.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.Touch
                and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return
            end
            if input.UserInputState ~= Enum.UserInputState.Begin then return end
            if dragInput or not slots[i] then return end
            suppressTap = false
            if not state.itemDragging then return end
            dragInput = input
            dragFrom = i
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            grabOffset = dragStart - button.AbsolutePosition
        end)
        button.Parent = bar
        buttons[i] = button
        return button
    end
    local function layout()
        if not running then return end
        local list = {}
        table.clear(shown)
        for i = 1, SLOT_COUNT do
            if slots[i] then
                table.insert(list, i)
                shown[i] = true
            elseif buttons[i] then
                buttons[i].Visible = false
            end
        end
        dropRect = nil
        local n = #list
        if n == 0 then return end
        local size, gap = state.slotSize, state.slotSpacing
        local step = size + gap
        local screen = bar.AbsoluteSize
        local maxCols = step > 0 and math.max(1, math.floor((screen.X + gap) / step)) or n
        local cols = math.min(n, maxCols)
        local rows = math.ceil(n / cols)
        local blockW = cols * step - gap
        local blockH = rows * step - gap
        local shift = (DEFAULTS.slotSpacing + SLOT_COUNT * (size + DEFAULTS.slotSpacing)) * 0.025
        local travelX = math.max(0, screen.X - blockW)
        local p = state.posX / 100
        local left = math.clamp(travelX * p + shift * (1 - math.abs(2 * p - 1)), 0, travelX)
        local bottom
        if state.posY < 0 then
            bottom = nativeGap(screen.Y)
        else
            bottom = math.max(0, screen.Y - size) * state.posY / 100
        end
        bottom = math.min(bottom, math.max(0, screen.Y - blockH))
        local top = screen.Y - bottom - blockH
        dropRect = { left - gap, top - gap, left + blockW + gap, top + blockH + gap }
        for index, i in ipairs(list) do
            local button = buttons[i] or makeSlot(i)
            local col = (index - 1) % cols
            local row = math.floor((index - 1) / cols)
            button.Size = UDim2.fromOffset(size, size)
            button.Position = UDim2.fromOffset(left + col * step, top + row * step)
            updateButton(i)
        end
    end
    connect(bar:GetPropertyChangedSignal("AbsoluteSize"), layout)
    local function applyStyle()
        if not running then return end
        hbGui.DisplayOrder = state.displayOrder
        for i = 1, SLOT_COUNT do
            if buttons[i] then styleSlot(buttons[i]) end
        end
        layout()
    end
    rewriteApply = applyStyle
    local function freeSlot()
        for i = 1, SLOT_COUNT do
            if not slots[i] then return i end
        end
    end
    local function releaseSlot(i)
        local tool = slots[i]
        if not tool then return end
        slots[i] = nil
        slotOf[tool] = nil
        if toolConns[tool] then
            toolConns[tool]:Disconnect()
            toolConns[tool] = nil
        end
        if lastEquippedSlot == i then lastEquippedSlot = nil end
    end
    local function compactSlots()
        local count = 0
        for i = 1, SLOT_COUNT do
            local tool = slots[i]
            if tool then
                count = count + 1
                if count ~= i then
                    slots[count], slots[i] = tool, nil
                    slotOf[tool] = count
                    if lastEquippedSlot == i then lastEquippedSlot = count end
                end
            end
        end
    end
    local function refresh()
        if not running then return end
        local dragTool = dragFrom and slots[dragFrom]
        local swapTool = swapFrom and slots[swapFrom]
        for i = 1, SLOT_COUNT do
            local tool = slots[i]
            if tool and tool.Parent ~= backpack and tool.Parent ~= character then
                releaseSlot(i)
            end
        end
        compactSlots()
        if dragTool then dragFrom = slotOf[dragTool] end
        if swapTool and slotOf[swapTool] ~= swapFrom then setSwapFrom(slotOf[swapTool]) end
        local function scan(container)
            if not container then return end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and not slotOf[item] then
                    local i = freeSlot()
                    if not i then return end
                    slots[i] = item
                    slotOf[item] = i
                    toolConns[item] = item.Changed:Connect(function()
                        local now = slotOf[item]
                        if now then updateButton(now) end
                    end)
                end
            end
        end
        scan(character)
        scan(backpack)
        layout()
    end
    local function cycleEquip(direction)
        local current
        for i = 1, SLOT_COUNT do
            if slots[i] and slots[i].Parent == character then
                current = i
                break
            end
        end
        if current then
            local target, wrapped = current, false
            repeat
                target = target + direction
                if target > SLOT_COUNT then
                    target, wrapped = 1, true
                elseif target < 1 then
                    target, wrapped = SLOT_COUNT, true
                end
            until slots[target]
            if wrapped then
                lastEquippedSlot = nil
                equip(nil)
            else
                equip(slots[target])
            end
            return
        end
        if lastEquippedSlot and slots[lastEquippedSlot] then
            equip(slots[lastEquippedSlot])
            return
        end
        local from, to = 1, SLOT_COUNT
        if direction < 0 then from, to = SLOT_COUNT, 1 end
        for i = from, to, direction do
            if slots[i] then
                equip(slots[i])
                return
            end
        end
    end
    local function onGamepadCycle(_, inputState, input)
        if not running or not hbGui.Enabled or GuiService.SelectedObject ~= nil
            or UIS:GetFocusedTextBox() or next(slots) == nil then
            return Enum.ContextActionResult.Pass
        end
        if inputState ~= Enum.UserInputState.Begin then
            return Enum.ContextActionResult.Sink
        end
        local key = input.KeyCode
        local now = os.clock()
        padSerial = padSerial + 1
        if padKey and padKey ~= key and now - padTime <= 0.06 then
            padKey = nil
            equip(nil)
        else
            padKey, padTime = key, now
            local serial = padSerial
            task.delay(0.06, function()
                if running and serial == padSerial then
                    cycleEquip(key == Enum.KeyCode.DPadLeft and -1 or 1)
                end
            end)
        end
        return Enum.ContextActionResult.Sink
    end
    ContextActionService:BindActionAtPriority(PAD_ACTION, onGamepadCycle, false, PAD_PRIORITY,
        Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight)
    local function syncSelection()
        local open = inventoryOpen()
        local selected = GuiService.SelectedObject
        if open and selected then
            for hotbar in pairs(hidden) do
                if selected:IsDescendantOf(hotbar) then
                    for i = 1, SLOT_COUNT do
                        if shown[i] and buttons[i] then
                            GuiService.SelectedObject = buttons[i]
                            break
                        end
                    end
                    break
                end
            end
        elseif not open and inventoryWasOpen and selected and selected:IsDescendantOf(bar) then
            GuiService.SelectedObject = nil
        end
        inventoryWasOpen = open
        if swapFrom and (not open or not GuiService.SelectedObject or not state.itemDragging) then
            setSwapFrom(nil)
        end
    end
    local function dropTarget(screenPos)
        if not dropRect then return nil end
        local p = screenPos - bar.AbsolutePosition
        if p.X < dropRect[1] or p.Y < dropRect[2] or p.X > dropRect[3] or p.Y > dropRect[4] then
            return nil
        end
        local best, bestDist = nil, math.huge
        for i = 1, SLOT_COUNT do
            local button = buttons[i]
            if button and shown[i] then
                local center = button.AbsolutePosition + button.AbsoluteSize / 2
                local d = (center - screenPos).Magnitude
                if d < bestDist then best, bestDist = i, d end
            end
        end
        return best
    end
    local function beginDrag()
        local source = buttons[dragFrom]
        if not source or not slots[dragFrom] then return false end
        ghost = source:Clone()
        ghost.Name = "DragGhost"
        ghost.ZIndex = 10
        ghost.Active = false
        ghost.Selectable = false
        ghost.ToolTip.Visible = false
        ghost.Parent = bar
        dragging = true
        suppressTap = true
        updateButton(dragFrom)
        return true
    end
    local function endDrag(screenPos)
        local from = dragFrom
        local to = dragging and screenPos and dropTarget(screenPos) or nil
        if ghost then
            ghost:Destroy()
            ghost = nil
        end
        dragging = false
        dragInput, dragFrom, dragStart, grabOffset = nil, nil, nil, nil
        if from and to and from ~= to and slots[from] then
            swapSlots(from, to)
        end
        layout()
    end
    local function isMouseDrag()
        return dragInput ~= nil and dragInput.UserInputType == Enum.UserInputType.MouseButton1
    end
    connect(UIS.InputChanged, function(input)
        if not dragInput then return end
        if input ~= dragInput
            and not (isMouseDrag() and input.UserInputType == Enum.UserInputType.MouseMovement) then
            return
        end
        local pos = Vector2.new(input.Position.X, input.Position.Y)
        if not dragging then
            if (pos - dragStart).Magnitude < DRAG_THRESHOLD then return end
            if not beginDrag() then
                suppressTap = true
                dragInput = nil
                return
            end
        end
        local p = pos - grabOffset - bar.AbsolutePosition
        ghost.Position = UDim2.fromOffset(p.X, p.Y)
    end)
    connect(UIS.InputEnded, function(input)
        if not dragInput then return end
        if input ~= dragInput
            and not (isMouseDrag() and input.UserInputType == Enum.UserInputType.MouseButton1) then
            return
        end
        endDrag(Vector2.new(input.Position.X, input.Position.Y))
    end)
    connect(RunService.Heartbeat, function()
        equippedNow = character and character:FindFirstChildOfClass("Tool")
        for i = 1, SLOT_COUNT do
            local button = buttons[i]
            local source = state.slotIcons[i]
            if button and shown[i] and source ~= "" then
                local current = images.current(source)
                if current and button.Icon.Image ~= current then button.Icon.Image = current end
            end
        end
    end)
    connect(UIS.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local i = KEYS[input.KeyCode]
        if not i or not hbGui.Enabled or UIS:GetFocusedTextBox() then return end
        local target = slots[i]
        local before = equippedNow
        local desired = before
        if target then
            if before == target then
                desired = nil
            else
                desired = target
            end
        end
        equippedNow = desired
        task.delay(0, function()
            if not running or not character then return end
            if character:FindFirstChildOfClass("Tool") ~= desired then equip(desired) end
        end)
    end)
    local function syncNative()
        local frames = nativeFrames()
        local rootVisible = #frames == 0
        for _, entry in ipairs(frames) do
            if entry.root.Visible then rootVisible = true end
        end
        hbGui.Enabled = rootVisible
    end
    task.spawn(function()
        while running do
            hideNative()
            syncNative()
            syncSelection()
            task.wait(0.1)
        end
    end)
    local function bind()
        if not running then return end
        if dragInput then endDrag(nil) end
        if swapFrom then setSwapFrom(nil) end
        lastEquippedSlot = nil
        for _, c in ipairs(bindConns) do c:Disconnect() end
        table.clear(bindConns)
        backpack = lp:FindFirstChildOfClass("Backpack")
        character = lp.Character
        local function watch(container)
            if not container then return end
            for _, event in ipairs({ container.ChildAdded, container.ChildRemoved }) do
                table.insert(bindConns, event:Connect(function() task.defer(refresh) end))
            end
        end
        watch(backpack)
        watch(character)
        refresh()
    end
    connect(lp.CharacterAdded, bind)
    local function onChild(item)
        if item:IsA("Backpack") then bind() end
    end
    connect(lp.ChildAdded, onChild)
    connect(lp.ChildRemoved, onChild)
    bind()
    local function stop()
        if not running then return end
        running = false
        if rewriteApply == applyStyle then rewriteApply = nil end
        ContextActionService:UnbindAction(PAD_ACTION)
        ContextActionService:UnbindAction(CANCEL_ACTION)
        if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(bar) then
            GuiService.SelectedObject = nil
        end
        if ghost then ghost:Destroy() end
        for _, c in ipairs(conns) do c:Disconnect() end
        for _, c in ipairs(bindConns) do c:Disconnect() end
        for _, c in pairs(toolConns) do c:Disconnect() end
        pcall(function() hbGui:Destroy() end)
        for h, v in pairs(hidden) do
            if h and h.Parent then h.Visible = v end
        end
        table.clear(hidden)
    end
    return stop
end
local function enableRewrite()
    local stopFn = startRewrite()
    if stopFn then
        rewriteStop = stopFn
        return true
    end
    return false, "Failed to enable Rewrite Mode"
end
local function disableRewrite()
    if rewriteStop then
        pcall(rewriteStop)
        rewriteStop = nil
    end
    rewriteApply = nil
end
local function create(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, r) return create("UICorner", { CornerRadius = r }, o) end
local C_BG = Color3.fromRGB(24, 24, 30)
local C_BAR = Color3.fromRGB(32, 32, 40)
local C_LINE = Color3.fromRGB(70, 70, 90)
local C_BTN = Color3.fromRGB(50, 50, 60)
local C_RED = Color3.fromRGB(170, 50, 55)
local C_TRACK = Color3.fromRGB(45, 45, 52)
local C_SW_OFF = Color3.fromRGB(58, 58, 66)
local C_SW_EDGE = Color3.fromRGB(80, 80, 92)
local C_ON = Color3.fromRGB(92, 201, 104)
local C_PICK = Color3.fromRGB(52, 128, 66)
local C_GRAY = Color3.fromRGB(150, 150, 165)
local C_SUB = Color3.fromRGB(185, 185, 200)
local WHITE = Color3.new(1, 1, 1)
local MENU_W, MENU_H = 370, 340
local ORB_W, ORB_H = 92, 44
local uiConns = {}
local function mountGui(gui)
    local mounted = false
    if gethui then
        mounted = pcall(function() gui.Parent = gethui() end) and gui.Parent ~= nil
    end
    if not mounted then
        mounted = pcall(function() gui.Parent = game:GetService("CoreGui") end) and gui.Parent ~= nil
    end
    if not mounted then gui.Parent = pg end
end
local function topbarDisplayOrder()
    local ok, result = pcall(function()
        local root = game:GetService("CoreGui"):FindFirstChild("TopBarApp")
        if not root then return nil end
        if root:IsA("ScreenGui") then return root.DisplayOrder end
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("ScreenGui") then return d.DisplayOrder end
        end
        return nil
    end)
    return (ok and result) or 10
end
local ui = create("ScreenGui", {
    Name = "NicoHotbarUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = topbarDisplayOrder(),
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
mountGui(ui)
local screenRef = create("Frame", { Name = "ScreenRef", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, ui)
local probe = create("ScreenGui", { Name = "NicoHotbarProbe", ResetOnSpawn = false })
local probeOk = pcall(function() probe.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets end)
mountGui(probe)
local probeFrame = create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, probe)
local activeDrag = nil
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end
local function startDrag(input, onMove, onEnd)
    if not isPress(input) or input.UserInputState ~= Enum.UserInputState.Begin then return false end
    if activeDrag then
        local s = activeDrag.input.UserInputState
        if s ~= Enum.UserInputState.End and s ~= Enum.UserInputState.Cancel then return false end
        if activeDrag.onEnd then activeDrag.onEnd() end
    end
    activeDrag = { input = input, onMove = onMove, onEnd = onEnd }
    return true
end
table.insert(uiConns, UIS.InputChanged:Connect(function(input)
    local d = activeDrag
    if not d then return end
    if input == d.input or (d.input.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement) then
        d.onMove(Vector2.new(input.Position.X, input.Position.Y))
    end
end))
table.insert(uiConns, UIS.InputEnded:Connect(function(input)
    local d = activeDrag
    if d and (input == d.input or (d.input.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1)) then
        activeDrag = nil
        if d.onEnd then d.onEnd() end
    end
end))
local menu = create("Frame", {
    Name = "Menu",
    Size = UDim2.fromOffset(MENU_W, MENU_H),
    Position = UDim2.fromOffset(40, 64),
    BackgroundColor3 = C_BG,
    BorderSizePixel = 0,
    Active = true,
}, ui)
corner(menu, UDim.new(0, 12))
create("UIStroke", { Color = C_LINE, Thickness = 1 }, menu)
local titleBar = create("Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = C_BAR,
    BorderSizePixel = 0,
    Active = true,
}, menu)
corner(titleBar, UDim.new(0, 12))
create("Frame", {
    Size = UDim2.new(1, 0, 0, 12),
    Position = UDim2.new(0, 0, 1, -12),
    BackgroundColor3 = C_BAR,
    BorderSizePixel = 0,
}, titleBar)
local titleRow = create("Frame", {
    Name = "TitleRow",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 0),
    Size = UDim2.new(1, -152, 0, 38),
    ClipsDescendants = true,
}, titleBar)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 1),
}, titleRow)
local gameIcon = create("ImageLabel", {
    Name = "GameIcon",
    BackgroundColor3 = C_BTN,
    BorderSizePixel = 0,
    Size = UDim2.fromOffset(30, 30),
    LayoutOrder = 1,
}, titleRow)
corner(gameIcon, UDim.new(0, 6))
local gameIconFallback = create("TextLabel", {
    Name = "Fallback",
    Text = "n",
    FontFace = Font.new("rbxasset://fonts/families/Arimo.json", Enum.FontWeight.Bold),
    TextSize = 22,
    TextColor3 = WHITE,
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromOffset(0, -1),
}, gameIcon)
create("TextLabel", {
    Name = "GameTitle",
    Text = game.GameId == 3800167095 and "ico's testing" or "ico's nextbots",
    FontFace = Font.new("rbxasset://fonts/families/Arimo.json", Enum.FontWeight.Bold),
    TextSize = 16,
    TextColor3 = WHITE,
    BackgroundTransparency = 1,
    AutomaticSize = Enum.AutomaticSize.X,
    Size = UDim2.fromOffset(0, 26),
    LayoutOrder = 2,
}, titleRow)
local subtitle = create("TextLabel", {
    Name = "Subtitle",
    Text = "Hotbar Mod",
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = WHITE,
    TextTransparency = 0.5,
    BackgroundTransparency = 1,
    AutomaticSize = Enum.AutomaticSize.X,
    Size = UDim2.fromOffset(0, 26),
    LayoutOrder = 3,
}, titleRow)
create("UIPadding", { PaddingLeft = UDim.new(0, 11) }, subtitle)
local function titleButton(name, x, color)
    local b = create("TextButton", {
        Name = name,
        Text = "",
        BackgroundColor3 = color,
        AutoButtonColor = true,
        Position = UDim2.new(1, x, 0, 5),
        Size = UDim2.fromOffset(28, 28),
    }, titleBar)
    corner(b, UDim.new(0, 8))
    return b
end
local function createLine(parent, x1, y1, x2, y2, thickness, color)
    local dx, dy = x2 - x1, y2 - y1
    local t = thickness or 2.2
    local f = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
        Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + t, t),
        Rotation = math.deg(math.atan2(dy, dx)),
        BackgroundColor3 = color or WHITE,
        BorderSizePixel = 0,
    }, parent)
    corner(f, UDim.new(1, 0))
end
local searchBtn = titleButton("Search", -136, C_BTN)
local resetBtn = titleButton("Reset", -102, C_BTN)
local minBtn = titleButton("Minimize", -68, C_BTN)
local closeBtn = titleButton("Close", -34, C_RED)
local lens = create("Frame", {
    Name = "Lens",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(8, 8),
    Size = UDim2.fromOffset(9, 9),
}, searchBtn)
corner(lens, UDim.new(1, 0))
create("UIStroke", { Color = WHITE, Thickness = 2 }, lens)
createLine(searchBtn, 17.5, 17.5, 21, 21)
local resetIcon = create("ImageLabel", {
    Name = "ResetIcon",
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(18, 18),
    ScaleType = Enum.ScaleType.Fit,
}, resetBtn)
do
    local RESET_IMAGE_ID = 86906236197234
    local getAsset = getcustomasset or getsynasset
    local useFolder = FOLDERS.ensure(FOLDERS.menuIcon)
    local function iconPath(fileName)
        if useFolder then return FOLDERS.menuIcon .. "/" .. fileName end
        return fileName
    end
    local function httpGet(url)
        local ok, body = pcall(function() return game:HttpGet(url) end)
        if ok and type(body) == "string" and #body > 0 then return body end
        local req = request or http_request or (syn and syn.request)
        if req then
            local okR, res = pcall(req, { Url = url, Method = "GET" })
            if okR and type(res) == "table" and res.StatusCode == 200 then return res.Body end
        end
        return nil
    end
    local function showIcon(label, image)
        if unloaded or not image or not label.Parent then return end
        label.Image = image
        if label ~= gameIcon then return end
        task.spawn(function()
            local t0 = os.clock()
            while not unloaded and gameIcon.Parent and os.clock() - t0 < 10 do
                if gameIcon.IsLoaded then
                    gameIconFallback.Visible = false
                    gameIcon.BackgroundTransparency = 1
                    return
                end
                task.wait(0.1)
            end
        end)
    end
    local function showCached(label, file)
        local cached
        if getAsset then
            pcall(function()
                if not isfile or isfile(file) then
                    showIcon(label, getAsset(file))
                    if readfile then cached = readfile(file) end
                end
            end)
        end
        return cached
    end
    local function updateCache(label, file, cached, apiUrl)
        if not (getAsset and writefile) then return end
        pcall(function()
            local body = httpGet(apiUrl)
            if not body then return end
            local imageUrl = HttpService:JSONDecode(body).data[1].imageUrl
            local png = imageUrl and httpGet(imageUrl)
            if not png or png:sub(2, 4) ~= "PNG" or png == cached then return end
            writefile(file, png)
            showIcon(label, getAsset(file))
        end)
    end
    task.spawn(function()
        local id = tostring(game.GameId)
        local file = iconPath("nnb_Icon_" .. id .. ".png")
        local cached = showCached(gameIcon, file)
        updateCache(gameIcon, file, cached,
            "https://thumbnails.roblox.com/v1/games/icons?universeIds=" .. id
            .. "&size=512x512&format=Png&isCircular=false")
        if gameIcon.Parent and gameIcon.Image == "" then
            showIcon(gameIcon, "rbxthumb://type=GameIcon&id=" .. id .. "&w=150&h=150")
        end
    end)
    task.spawn(function()
        local file = iconPath("nnb_Icon_Reset.png")
        local cached = showCached(resetIcon, file)
        if resetIcon.Image == "" then
            showIcon(resetIcon, "rbxthumb://type=Asset&id=" .. RESET_IMAGE_ID .. "&w=420&h=420")
        end
        local texture
        pcall(function()
            local image = game:GetObjects("rbxassetid://" .. RESET_IMAGE_ID)[1]
            if image and image.Texture ~= "" then texture = image.Texture end
        end)
        local imageId = texture and string.match(texture, "%d+") or tostring(RESET_IMAGE_ID)
        updateCache(resetIcon, file, cached,
            "https://thumbnails.roblox.com/v1/assets?assetIds=" .. imageId
            .. "&size=420x420&format=Png&isCircular=false")
        if texture and not (getAsset and isfile and isfile(file)) then
            showIcon(resetIcon, texture)
        end
    end)
end
createLine(minBtn, 7, 20, 21, 20)
createLine(closeBtn, 7.5, 7.5, 20.5, 20.5)
createLine(closeBtn, 20.5, 7.5, 7.5, 20.5)
local scroller = create("ScrollingFrame", {
    Name = "Content",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(0, 38),
    Size = UDim2.new(1, -16, 1, -40),
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 0,
    ElasticBehavior = Enum.ElasticBehavior.Never,
}, menu)
create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroller)
create("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 14),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 4),
}, scroller)
local scrollHit = create("TextButton", {
    Name = "ScrollBar",
    Text = "",
    AutoButtonColor = false,
    BackgroundTransparency = 1,
    Position = UDim2.new(1, -18, 0, 44),
    Size = UDim2.new(0, 18, 1, -54),
}, menu)
local scrollTrack = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.fromScale(0.5, 0),
    Size = UDim2.new(0, 5, 1, 0),
    BackgroundColor3 = C_TRACK,
    BorderSizePixel = 0,
}, scrollHit)
corner(scrollTrack, UDim.new(1, 0))
local thumb = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0),
    Size = UDim2.fromOffset(7, 40),
    Position = UDim2.fromScale(0.5, 0),
    BackgroundColor3 = C_GRAY,
    BorderSizePixel = 0,
}, scrollHit)
corner(thumb, UDim.new(1, 0))
local function scrollMetrics()
    local window = scroller.AbsoluteWindowSize.Y
    local canvas = scroller.AbsoluteCanvasSize.Y
    local trackH = scrollHit.AbsoluteSize.Y
    local thumbH = math.clamp(trackH * window / math.max(canvas, 1), 36, math.max(36, trackH))
    return math.max(0, canvas - window), trackH - thumbH, thumbH
end
local function updateThumb()
    local maxScroll, travel, thumbH = scrollMetrics()
    local frac = maxScroll > 0 and math.clamp(scroller.CanvasPosition.Y / maxScroll, 0, 1) or 0
    thumb.Size = UDim2.fromOffset(7, thumbH)
    thumb.Position = UDim2.new(0.5, 0, 0, frac * travel)
end
for _, prop in ipairs({ "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize" }) do
    table.insert(uiConns, scroller:GetPropertyChangedSignal(prop):Connect(updateThumb))
end
scrollHit.InputBegan:Connect(function(input)
    local grab
    local function move(pos)
        local maxScroll, travel = scrollMetrics()
        if travel <= 0 then return end
        local frac = math.clamp((pos.Y - scrollHit.AbsolutePosition.Y - grab) / travel, 0, 1)
        scroller.CanvasPosition = Vector2.new(0, frac * maxScroll)
    end
    if startDrag(input, move, function() thumb.BackgroundColor3 = C_GRAY end) then
        local y = input.Position.Y
        local top, h = thumb.AbsolutePosition.Y, thumb.AbsoluteSize.Y
        grab = (y >= top and y <= top + h) and (y - top) or h / 2
        thumb.BackgroundColor3 = WHITE
        move(Vector2.new(input.Position.X, y))
    end
end)
local orderN = 0
local function nextOrder()
    orderN = orderN + 1
    return orderN
end
local function createRow(parent, name, h)
    return create("Frame", {
        Name = name,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, h),
        LayoutOrder = nextOrder(),
    }, parent)
end
local function createText(parent, str, size, color, props)
    local label = create("TextLabel", {
        Text = str,
        Font = Enum.Font.GothamBold,
        TextSize = size,
        TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 22),
    }, parent)
    for k, v in pairs(props or {}) do label[k] = v end
    return label
end
local function createButton(parent, str, color, props)
    local button = create("TextButton", {
        Text = str,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = WHITE,
        BackgroundColor3 = color,
        BorderSizePixel = 0,
    }, parent)
    for k, v in pairs(props or {}) do button[k] = v end
    corner(button, UDim.new(0, 8))
    return button
end
local function createInput(parent, placeholder, props)
    local input = create("TextBox", {
        Text = "",
        PlaceholderText = placeholder,
        PlaceholderColor3 = C_GRAY,
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundColor3 = C_TRACK,
        BorderSizePixel = 0,
    }, parent)
    for k, v in pairs(props or {}) do input[k] = v end
    corner(input, UDim.new(0, 8))
    create("UIStroke", { Color = C_SW_EDGE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, input)
    create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, input)
    return input
end
local searchIndex, searchHeaders = {}, {}
local currentCategory, currentGroup
local function makeCategory(str, name)
    local holder = createRow(scroller, "Category_" .. name, 38)
    createText(holder, str, 20, C_ON, { Size = UDim2.new(1, 0, 0, 30) })
    create("Frame", {
        Position = UDim2.new(0, 0, 1, -4),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C_LINE,
        BorderSizePixel = 0,
    }, holder)
    currentCategory = { frame = holder, title = str }
    currentGroup = nil
    table.insert(searchHeaders, currentCategory)
end
local function makeGroup(str, name, keywords)
    local holder = createRow(scroller, "Group_" .. name, 24)
    create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 14),
        BackgroundColor3 = C_ON,
        BorderSizePixel = 0,
    }, holder)
    createText(holder, str, 13, C_SUB, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -10, 1, 0) })
    currentGroup = { frame = holder, title = str .. " " .. (keywords or "") }
    table.insert(searchHeaders, currentGroup)
end
local function makeItem(name, terms)
    local holder = create("Frame", {
        Name = name,
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        LayoutOrder = nextOrder(),
    }, scroller)
    create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
    table.insert(searchIndex, { frame = holder, terms = terms, category = currentCategory, group = currentGroup })
    return holder
end
local function makeSwitch(label, name, terms, onToggle)
    local row = createRow(makeItem("Switch_" .. name, string.gsub(label, "%s+", "") .. " " .. terms), "Row", 34)
    createText(row, label, 15, WHITE, { Size = UDim2.new(1, -62, 1, 0) })
    local track = create("TextButton", {
        Text = "",
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -1, 0.5, 0),
        Size = UDim2.fromOffset(50, 28),
        BackgroundColor3 = C_SW_OFF,
        BorderSizePixel = 0,
    }, row)
    corner(track, UDim.new(1, 0))
    local stroke = create("UIStroke", {
        Color = C_SW_EDGE,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, track)
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, track)
    corner(knob, UDim.new(1, 0))
    local sw = {}
    function sw.set(on, instant)
        local info = TweenInfo.new(instant and 0 or 0.15, Enum.EasingStyle.Quad)
        TweenService:Create(knob, info, {
            Position = on and UDim2.new(1, -26, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
        TweenService:Create(track, info, { BackgroundColor3 = on and C_ON or C_SW_OFF }):Play()
        TweenService:Create(stroke, info, { Color = on and C_ON or C_SW_EDGE }):Play()
    end
    track.Activated:Connect(onToggle)
    return sw
end
local refreshers = {}
local function refreshValues()
    for _, fn in ipairs(refreshers) do fn() end
end
local function onStyleChanged()
    refreshValues()
    if rewriteApply then
        local ok = pcall(rewriteApply)
        if not ok then notify("Failed to apply slot style") end
    end
    scheduleSave()
end
local function fmtPlain(v) return tostring(v) end
local function fmtPx(v) return v .. " px" end
local function fmtPct(v) return math.floor(v + 0.5) .. "%" end
local function effective(key)
    local v = state[key]
    if key == "posY" and v < 0 then
        local h = screenRef.AbsoluteSize.Y
        local travel = math.max(1, h - state.slotSize)
        return math.clamp(math.floor(nativeGap(h) / travel * 100 + 0.5), 0, 100)
    end
    return v
end
local function addSlider(parent, label, key, fmt, indent)
    local lo, hi = RANGES[key][1], RANGES[key][2]
    local holder = createRow(parent, "Slider_" .. key, indent and 42 or 46)
    local left = indent and 22 or 0
    createText(holder, label, indent and 13 or 15, indent and C_SUB or WHITE, {
        Position = UDim2.fromOffset(left, 0),
        Size = UDim2.new(1, -left - 70, 0, 20),
    })
    local valueLabel = createText(holder, "", 13, C_GRAY, {
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(70, 20),
    })
    local hit = create("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(left, 20),
        Size = UDim2.new(1, -left, 0, 22),
    }, holder)
    local track = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 8, 0.5, 0),
        Size = UDim2.new(1, -16, 0, 6),
        BackgroundColor3 = C_TRACK,
        BorderSizePixel = 0,
    }, hit)
    corner(track, UDim.new(1, 0))
    local fill = create("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = C_ON,
        BorderSizePixel = 0,
    }, track)
    corner(fill, UDim.new(1, 0))
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, track)
    corner(knob, UDim.new(1, 0))
    table.insert(refreshers, function()
        local v = effective(key)
        local frac = (v - lo) / (hi - lo)
        fill.Size = UDim2.fromScale(frac, 1)
        knob.Position = UDim2.fromScale(frac, 0.5)
        valueLabel.Text = fmt(v)
    end)
    local function move(pos)
        local w = track.AbsoluteSize.X
        if w <= 0 then return end
        local rel = math.clamp((pos.X - track.AbsolutePosition.X) / w, 0, 1)
        local v = math.floor(lo + rel * (hi - lo) + 0.5)
        if v ~= state[key] then
            state[key] = v
            onStyleChanged()
        end
    end
    hit.InputBegan:Connect(function(input)
        if startDrag(input, move, function() scroller.ScrollingEnabled = true end) then
            scroller.ScrollingEnabled = false
            move(Vector2.new(input.Position.X, input.Position.Y))
        end
    end)
end
local function makeSlider(label, key, terms, fmt)
    addSlider(makeItem("Item_" .. key, string.gsub(label, "%s+", "") .. " " .. terms), label, key, fmt)
end
local function parseHex(str)
    local hex = string.gsub(str, "%s", "")
    hex = string.gsub(hex, "^#", "")
    if (#hex ~= 6 and #hex ~= 8) or string.find(hex, "%X") then return nil end
    return tonumber(string.sub(hex, 1, 2), 16),
        tonumber(string.sub(hex, 3, 4), 16),
        tonumber(string.sub(hex, 5, 6), 16),
        #hex == 8 and tonumber(string.sub(hex, 7, 8), 16) or nil
end
local function makeColor(label, prefix, terms)
    local item = makeItem("Color_" .. prefix, string.gsub(label, "%s+", "") .. " " .. terms .. " color colour hex rgba")
    local holder = createRow(item, "Header", 52)
    createText(holder, label, 15, WHITE, { Size = UDim2.new(1, -140, 0, 26) })
    local preview = create("CanvasGroup", {
        Name = "Preview",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -1, 0, 1),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, holder)
    corner(preview, UDim.new(0, 4))
    create("UIStroke", { Color = C_GRAY, Thickness = 1 }, preview)
    for x = 0, 3 do
        for y = 0, 3 do
            if (x + y) % 2 == 1 then
                create("Frame", {
                    Position = UDim2.fromOffset(x * 6, y * 6),
                    Size = UDim2.fromOffset(6, 6),
                    BackgroundColor3 = Color3.fromRGB(130, 130, 130),
                    BorderSizePixel = 0,
                }, preview)
            end
        end
    end
    local swatch = create("Frame", {
        Name = "Swatch",
        Size = UDim2.fromScale(1, 1),
        BorderSizePixel = 0,
        ZIndex = 2,
    }, preview)
    local hexButton = create("Frame", {
        Name = "HexField",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -1, 0, 29),
        Size = UDim2.fromOffset(112, 22),
        BackgroundColor3 = C_BTN,
        BorderSizePixel = 0,
    }, holder)
    corner(hexButton, UDim.new(0, 6))
    local hexStroke = create("UIStroke", { Color = C_SW_EDGE, Thickness = 1 }, hexButton)
    local hexBox = create("TextBox", {
        Name = "Hex",
        Text = "",
        ClearTextOnFocus = false,
        Font = Enum.Font.Code,
        TextSize = 13,
        TextColor3 = WHITE,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(2, 0),
        Size = UDim2.new(1, -24, 1, 0),
    }, hexButton)
    local pencil = create("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -22, 0, 0),
        Size = UDim2.fromOffset(22, 22),
    }, hexButton)
    createLine(pencil, 8, 13, 14, 7, 3, C_SUB)
    createLine(pencil, 5.5, 15.5, 6, 15, 1.5, C_SUB)
    local function currentHex()
        return string.format("#%02X%02X%02X%02X",
            state[prefix .. "R"], state[prefix .. "G"], state[prefix .. "B"],
            math.floor(state[prefix .. "A"] * 2.55 + 0.5))
    end
    pencil.Activated:Connect(function() hexBox:CaptureFocus() end)
    hexBox.MouseEnter:Connect(function()
        if not hexBox:IsFocused() then hexStroke.Color = C_GRAY end
    end)
    hexBox.MouseLeave:Connect(function()
        if not hexBox:IsFocused() then hexStroke.Color = C_SW_EDGE end
    end)
    hexBox.Focused:Connect(function()
        hexStroke.Color = C_ON
        task.defer(function()
            if hexBox:IsFocused() then
                hexBox.CursorPosition = #hexBox.Text + 1
                hexBox.SelectionStart = 1
            end
        end)
    end)
    hexBox.FocusLost:Connect(function(enterPressed)
        hexStroke.Color = C_SW_EDGE
        if enterPressed then
            local r, g, b, a = parseHex(hexBox.Text)
            if r then
                state[prefix .. "R"], state[prefix .. "G"], state[prefix .. "B"] = r, g, b
                if a then state[prefix .. "A"] = a / 2.55 end
                onStyleChanged()
            else
                notify("Color must be a 6 or 8 digit hex value")
            end
        end
        hexBox.Text = currentHex()
    end)
    table.insert(refreshers, function()
        swatch.BackgroundColor3 = rgb(prefix)
        swatch.BackgroundTransparency = alpha(prefix)
        if not hexBox:IsFocused() then hexBox.Text = currentHex() end
    end)
    addSlider(item, "R", prefix .. "R", fmtPlain, true)
    addSlider(item, "G", prefix .. "G", fmtPlain, true)
    addSlider(item, "B", prefix .. "B", fmtPlain, true)
    addSlider(item, "A", prefix .. "A", fmtPct, true)
end
local boolSwitches = {}
local function makeToggle(label, key, terms)
    boolSwitches[key] = makeSwitch(label, key, terms, function()
        state[key] = not state[key]
        boolSwitches[key].set(state[key])
        onStyleChanged()
    end)
end
local function makeIconReplacer()
    local item = makeItem("IconReplacer",
        "IconReplacement restore picture image decal local file slot history SelectHistoryID ClearHistoryID delete remove SelectAll ClearSelection ChooseLocalImage ReplaceSelected ReplaceAll RestoreSelected RestoreAll EnterDecal/ImageID icon image decal history replace restore file gif png jpg tiff webp heic avif id")
    createText(createRow(item, "Title", 22), "Icon Replacement", 15, WHITE)
    local currentSource = nil
    local selected = {}
    local HISTORY_FILE = "nnb_Hotbar_IdHistory.json"
    local history = {}
    if isfile and readfile then
        pcall(function()
            if not isfile(HISTORY_FILE) then return end
            local seen = {}
            for _, record in ipairs(HttpService:JSONDecode(readfile(HISTORY_FILE))) do
                if type(record) == "table" and type(record.id) == "string"
                    and string.match(record.id, "^%d+$") and not seen[record.id] then
                    seen[record.id] = true
                    local kind = record.kind
                    if kind ~= "Decal" and kind ~= "Image" then kind = "Decal/Image" end
                    table.insert(history, { id = record.id, kind = kind })
                end
            end
        end)
    end
    local function saveHistory()
        if not writefile then return end
        local ok = pcall(function()
            writefile(HISTORY_FILE, HttpService:JSONEncode(history))
        end)
        if not ok then notify("Failed to save ID history") end
    end
    local function historyLabel(record)
        return record.kind .. " ID: " .. record.id
    end
    local idInput = createInput(createRow(item, "IdRow", 32), "Enter Decal/Image ID...", {
        Size = UDim2.new(1, -1, 1, 0),
    })
    local historyButton = createButton(createRow(item, "HistoryRow", 32), "Select History ID  ▼", C_BTN, {
        Size = UDim2.new(1, -1, 1, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local historyPanel = createRow(item, "HistoryPanel", 220)
    historyPanel.Visible = false
    local historySearch = createInput(historyPanel, "Search...", { Size = UDim2.new(1, -1, 0, 30) })
    local historyList = create("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(1, -1, 1, -72),
        BackgroundColor3 = C_BAR,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 5,
        ScrollBarImageColor3 = C_GRAY,
    }, historyPanel)
    corner(historyList, UDim.new(0, 8))
    create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, historyList)
    local historyEmpty = createText(historyPanel, "", 12, C_GRAY, {
        Position = UDim2.fromOffset(8, 44),
        Size = UDim2.new(1, -16, 0, 40),
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    local clearHistoryButton = createButton(historyPanel, "Clear ID History", C_RED, {
        Position = UDim2.new(0, 0, 1, -30),
        Size = UDim2.new(1, -1, 0, 30),
    })
    local fileButton = createButton(createRow(item, "FileRow", 32), "Choose Local Image  ▼", C_BTN, {
        Size = UDim2.new(1, -1, 1, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local filePanel = createRow(item, "FilePanel", 184)
    filePanel.Visible = false
    local fileSearch = createInput(filePanel, "Search...", { Size = UDim2.new(1, -67, 0, 30) })
    local reloadButton = createButton(filePanel, "Refresh", C_BTN, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        Size = UDim2.fromOffset(60, 30),
    })
    local fileList = create("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(1, -1, 1, -36),
        BackgroundColor3 = C_BAR,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 5,
        ScrollBarImageColor3 = C_GRAY,
    }, filePanel)
    corner(fileList, UDim.new(0, 8))
    create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, fileList)
    local emptyLabel = createText(filePanel, "", 12, C_GRAY, {
        Position = UDim2.fromOffset(8, 44),
        Size = UDim2.new(1, -16, 0, 40),
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    local previewRow = createRow(item, "PreviewRow", 76)
    local previewBox = create("Frame", {
        Position = UDim2.fromOffset(1, 1),
        Size = UDim2.fromOffset(74, 74),
        BackgroundColor3 = C_BAR,
        BorderSizePixel = 0,
    }, previewRow)
    corner(previewBox, UDim.new(0, 8))
    create("UIStroke", { Color = C_LINE, Thickness = 1 }, previewBox)
    local previewImage = create("ImageLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(5, 5),
        Size = UDim2.new(1, -10, 1, -10),
        ScaleType = Enum.ScaleType.Fit,
    }, previewBox)
    local previewText = createText(previewRow, "No image selected", 13, C_SUB, {
        Position = UDim2.fromOffset(86, 0),
        Size = UDim2.new(1, -86, 1, 0),
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local fileRows = {}
    local historyRows = {}
    local function selectedFile()
        return currentSource and string.match(currentSource, "^file:(.+)$")
    end
    local function selectedId()
        return currentSource and string.match(currentSource, "^id:(%d+)$")
    end
    local function refreshPickerState()
        local name = selectedFile()
        fileButton.Text = (name or "Choose Local Image") .. (filePanel.Visible and "  ▲" or "  ▼")
        for _, entry in ipairs(fileRows) do
            entry.button.BackgroundColor3 = entry.name == name and C_PICK or C_BTN
        end
        local id = selectedId()
        local chosen
        for _, record in ipairs(history) do
            if record.id == id then chosen = historyLabel(record) end
        end
        for _, row in ipairs(historyRows) do
            row.button.BackgroundColor3 = row.record.id == id and C_PICK or C_BTN
        end
        historyButton.Text = (chosen or "Select History ID") .. (historyPanel.Visible and "  ▲" or "  ▼")
    end
    local function describe(source, entry)
        local kind, value = string.match(source, "^(%a+):(.+)$")
        if kind ~= "id" then return value end
        return ((entry and entry.kind) or "Decal/Image") .. " ID: " .. value
    end
    local function clearSource()
        currentSource = nil
        previewImage.Image = ""
        previewText.Text = "No image selected"
        refreshPickerState()
    end
    local function setSource(source)
        currentSource = source
        refreshPickerState()
        images.forget(source)
        previewImage.Image = ""
        previewText.Text = "Loading...\n" .. describe(source)
        images.request(source, function(entry)
            if currentSource ~= source then return end
            if entry.status == "ready" then
                previewImage.Image = images.current(source)
                previewText.Text = describe(source, entry)
                if rewriteApply then pcall(rewriteApply) end
            else
                previewText.Text = "Failed to load\n" .. describe(source, entry)
                notify(entry.message)
            end
        end)
    end
    local function normalizeQuery(str)
        str = string.lower(str)
        str = string.gsub(str, "%s+", "")
        str = string.gsub(str, ":", "")
        return str
    end
    local function filterHistory()
        local query = normalizeQuery(historySearch.Text)
        local visible = 0
        for _, row in ipairs(historyRows) do
            local match = string.find(normalizeQuery(historyLabel(row.record)), query, 1, true) ~= nil
            row.button.Visible = match
            if match then visible = visible + 1 end
        end
        historyEmpty.Visible = visible == 0
        historyEmpty.Text = #history == 0 and "No ID history yet" or "No matching history ID"
    end
    local rebuildHistory
    local function removeHistory(id)
        for index, record in ipairs(history) do
            if record.id == id then
                table.remove(history, index)
                break
            end
        end
        saveHistory()
        rebuildHistory()
    end
    rebuildHistory = function()
        for _, row in ipairs(historyRows) do row.button:Destroy() end
        table.clear(historyRows)
        if historyPanel.Visible then
            for index, record in ipairs(history) do
                local button = createButton(historyList, "", C_BTN, {
                    Size = UDim2.new(1, -6, 0, 32),
                    LayoutOrder = index,
                })
                create("ImageLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(4, 3),
                    Size = UDim2.fromOffset(26, 26),
                    ScaleType = Enum.ScaleType.Fit,
                    Image = "rbxthumb://type=Asset&id=" .. record.id .. "&w=150&h=150",
                }, button)
                createText(button, historyLabel(record), 12, WHITE, {
                    Font = Enum.Font.Gotham,
                    Position = UDim2.fromOffset(36, 0),
                    Size = UDim2.new(1, -66, 1, 0),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                local removeButton = createButton(button, "", C_RED, {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -5, 0.5, 0),
                    Size = UDim2.fromOffset(22, 22),
                })
                createLine(removeButton, 7, 7, 15, 15, 1.8)
                createLine(removeButton, 15, 7, 7, 15, 1.8)
                button.Activated:Connect(function()
                    if selectedId() == record.id then
                        clearSource()
                    else
                        idInput.Text = ""
                        setSource("id:" .. record.id)
                    end
                end)
                removeButton.Activated:Connect(function() removeHistory(record.id) end)
                table.insert(historyRows, { record = record, button = button })
            end
        end
        filterHistory()
        refreshPickerState()
    end
    local function remember(id, kind)
        for index, record in ipairs(history) do
            if record.id == id then
                if kind == "Decal/Image" then kind = record.kind end
                table.remove(history, index)
                break
            end
        end
        table.insert(history, 1, { id = id, kind = kind or "Decal/Image" })
        saveHistory()
        rebuildHistory()
    end
    historyButton.Activated:Connect(function()
        historyPanel.Visible = not historyPanel.Visible
        rebuildHistory()
        historyList.CanvasPosition = Vector2.new(0, 0)
    end)
    historySearch:GetPropertyChangedSignal("Text"):Connect(function()
        filterHistory()
        historyList.CanvasPosition = Vector2.new(0, 0)
    end)
    clearHistoryButton.Activated:Connect(function()
        table.clear(history)
        saveHistory()
        rebuildHistory()
    end)
    idInput:GetPropertyChangedSignal("Text"):Connect(function()
        local digits = string.gsub(idInput.Text, "%D", "")
        if digits ~= idInput.Text then idInput.Text = digits end
    end)
    idInput.FocusLost:Connect(function(enterPressed)
        if not enterPressed then return end
        local id = string.match(idInput.Text, "^%d+$")
        if not id then
            notify("Please enter a Decal/Image ID")
            return
        end
        setSource("id:" .. id)
        images.request("id:" .. id, function(entry)
            if entry.status == "ready" and entry.confirmed then
                remember(id, entry.kind)
            end
        end)
    end)
    local function filterFiles()
        local query = string.lower(fileSearch.Text)
        local visible = 0
        for _, entry in ipairs(fileRows) do
            local match = string.find(string.lower(entry.name), query, 1, true) ~= nil
            entry.button.Visible = match
            if match then visible = visible + 1 end
        end
        emptyLabel.Visible = visible == 0
        emptyLabel.Text = #fileRows == 0 and ("Put images in the folder\n" .. FOLDERS.userIcon) or "No matching files"
        fileList.CanvasPosition = Vector2.new(0, 0)
    end
    local function reloadFiles()
        for _, entry in ipairs(fileRows) do
            entry.button:Destroy()
            images.forget("thumb:" .. entry.name)
        end
        table.clear(fileRows)
        local names, supported = images.list()
        for index, name in ipairs(names) do
            local button = createButton(fileList, "", C_BTN, {
                Size = UDim2.new(1, -6, 0, 32),
                LayoutOrder = index,
            })
            local thumbnail = images.thumbnail(name)
            local picture = create("ImageLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(4, 3),
                Size = UDim2.fromOffset(26, 26),
                ScaleType = Enum.ScaleType.Fit,
                Image = thumbnail or "",
            }, button)
            createText(button, name, 12, WHITE, {
                Font = Enum.Font.Gotham,
                Position = UDim2.fromOffset(36, 0),
                Size = UDim2.new(1, -40, 1, 0),
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            button.Activated:Connect(function()
                if selectedFile() == name then
                    clearSource()
                else
                    idInput.Text = ""
                    setSource("file:" .. name)
                end
            end)
            table.insert(fileRows, { name = name, button = button, picture = picture, deferred = not thumbnail })
            if not thumbnail then
                local extension = string.upper(string.match(name, "%.(%w+)$") or "")
                local placeholder = createText(button, extension, 9, C_SUB, {
                    Position = UDim2.fromOffset(2, 3),
                    Size = UDim2.fromOffset(30, 26),
                    TextXAlignment = Enum.TextXAlignment.Center,
                })
                images.preview(name, function(result)
                    if not picture.Parent or result.status ~= "ready" then return end
                    picture.Image = images.current("thumb:" .. name)
                    placeholder.Visible = false
                end)
            end
        end
        filterFiles()
        refreshPickerState()
        if not supported then emptyLabel.Text = "Your executor does not support listfiles" end
    end
    fileButton.Activated:Connect(function()
        filePanel.Visible = not filePanel.Visible
        if filePanel.Visible then reloadFiles() end
        refreshPickerState()
    end)
    reloadButton.Activated:Connect(reloadFiles)
    fileSearch:GetPropertyChangedSignal("Text"):Connect(filterFiles)
    local slotButton = createButton(createRow(item, "SlotRow", 32), "", C_BTN, {
        Size = UDim2.new(1, -1, 1, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local slotPanel = createRow(item, "SlotPanel", 70)
    slotPanel.Visible = false
    local cells = {}
    local function refreshSlots()
        local names = {}
        for i = 1, 10 do
            if selected[i] then table.insert(names, tostring(i % 10)) end
            cells[i].button.BackgroundColor3 = selected[i] and C_ON or C_BTN
            cells[i].mark.Visible = state.slotIcons[i] ~= ""
        end
        local summary = #names == 0 and "None" or table.concat(names, " ")
        slotButton.Text = "Slots: " .. summary .. (slotPanel.Visible and "  ▲" or "  ▼")
    end
    for i = 1, 10 do
        local column, row = (i - 1) % 5, math.floor((i - 1) / 5)
        local button = createButton(slotPanel, tostring(i % 10), C_BTN, {
            Position = UDim2.new(column / 5, 0, 0, row * 36),
            Size = UDim2.new(0.2, -6, 0, 32),
            TextSize = 15,
        })
        local mark = create("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -4, 0, 4),
            Size = UDim2.fromOffset(7, 7),
            BackgroundColor3 = Color3.fromRGB(255, 196, 64),
            BorderSizePixel = 0,
        }, button)
        corner(mark, UDim.new(1, 0))
        cells[i] = { button = button, mark = mark }
        button.Activated:Connect(function()
            selected[i] = not selected[i] or nil
            refreshSlots()
        end)
    end
    slotButton.Activated:Connect(function()
        slotPanel.Visible = not slotPanel.Visible
        refreshSlots()
    end)
    local function replace(all)
        if not currentSource then
            notify("Enter a Decal/Image ID or choose a local image first")
            return
        end
        local entry = images.get(currentSource)
        if not entry or entry.status ~= "ready" then
            notify(entry and entry.status == "loading" and "The image is still loading" or "The current image cannot be used")
            return
        end
        if not all and next(selected) == nil then
            notify("Please select a slot first")
            return
        end
        for i = 1, 10 do
            if all or selected[i] then state.slotIcons[i] = currentSource end
        end
        onStyleChanged()
    end
    local function restore(all)
        if not all and next(selected) == nil then
            notify("Please select a slot first")
            return
        end
        for i = 1, 10 do
            if all or selected[i] then state.slotIcons[i] = "" end
        end
        onStyleChanged()
    end
    local function buttonPair(name, leftText, leftColor, leftAction, rightText, rightColor, rightAction)
        local row = createRow(item, name, 32)
        createButton(row, leftText, leftColor, { Size = UDim2.new(0.5, -4, 1, 0) }).Activated:Connect(leftAction)
        createButton(row, rightText, rightColor, {
            Position = UDim2.new(0.5, 3, 0, 0),
            Size = UDim2.new(0.5, -4, 1, 0),
        }).Activated:Connect(rightAction)
    end
    buttonPair("SelectButtons", "Select All", C_BTN, function()
        for i = 1, 10 do selected[i] = true end
        refreshSlots()
    end, "Clear Selection", C_BTN, function()
        table.clear(selected)
        refreshSlots()
    end)
    buttonPair("ReplaceButtons", "Replace Selected", C_PICK, function() replace(false) end,
        "Replace All", C_PICK, function() replace(true) end)
    buttonPair("RestoreButtons", "Restore Selected", C_RED, function() restore(false) end,
        "Restore All", C_RED, function() restore(true) end)
    table.insert(refreshers, refreshSlots)
    table.insert(uiConns, RunService.Heartbeat:Connect(function()
        if not menu.Visible then return end
        if filePanel.Visible then
            for _, entry in ipairs(fileRows) do
                if entry.deferred then
                    local current = images.current("thumb:" .. entry.name)
                    if current and entry.picture.Image ~= current then entry.picture.Image = current end
                end
            end
        end
        if not currentSource then return end
        local current = images.current(currentSource)
        if current and previewImage.Image ~= current then previewImage.Image = current end
    end))
end
makeCategory("Expand Hotbar to 10 Slots", "ExpandHotbar")
local nativeSw = makeSwitch("Native Mode", "native", "expansion native expand", function()
    applyMode("native", not state.native, true)
end)
local rewriteSw = makeSwitch("Rewrite Mode", "rewrite", "expansion rewrite expand controller gamepad", function()
    applyMode("rewrite", not state.rewrite, true)
end)
local spacer = createRow(scroller, "Spacer", 6)
makeCategory("Rewrite Mode GUI Settings", "RewriteGuiSettings")
makeGroup("Layout", "Layout")
makeSlider("Slot Size", "slotSize", "dimensions size", fmtPx)
makeSlider("Slot Spacing", "slotSpacing", "spacing gap", fmtPx)
makeSlider("Horizontal Position", "posX", "left right position x", fmtPct)
makeSlider("Vertical Position", "posY", "up down height position y", fmtPct)
makeSlider("Display Order", "displayOrder", "layer display order", fmtPlain)
makeGroup("Appearance", "SlotAppearance", "slot")
makeSlider("Corner Radius", "cornerRadius", "rounded corner radius", fmtPct)
makeColor("Slot Color", "slot", "background slot")
makeToggle("Slot Border", "showBorder", "outline border stroke")
makeSlider("Border Thickness", "borderThickness", "outline border thickness", fmtPx)
makeColor("Border Color", "border", "outline border")
makeGroup("Icons", "Icons")
makeSlider("Icon Scale", "iconScale", "size icon scale", fmtPct)
makeIconReplacer()
makeGroup("Names", "ToolNames", "tool")
makeToggle("Tool Name Fallback", "showNameFallback", "name fallback")
makeSlider("Name Text Size", "nameSize", "font name size", fmtPx)
makeColor("Name Color", "name", "name")
makeGroup("Numbers", "SlotNumbers", "slot")
makeToggle("Show Slot Numbers", "showNumber", "digit number")
makeSlider("Number Text Size", "numberSize", "font number size", fmtPx)
makeColor("Number Color", "number", "number")
makeGroup("Highlight", "Highlight", "equip")
makeToggle("Equip Highlight", "showEquipHighlight", "highlight equipped")
makeSlider("Highlight Scale", "highlightScale", "highlight scale", fmtPct)
makeColor("Highlight Color", "highlight", "highlight")
makeGroup("Interaction", "Interaction")
makeToggle("Item Dragging", "itemDragging", "reorder sort controller drag swap")
makeToggle("Show Tooltips", "showTooltip", "tooltip")
local function createSearch()
    local searchRow = create("Frame", {
        Name = "SearchRow",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 38),
        Size = UDim2.new(1, 0, 0, 40),
        Visible = false,
    }, menu)
    local input = createInput(searchRow, "Search...", {
        Position = UDim2.fromOffset(12, 7),
        Size = UDim2.new(1, -24, 0, 30),
    })
    local empty = createText(scroller, "No matching features found", 13, C_GRAY, {
        Visible = false,
        LayoutOrder = nextOrder(),
        TextXAlignment = Enum.TextXAlignment.Center,
        Size = UDim2.new(1, 0, 0, 40),
    })
    local function applyFilter()
        local query = searchRow.Visible and string.lower(input.Text) or ""
        query = (string.gsub(query, "%s+", ""))
        local matched = {}
        for _, entry in ipairs(searchIndex) do
            local targets = string.split(entry.terms, " ")
            table.insert(targets, entry.category.title)
            table.insert(targets, entry.group and entry.group.title or "")
            local match = query == ""
            for _, target in ipairs(targets) do
                if match then break end
                local compact = string.gsub(string.lower(target), "%s+", "")
                match = string.find(compact, query, 1, true) ~= nil
            end
            entry.frame.Visible = match
            if match then
                matched[entry.category] = true
                if entry.group then matched[entry.group] = true end
            end
        end
        for _, header in ipairs(searchHeaders) do
            header.frame.Visible = query == "" or matched[header] == true
        end
        spacer.Visible = query == ""
        empty.Visible = query ~= "" and next(matched) == nil
        scroller.CanvasPosition = Vector2.new(0, 0)
        task.defer(updateThumb)
    end
    input:GetPropertyChangedSignal("Text"):Connect(applyFilter)
    searchBtn.Activated:Connect(function()
        local open = not searchRow.Visible
        searchRow.Visible = open
        searchBtn.BackgroundColor3 = open and C_ON or C_BTN
        local top = open and 78 or 38
        scroller.Position = UDim2.fromOffset(0, top)
        scroller.Size = UDim2.new(1, -16, 1, -top - 2)
        scrollHit.Position = UDim2.new(1, -18, 0, top + 6)
        scrollHit.Size = UDim2.new(0, 18, 1, -top - 16)
        input.Text = ""
        applyFilter()
        if open then input:CaptureFocus() end
    end)
end
createSearch()
local function refreshControls(instant)
    nativeSw.set(state.native, instant)
    rewriteSw.set(state.rewrite, instant)
    for key, sw in pairs(boolSwitches) do sw.set(state[key], instant) end
    refreshValues()
end
refreshControls(true)
table.insert(uiConns, screenRef:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshValues))
task.defer(updateThumb)
local toastGen = 0
local toast = create("TextLabel", {
    Name = "Toast",
    Visible = false,
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 64),
    Size = UDim2.fromOffset(320, 40),
    BackgroundColor3 = C_RED,
    TextColor3 = WHITE,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextWrapped = true,
    Text = "",
    ZIndex = 100,
}, ui)
corner(toast, UDim.new(0, 10))
notify = function(msg)
    if unloaded or not toast.Parent then return end
    toastGen = toastGen + 1
    local my = toastGen
    toast.Text = tostring(msg)
    toast.Visible = true
    task.delay(3.5, function()
        if toastGen == my and toast.Parent then toast.Visible = false end
    end)
end
local orb = create("TextButton", {
    Name = "Orb",
    Text = "Hotbar",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = WHITE,
    BackgroundColor3 = C_BG,
    AutoButtonColor = false,
    Size = UDim2.fromOffset(ORB_W, ORB_H),
    Visible = false,
}, ui)
corner(orb, UDim.new(1, 0))
create("UIStroke", { Color = C_LINE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, orb)
local orbMoved = false
local function orbHome()
    local pos, size = probeFrame.AbsolutePosition, probeFrame.AbsoluteSize
    if probeOk and size.X > ORB_W and size.Y >= ORB_H then
        local p = pos - screenRef.AbsolutePosition
        return UDim2.fromOffset(p.X + 8, p.Y + math.max(0, size.Y - ORB_H - 2))
    end
    return UDim2.fromOffset(260, 12)
end
orb.Position = orbHome()
for _, prop in ipairs({ "AbsolutePosition", "AbsoluteSize" }) do
    table.insert(uiConns, probeFrame:GetPropertyChangedSignal(prop):Connect(function()
        if not orbMoved then orb.Position = orbHome() end
    end))
end
local function makeDraggable(handle, target, onTap, onMoved)
    handle.InputBegan:Connect(function(input)
        local start = Vector2.new(input.Position.X, input.Position.Y)
        local sx, sy = target.Position.X.Offset, target.Position.Y.Offset
        local moved = false
        startDrag(input, function(pos)
            local d = pos - start
            if math.abs(d.X) + math.abs(d.Y) > 6 then moved = true end
            if not moved then return end
            local sz, vp = target.AbsoluteSize, ui.AbsoluteSize
            target.Position = UDim2.fromOffset(
                math.clamp(sx + d.X, 0, math.max(0, vp.X - sz.X)),
                math.clamp(sy + d.Y, 0, math.max(0, vp.Y - sz.Y)))
            if onMoved then onMoved() end
        end, function()
            if not moved and onTap then onTap() end
        end)
    end)
end
local function minimize()
    if orbMoved then
        local vp = ui.AbsoluteSize
        orb.Position = UDim2.fromOffset(
            math.clamp(orb.Position.X.Offset, 0, math.max(0, vp.X - ORB_W)),
            math.clamp(orb.Position.Y.Offset, 0, math.max(0, vp.Y - ORB_H)))
    else
        orb.Position = orbHome()
    end
    menu.Visible = false
    orb.Visible = true
end
local function restoreMenu()
    orb.Visible = false
    menu.Visible = true
    task.defer(updateThumb)
end
makeDraggable(titleBar, menu)
makeDraggable(orb, orb, restoreMenu, function() orbMoved = true end)
minBtn.Activated:Connect(minimize)
local function makeConfirm(title, message, onOk)
    local dialog = create("Frame", {
        Name = "Dialog",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Active = true,
        Visible = false,
        ZIndex = 50,
    }, ui)
    local panel = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(280, 150),
        BackgroundColor3 = C_BG,
        BorderSizePixel = 0,
    }, dialog)
    corner(panel, UDim.new(0, 12))
    create("UIStroke", { Color = C_LINE, Thickness = 1 }, panel)
    createText(panel, title, 18, WHITE, {
        TextXAlignment = Enum.TextXAlignment.Center,
        Position = UDim2.fromOffset(0, 14),
        Size = UDim2.new(1, 0, 0, 24),
    })
    createText(panel, message, 14, Color3.fromRGB(200, 200, 210), {
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextWrapped = true,
        Position = UDim2.fromOffset(10, 44),
        Size = UDim2.new(1, -20, 0, 40),
    })
    local function button(str, color, position)
        return createButton(panel, str, color, {
            TextSize = 14,
            Position = position,
            Size = UDim2.new(0.5, -22, 0, 38),
        })
    end
    button("Cancel", C_BTN, UDim2.new(0, 16, 1, -52)).Activated:Connect(function()
        dialog.Visible = false
    end)
    button("Confirm", C_RED, UDim2.new(0.5, 6, 1, -52)).Activated:Connect(function()
        dialog.Visible = false
        task.spawn(onOk)
    end)
    return dialog
end
local unloadDialog = makeConfirm("Unload", "Are you sure you want to unload this script?", function() unload() end)
local resetDialog = makeConfirm("Reset", "Reset all settings to default?", function() resetAll() end)
closeBtn.Activated:Connect(function() unloadDialog.Visible = true end)
resetBtn.Activated:Connect(function() resetDialog.Visible = true end)
local gen = { native = 0, rewrite = 0 }
local function turnOff(mode)
    gen[mode] = gen[mode] + 1
    if mode == "native" then nativeCleanup() else disableRewrite() end
end
function applyMode(mode, want, persist)
    if unloaded then return end
    local other = (mode == "native") and "rewrite" or "native"
    if want then
        if state[mode] then return end
        if state[other] then
            turnOff(other)
            state[other] = false
        end
        state[mode] = true
        gen[mode] = gen[mode] + 1
        local my = gen[mode]
        refreshControls()
        if persist then saveConfig() end
        task.spawn(function()
            local ok, s, msg
            if mode == "native" then
                ok, s, msg = pcall(enableNative)
            else
                ok, s, msg = pcall(enableRewrite)
            end
            if not ok then
                msg = "Error: " .. tostring(s)
                s = false
            end
            if unloaded or gen[mode] ~= my then return end
            if not s then
                state[mode] = false
                if mode == "native" then nativeCleanup() else disableRewrite() end
                refreshControls()
                if persist then saveConfig() end
                notify(msg)
            end
        end)
    else
        if not state[mode] then return end
        turnOff(mode)
        state[mode] = false
        refreshControls()
        if persist then saveConfig() end
    end
end
function resetAll()
    if unloaded then return end
    applyMode("native", false, false)
    applyMode("rewrite", false, false)
    for k, v in pairs(DEFAULTS) do state[k] = copyValue(v) end
    savePending = false
    saveToken = saveToken + 1
    refreshControls()
    saveConfig()
end
function unload()
    if unloaded then return end
    if savePending then
        savePending = false
        saveConfig()
    end
    unloaded = true
    activeDrag = nil
    for _, c in ipairs(uiConns) do pcall(function() c:Disconnect() end) end
    pcall(disableRewrite)
    pcall(nativeCleanup)
    state.native, state.rewrite = false, false
    pcall(function() probe:Destroy() end)
    pcall(function() ui:Destroy() end)
    if DELETE_CONFIG_ON_UNLOAD and delfile and isfile then
        pcall(function() if isfile(CONFIG_FILE) then delfile(CONFIG_FILE) end end)
    end
    if env.__NicoHotbar and env.__NicoHotbar.unload == unload then
        env.__NicoHotbar = nil
    end
end
env.__NicoHotbar = { unload = unload }
task.spawn(function()
    if startNativeMode then
        applyMode("native", true, false)
    elseif startRewriteMode then
        applyMode("rewrite", true, false)
    end
end)
