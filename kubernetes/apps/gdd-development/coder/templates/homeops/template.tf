# homeops: Flux/Talos/Kubernetes manifests, SOPS, Taskfile jobs.
# Tools come from the repo's .mise.toml (kubectl, flux, helm, sops, talosctl,
# omnictl, task, kubeconform, tofu, ...); a few are also installed globally so
# they work outside the repo.

data "coder_parameter" "cluster_access" {
  name         = "cluster_access"
  display_name = "Cluster access"
  description  = "Read-only: kubectl get/logs everywhere except Secrets, plus flux reconcile/suspend/resume. No cluster write access either way; changes go through git."
  type         = "string"
  default      = "readonly"
  mutable      = true
  order        = 5
  icon         = "/icon/k8s.png"
  option {
    name  = "Read-only + Flux reconcile"
    value = "readonly"
  }
  option {
    name  = "None"
    value = "none"
  }
}

locals {
  template = {
    default_repo = "git@github.com:NegativeFeedback/homeops.git"
    repos = {
      "homeops"                      = "git@github.com:NegativeFeedback/homeops.git"
      "home-ops (old)"               = "git@github.com:NegativeFeedback/home-ops.git"
      "ref: onedr0p/home-ops"        = "https://github.com/onedr0p/home-ops.git"
      "ref: joryirving/home-ops"     = "https://github.com/joryirving/home-ops.git"
      "ref: drag0n141/home-ops"      = "https://github.com/drag0n141/home-ops.git"
      "ref: binaryn3xus/HomeOps"     = "https://github.com/binaryn3xus/HomeOps.git"
      "ref: ishioni/homelab-ops"     = "https://github.com/ishioni/homelab-ops.git"
      "ref: larivierec/home-cluster" = "https://github.com/larivierec/home-cluster.git"
      "ref: szinn/k8s-homelab"       = "https://github.com/szinn/k8s-homelab.git"
      "ref: bluevulpine/flux-talos"  = "https://github.com/bluevulpine/flux-talos.git"
      "ref: ewatkins/talos-cluster"  = "https://github.com/ewatkins/talos-cluster.git"
      "ref: JJGadgets/Biohazard"     = "https://github.com/JJGadgets/Biohazard.git"
    }
    tools = [
      "aqua:kubernetes/kubectl@1.33.2",
      "aqua:fluxcd/flux2@2.10.2",
      "aqua:go-task/task@latest",
      "aqua:derailed/k9s@latest",
      "aqua:getsops/sops@3.13.3",
      "aqua:FiloSottile/age@1.4.0",
    ]
    extensions = [
      "redhat.vscode-yaml",
      "ms-kubernetes-tools.vscode-kubernetes-tools",
      "signageos.signageos-vscode-sops",
      "task.vscode-task",
      "opentofu.vscode-opentofu",
    ]
    cpu             = 2
    memory          = 4
    disk            = 20
    service_account = data.coder_parameter.cluster_access.value == "readonly" ? "coder-homeops" : ""

    # In-cluster kubeconfig from the workspace ServiceAccount. The repo's
    # .mise.toml sets KUBECONFIG=<repo>/kubeconfig (gitignored), so point that
    # at the same file. Talos/Omni configs and the SOPS age key are not
    # provided: copy your own into the home disk if you need them.
    startup = <<-EOT
      SA=/var/run/secrets/kubernetes.io/serviceaccount
      if [ -f "$SA/token" ]; then
        mkdir -p ~/.kube
        cat > ~/.kube/config <<KCFG
      apiVersion: v1
      kind: Config
      clusters:
        - name: in-cluster
          cluster:
            server: https://kubernetes.default.svc
            certificate-authority: $SA/ca.crt
      users:
        - name: coder-homeops
          user:
            tokenFile: $SA/token
      contexts:
        - name: in-cluster
          context:
            cluster: in-cluster
            user: coder-homeops
            namespace: flux-system
      current-context: in-cluster
      KCFG
        chmod 600 ~/.kube/config
        # Only into a real clone: git-clone skips non-empty dirs, so a link in
        # an empty dir (failed clone) would block the next clone.
        if [ -n "$REPO_DIR" ] && [ -d "$REPO_DIR/.git" ] && [ ! -e "$REPO_DIR/kubeconfig" ]; then
          ln -s ~/.kube/config "$REPO_DIR/kubeconfig"
        fi
      fi
    EOT
  }
}
