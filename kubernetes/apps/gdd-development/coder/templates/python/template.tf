# python: Django/Flask/scripts (Python, uv, ruff). Ghostwriter's React
# frontend also needs Node, so Node LTS is included.

locals {
  template = {
    default_repo = "git@git.gddnet.io:negativefeedback/ghostwriter.git"
    repos = {
      "Ghostwriter"                 = "git@git.gddnet.io:negativefeedback/ghostwriter.git"
      "rating-polls (MeowMeowGood)" = "git@github.com:NegativeFeedback/MeowMeowGood.git"
      "ref: KeyForge3D"             = "https://github.com/makalin/KeyForge3D.git"
      "ref: authentik"              = "https://github.com/goauthentik/authentik.git"
    }
    tools = [
      "python@3.13",
      "uv@latest",
      "aqua:astral-sh/ruff@latest",
      "node@lts",
      "aqua:go-task/task@latest",
    ]
    extensions = [
      "ms-python.python",
      "charliermarsh.ruff",
      "redhat.vscode-yaml",
    ]
    cpu             = 2
    memory          = 4
    disk            = 20
    service_account = ""
    startup         = ""
  }
}
