# Shared workspace definition for every template in this folder.
#
# push.sh copies this file next to a template's template.tf, which must define
# `local.template` (see any template folder for the fields). Each workspace is
# one Deployment + one home PVC in gdd-development. Tools go into $HOME with
# mise, so they survive restarts and nothing needs root.

terraform {
  required_providers {
    coder = {
      source = "coder/coder"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
    }
  }
}

provider "coder" {}

# Coder runs in-cluster: this uses the coder ServiceAccount and its
# coder-workspace-perms Role (Helm value serviceAccount.workspacePerms).
provider "kubernetes" {}

variable "claude_code_oauth_token" {
  description = "Claude Code OAuth token (from `claude setup-token`). Empty skips sign-in."
  type        = string
  default     = ""
  sensitive   = true
}

data "coder_workspace" "me" {}
data "coder_workspace_owner" "me" {}

locals {
  namespace    = "gdd-development"
  home         = "/home/coder"
  access_url   = "https://coder.gddnet.io"
  internal_url = "http://coder.gdd-development.svc.cluster.local"
  image        = "codercom/enterprise-base:ubuntu"
}

# --- Parameters -------------------------------------------------------------

data "coder_parameter" "repo" {
  name         = "repo"
  display_name = "Repository"
  description  = "Cloned into /home/coder/<name> on first start. Pick \"Custom URL\" to use the field below."
  type         = "string"
  default      = local.template.default_repo
  mutable      = true
  order        = 1
  icon         = "/icon/git.svg"

  dynamic "option" {
    for_each = merge(local.template.repos, {
      "~ Custom URL" = "custom"
      "~ None"       = "none"
    })
    content {
      name  = option.key
      value = option.value
    }
  }
}

data "coder_parameter" "repo_custom" {
  name         = "repo_custom"
  display_name = "Custom repository URL"
  description  = "Only used when Repository is \"Custom URL\". SSH (git@github.com:org/repo.git, git@git.gddnet.io:user/repo.git) or HTTPS."
  type         = "string"
  default      = ""
  mutable      = true
  order        = 2
}

data "coder_parameter" "cpu" {
  name         = "cpu"
  display_name = "CPU"
  description  = "CPU limit (cores)"
  type         = "number"
  default      = local.template.cpu
  icon         = "/icon/memory.svg"
  mutable      = true
  order        = 10
  option {
    name  = "2 cores"
    value = "2"
  }
  option {
    name  = "4 cores"
    value = "4"
  }
  option {
    name  = "8 cores"
    value = "8"
  }
}

data "coder_parameter" "memory" {
  name         = "memory"
  display_name = "Memory"
  description  = "Memory limit (GiB)"
  type         = "number"
  default      = local.template.memory
  icon         = "/icon/memory.svg"
  mutable      = true
  order        = 11
  option {
    name  = "4 GiB"
    value = "4"
  }
  option {
    name  = "8 GiB"
    value = "8"
  }
  option {
    name  = "16 GiB"
    value = "16"
  }
}

data "coder_parameter" "home_disk_size" {
  name         = "home_disk_size"
  display_name = "Home disk (GiB)"
  description  = "Size of /home/coder on ceph-block. Cannot be changed later."
  type         = "number"
  default      = local.template.disk
  icon         = "/emojis/1f4be.png"
  mutable      = false
  order        = 12
  validation {
    min = 5
    max = 200
  }
}

data "coder_parameter" "claude" {
  name         = "claude"
  display_name = "Claude Code"
  description  = "Install Claude Code in the workspace."
  type         = "bool"
  default      = "true"
  mutable      = true
  order        = 20
  icon         = "/icon/claude.svg"
}

# --- Derived values -----------------------------------------------------------

