local FormEventsJsonViewer = _G.Classes.FormEventsJsonViewer

local FormManagerJsonViewer = {
    form = nil,
    components = {}
}

function FormManagerJsonViewer:init(ceForm)
    self.form = ceForm
    self:mapComponents()
    self:setupEvents()
end

function FormManagerJsonViewer:mapComponents()
    self.components.jsonMemo = self.form["jsonMemo"]
    self.components.treeView = self.form["treeView"]
end

function FormManagerJsonViewer:setupEvents()
    self.form.OnClose = function()
        return FormEventsJsonViewer.onFormClose()
    end
end

function FormManagerJsonViewer:loadJsonString(jsonString, command)
    command = command or nil

    if self.components.jsonMemo then
        self.components.jsonMemo.lines.text = jsonString or "{\n}"
        FormEventsJsonViewer.onBtnParseClick(self, command, jsonString)
    end
end

function FormManagerJsonViewer:preLoadJsonString()
    local items = {}

    for i = 1, 50 do
        items[i] = tostring(i)
    end

    local staticWarmupJson = "[" .. table.concat(items, ",") .. "]"
    FormManagerJsonViewer:loadJsonString(staticWarmupJson)
end

return FormManagerJsonViewer
