# go: Go backends, usually with a React/Vite frontend (Go + Node + pnpm).

locals {
  template = {
    default_repo = "git@git.gddnet.io:negativefeedback/keepit.git"
    repos = {
      "keepit"             = "git@git.gddnet.io:negativefeedback/keepit.git"
      "itrack"             = "git@git.gddnet.io:negativefeedback/itrack.git"
      "doorman"            = "git@git.gddnet.io:negativefeedback/doorman.git"
      "authentik-operator" = "git@git.gddnet.io:negativefeedback/authentik-operator.git"
      "netbirdee"          = "git@git.gddnet.io:negativefeedback/Netbird.git"
      "BGTracker (TTT)"    = "git@github.com:NegativeFeedback/BGTracker.git"
      "pangolin-operator"  = "git@github.com:NegativeFeedback/pangolin-operator.git"
      "pangolinapi"        = "git@github.com:NegativeFeedback/pangolinapi.git"
      "netbird"            = "git@github.com:NegativeFeedback/netbird.git"
      "autobowl"           = "https://github.com/finndev/autobowl.git"
    }
    tools = [
      "go@latest",
      "node@lts",
      "pnpm@latest",
      "aqua:golangci/golangci-lint@latest",
      "aqua:go-task/task@latest",
      "aqua:protocolbuffers/protobuf/protoc@latest",
    ]
    extensions = [
      "golang.go",
      "dbaeumer.vscode-eslint",
      "esbenp.prettier-vscode",
      "bradlc.vscode-tailwindcss",
      "redhat.vscode-yaml",
    ]
    cpu             = 4
    memory          = 8
    disk            = 30
    service_account = ""
    startup         = ""
  }
}
