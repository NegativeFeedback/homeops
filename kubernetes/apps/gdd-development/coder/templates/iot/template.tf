# iot: ESPHome firmware, PlatformIO/Arduino microcontrollers, Home Assistant
# config. Compiles natively on the node (no emulation), so ESPHome builds take
# minutes, not the hour local Docker Desktop takes.

locals {
  template = {
    default_repo = "git@git.gddnet.io:negativefeedback/kegwatch.git"
    repos = {
      "kegwatch"                   = "git@git.gddnet.io:negativefeedback/kegwatch.git"
      "velxio-gdd"                 = "git@git.gddnet.io:negativefeedback/velxio.git"
      "ha (Home Assistant config)" = "git@github.com:NegativeFeedback/ha.git"
      "ref: RC Excavator (ESP32)"  = "https://github.com/ProfBoots/3D-Printed-RC-Excavator.git"
    }
    tools = [
      "python@3.13",
      "uv@latest",
      "aqua:go-task/task@latest",
    ]
    extensions = [
      "ESPHome.esphome-vscode",
      "keesschollaart.vscode-home-assistant",
      "redhat.vscode-yaml",
      "ms-vscode.cpptools",
    ]
    cpu             = 4
    memory          = 8
    disk            = 30
    service_account = ""
    startup         = <<-EOT
      # CLI tools in ~/.local via uv (persist on the home disk).
      command -v esphome >/dev/null || uv tool install esphome || echo "WARN: esphome install failed"
      command -v pio >/dev/null || uv tool install platformio || echo "WARN: platformio install failed"
    EOT
  }
}
