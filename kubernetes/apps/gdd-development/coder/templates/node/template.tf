# node: TypeScript/JavaScript web apps (Node LTS, pnpm, bun).

locals {
  template = {
    default_repo = "git@github.com:negativefeedback/pangolin.git"
    repos = {
      "pangolin"           = "git@github.com:negativefeedback/pangolin.git"
      "tailboot"           = "git@github.com:NegativeFeedback/tailboot.git"
      "dockhand (dock)"    = "git@github.com:NegativeFeedback/dock.git"
      "rocketchat-patches" = "git@github.com:NegativeFeedback/rocketchat.git"
      "ref: RocketChat"    = "https://github.com/RocketChat/Rocket.Chat.git"
      "ref: openstatus"    = "https://github.com/openstatusHQ/openstatus.git"
      "ref: polls"         = "https://github.com/gogelio/polls.git"
    }
    tools = [
      "node@lts",
      "pnpm@latest",
      "bun@latest",
      "aqua:go-task/task@latest",
    ]
    extensions = [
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