locals {
  repo_url = (
    data.coder_parameter.repo.value == "custom" ? trimspace(data.coder_parameter.repo_custom.value) :
    data.coder_parameter.repo.value == "none" ? "" :
    data.coder_parameter.repo.value
  )
  # Last path element without .git: git@host:org/keepit.git -> keepit
  repo_name = local.repo_url == "" ? "" : regex("([^/:]+?)(?:\\.git)?/*$", local.repo_url)[0]
  repo_dir  = local.repo_name == "" ? "" : "${local.home}/${local.repo_name}"
  work_dir  = local.repo_dir == "" ? local.home : local.repo_dir

  service_account = local.template.service_account

  labels = {
    "app.kubernetes.io/name"     = "coder-workspace"
    "app.kubernetes.io/instance" = "coder-workspace-${data.coder_workspace.me.id}"
    "app.kubernetes.io/part-of"  = "coder"
    "com.coder.resource"         = "true"
    "com.coder.template"         = data.coder_workspace.me.template_name
    "com.coder.workspace.id"     = data.coder_workspace.me.id
    "com.coder.workspace.name"   = data.coder_workspace.me.name
    "com.coder.user.id"          = data.coder_workspace_owner.me.id
    "com.coder.user.username"    = data.coder_workspace_owner.me.name
  }

  # git@git.gddnet.io:... is not reachable from pods; Forgejo's SSH Service is.
  ssh_setup = <<-EOT
    mkdir -p ~/.ssh && chmod 700 ~/.ssh
    touch ~/.ssh/config && chmod 600 ~/.ssh/config
    if ! grep -q '# coder-managed' ~/.ssh/config; then
      cat >> ~/.ssh/config <<'SSHCFG'
    # coder-managed: Forgejo is reached over its in-cluster Service
    Host git.gddnet.io
      HostName forgejo-ssh.gdd-service.svc.cluster.local
      StrictHostKeyChecking accept-new
    Host github.com
      StrictHostKeyChecking accept-new
    SSHCFG
    fi
  EOT
}

# --- Agent ----------------------------------------------------------------------

resource "coder_agent" "main" {
  os                      = "linux"
  arch                    = "amd64"
  dir                     = local.work_dir
  startup_script_behavior = "non-blocking"

  env = {
    GIT_AUTHOR_NAME     = coalesce(data.coder_workspace_owner.me.full_name, data.coder_workspace_owner.me.name)
    GIT_AUTHOR_EMAIL    = data.coder_workspace_owner.me.email
    GIT_COMMITTER_NAME  = coalesce(data.coder_workspace_owner.me.full_name, data.coder_workspace_owner.me.name)
    GIT_COMMITTER_EMAIL = data.coder_workspace_owner.me.email
    REPO_DIR            = local.repo_dir
  }

  startup_script = <<-EOT
    set -eu
    # The home PVC starts empty and hides the image's /home/coder.
    [ -f ~/.bashrc ] || cp -rT /etc/skel ~
    ${local.ssh_setup}

    # mise: user-space tool manager, installed into the persistent home.
    mkdir -p ~/.local/bin
    if [ ! -x ~/.local/bin/mise ]; then
      curl -fsSL https://mise.run | MISE_INSTALL_PATH=~/.local/bin/mise sh
    fi
    for rc in ~/.bashrc ~/.profile; do
      grep -q 'mise activate' "$rc" 2>/dev/null || cat >> "$rc" <<'RC'
    export PATH="$HOME/.local/bin:$HOME/go/bin:$PATH"
    eval "$(~/.local/bin/mise activate bash)"
    RC
    done
    export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$HOME/go/bin:$PATH"
    export MISE_YES=1

    %{if length(local.template.tools) > 0~}
    echo "Installing template tools: ${join(" ", local.template.tools)}"
    mise use -g ${join(" ", local.template.tools)} || echo "WARN: some template tools failed to install"
    %{endif~}

    # Project tools: if the repo has a mise config, trust and install it.
    REPO_DIR="${local.repo_dir}"
    if [ -n "$REPO_DIR" ]; then
      for _ in $(seq 1 90); do [ -d "$REPO_DIR/.git" ] && break; sleep 2; done
      for f in mise.toml .mise.toml .tool-versions; do
        if [ -f "$REPO_DIR/$f" ]; then
          (cd "$REPO_DIR" && mise trust && mise install) || echo "WARN: mise install in $REPO_DIR failed; run it by hand"
          break
        fi
      done
    fi

    ${local.template.startup}
  EOT

  display_apps {
    vscode                 = true
    vscode_insiders        = false
    web_terminal           = true
    ssh_helper             = true
    port_forwarding_helper = true
  }

  metadata {
    display_name = "CPU"
    key          = "0_cpu"
    script       = "coder stat cpu"
    interval     = 10
    timeout      = 1
  }
  metadata {
    display_name = "Memory"
    key          = "1_mem"
    script       = "coder stat mem"
    interval     = 10
    timeout      = 1
  }
  metadata {
    display_name = "Home disk"
    key          = "2_disk"
    script       = "coder stat disk --path /home/coder"
    interval     = 60
    timeout      = 1
  }
}

# --- Modules --------------------------------------------------------------------

module "git_clone" {
  count       = data.coder_workspace.me.start_count
  source      = "registry.coder.com/coder/git-clone/coder"
  version     = "2.0.6"
  agent_id    = coder_agent.main.id
  url         = local.repo_url
  base_dir    = local.home
  folder_name = local.repo_name
  # Runs in parallel with the agent startup script, so set up SSH here too.
  pre_clone_script = local.ssh_setup
}

