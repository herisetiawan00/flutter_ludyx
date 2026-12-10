local Widget = require("widget")

function GetView(name)
  App.rebuild()
  return Widget.view(name)
end
