local Root = {}
Root.__index = Root

function Root:getSimpleName()
    return "Root"
end

function Root:getFields()
    local fields = {}
    local ignored = {}

    for _, fieldName in ipairs(self:ignoredFields()) do
        ignored[fieldName] = true
    end

    for key, value in pairs(self) do
        if type(value) ~= "function" and not ignored[key] then
            fields[key] = value
        end
    end

    return fields
end

function Root:getFieldClasses()
    local classes = {}

    for key, value in pairs(self) do
        if key ~= "__index" and key ~= "super" and type(value) ~= "function" then
            if type(value) == "table" and getmetatable(value) ~= nil then
                classes[key] = value
            end
        end
    end

    return classes
end

function Root:getFieldOrder()
    local field_order = {}
    local fields = self:getFields()

    for key in pairs(fields) do
        table.insert(field_order, key)
    end

    table.sort(field_order)

    return field_order
end

function Root:ignoredFields()
    return {}
end

function Root:readByType(typeValue, address)
    if typeValue == 1 then
        return readByte(address)
    end
    if typeValue == 2 then
        return readSmallInteger(address)
    end
    if typeValue == 3 then
        return readInteger(address)
    end
    if typeValue == 4 then
        return readQword(address)
    end
    if typeValue == 5 then
        return readFloat(address)
    end
end

function Root:getArrayFromAddress(address, len, interval, typeValue)
    typeValue = typeValue or 1
    local arr = {}

    for i = 1, len do
        arr[i] = self:readByType(typeValue, address)
        address = string.format("%X", tonumber(address, 16) + interval)
    end

    return arr
end

function Root:getDoubleArrayFromAddress(address, len, interval, typeValue, sublen)
    typeValue = typeValue or 1
    local arr = {}

    for i = 1, len do
        arr[i] = self:getArrayFromAddress(address, sublen, 1, typeValue)
        address = string.format("%X", tonumber(address, 16) + interval)
    end

    return arr
end

return Root