module "code_server" {
  count                   = data.coder_workspace.me.start_count
  source                  = "registry.coder.com/coder/code-server/coder"
  version                 = "1.6.0"
  agent_id                = coder_agent.main.id
  folder                  = local.work_dir
  extensions              = local.template.extensions
  auto_install_extensions = false
  order                   = 1
}

module "vscode_desktop" {
  count    = data.coder_workspace.me.start_count
  source   = "registry.coder.com/coder/vscode-desktop/coder"
  version  = "1.3.1"
  agent_id = coder_agent.main.id
  folder   = local.work_dir
  order    = 2
}

module "git_commit_signing" {
  count    = data.coder_workspace.me.start_count
  source   = "registry.coder.com/coder/git-commit-signing/coder"
  version  = "1.0.32"
  agent_id = coder_agent.main.id
}

module "claude_code" {
  count                   = data.coder_parameter.claude.value == "true" ? data.coder_workspace.me.start_count : 0
  source                  = "registry.coder.com/coder/claude-code/coder"
  version                 = "5.5.3"
  agent_id                = coder_agent.main.id
  workdir                 = local.work_dir
  claude_code_oauth_token = var.claude_code_oauth_token
}

# --- Kubernetes resources -------------------------------------------------------

resource "kubernetes_persistent_volume_claim_v1" "home" {
  metadata {
    name      = "coder-${data.coder_workspace.me.id}-home"
    namespace = local.namespace
    labels = merge(local.labels, {
      "app.kubernetes.io/name"     = "coder-pvc"
      "app.kubernetes.io/instance" = "coder-pvc-${data.coder_workspace.me.id}"
    })
    annotations = {
      "com.coder.user.email" = data.coder_workspace_owner.me.email
    }
  }
  wait_until_bound = false
  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = "ceph-block"
    resources {
      requests = {
        storage = "${data.coder_parameter.home_disk_size.value}Gi"
      }
    }
  }
}

resource "kubernetes_deployment_v1" "main" {
  count            = data.coder_workspace.me.start_count
  depends_on       = [kubernetes_persistent_volume_claim_v1.home]
  wait_for_rollout = false

  metadata {
    name      = "coder-${data.coder_workspace.me.id}"
    namespace = local.namespace
    labels    = local.labels
    annotations = {
      "com.coder.user.email" = data.coder_workspace_owner.me.email
    }
  }

  spec {
    replicas = 1
    selector {
      match_labels = {
        "app.kubernetes.io/instance" = "coder-workspace-${data.coder_workspace.me.id}"
      }
    }
    strategy {
      type = "Recreate"
    }

    template {
      metadata {
        labels = local.labels
      }
      spec {
        service_account_name            = local.service_account == "" ? "default" : local.service_account
        automount_service_account_token = local.service_account != ""

        security_context {
          run_as_user     = 1000
          run_as_group    = 1000
          fs_group        = 1000
          run_as_non_root = true
          seccomp_profile {
            type = "RuntimeDefault"
          }
        }

        container {
          name              = "dev"
          image             = local.image
          image_pull_policy = "IfNotPresent"
          # The agent talks to coderd over the in-cluster Service instead of
          # looping out through edge.gddnet.io.
          command = ["sh", "-c", replace(coder_agent.main.init_script, local.access_url, local.internal_url)]
          security_context {
            allow_privilege_escalation = false
            capabilities {
              drop = ["ALL"]
            }
          }
          env {
            name  = "CODER_AGENT_TOKEN"
            value = coder_agent.main.token
          }
          # No Docker daemon in workspaces; stop the agent polling for one.
          env {
            name  = "CODER_AGENT_DEVCONTAINERS_ENABLE"
            value = "false"
          }
          resources {
            requests = {
              cpu    = "250m"
              memory = "1Gi"
            }
            limits = {
              cpu    = data.coder_parameter.cpu.value
              memory = "${data.coder_parameter.memory.value}Gi"
            }
          }
          volume_mount {
            mount_path = local.home
            name       = "home"
          }
        }

        volume {
          name = "home"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.home.metadata[0].name
          }
        }

        affinity {
          pod_anti_affinity {
            preferred_during_scheduling_ignored_during_execution {
              weight = 1
              pod_affinity_term {
                topology_key = "kubernetes.io/hostname"
                label_selector {
                  match_expressions {
                    key      = "app.kubernetes.io/name"
                    operator = "In"
                    values   = ["coder-workspace"]
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
