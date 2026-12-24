# general: anything else. Only mise + task are installed; if the repo has a
# mise.toml/.tool-versions, its tools are installed automatically. Use "Custom
# URL" for any repo not listed.

locals {
  template = {
    default_repo = "custom"
    repos = {
      "containers"                  = "git@github.com:NegativeFeedback/containers.git"
      "seclab (infrastructure)"     = "git@github.com:seclabio/infrastructure.git"
      "ollama-intel-arc"            = "git@git.gddnet.io:negativefeedback/ollama-intel-arc.git"
      "ref: nixy"                   = "https://github.com/anotherhadi/nixy.git"
      "ref: invoiceninja-v5-unraid" = "https://github.com/kiwimato/invoiceninja-v5-unraid.git"
    }
    tools = [
      "aqua:go-task/task@latest",
    ]
    extensions = [
      "redhat.vscode-yaml",
    ]
    cpu             = 2
    memory          = 4
    disk            = 20
    service_account = ""
    startup         = ""
  }
}
