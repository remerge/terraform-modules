# Keeps the Artifact Registry entry of the Nomad Docker driver's auth file
# (nomad_docker_auth_file of remerge.nomad) filled with a short-lived Google
# access token, so clients pull private images without a service account key.
#
# Each client runs one allocation. It exchanges its Nomad workload identity for
# a Google access token through direct workload identity federation and
# replaces only the registry's entry; other registries in the file are kept.
# The job's own image comes from Docker Hub, so it starts without registry
# credentials.
variable "audience" {
  description = "Audience of the GCP workload identity pool provider"
  type        = string
}

variable "registry" {
  description = "Registry host whose entry this job owns"
  type        = string
  default     = "europe-west4-docker.pkg.dev"
}

variable "auth_dir" {
  description = "Directory of nomad_docker_auth_file on the host"
  type        = string
  default     = "/data/nomad/docker"
}

variable "auth_file" {
  description = "File name of nomad_docker_auth_file"
  type        = string
  default     = "auth.json"
}

job "docker-auth" {
  type     = "system"
  priority = 90

  group "docker-auth" {
    restart {
      attempts = 10
      interval = "30m"
      delay    = "30s"
      mode     = "delay"
    }

    task "refresh" {
      driver = "docker"

      config {
        image   = "google/cloud-sdk:594.0.1-slim"
        command = "/bin/sh"
        args    = ["${NOMAD_TASK_DIR}/refresh.sh"]

        mount {
          type     = "bind"
          source   = var.auth_dir
          target   = "/docker-auth"
          readonly = false
        }
      }

      identity {
        name        = "gcp"
        aud         = [var.audience]
        file        = true
        ttl         = "1h"
        change_mode = "noop"
      }

      template {
        destination = "secrets/gcp.json"
        data        = <<-EOT
          {
            "type": "external_account",
            "audience": "${var.audience}",
            "subject_token_type": "urn:ietf:params:oauth:token-type:jwt",
            "token_url": "https://sts.googleapis.com/v1/token",
            "credential_source": {
              "file": "{{ env "NOMAD_SECRETS_DIR" }}/nomad_gcp.jwt"
            }
          }
        EOT
      }

      template {
        destination = "local/refresh.sh"
        perms       = "0755"
        data        = <<-EOT
          #!/bin/sh
          set -eu
          # The slim image has no python3 on PATH, only the SDK's bundled one.
          PYTHON="$(command -v python3 || echo /usr/lib/google-cloud-sdk/platform/bundledpythonunix/bin/python3)"
          gcloud auth login --quiet --cred-file="$${GOOGLE_APPLICATION_CREDENTIALS}" >/dev/null 2>&1
          while true; do
            if ! TOKEN="$(gcloud auth print-access-token)"; then
              echo "docker-auth: ERROR token exchange failed; keeping the previous file"
            elif ! TOKEN="$TOKEN" "$PYTHON" "$${NOMAD_TASK_DIR}/write_auth.py"; then
              echo "docker-auth: ERROR writing the auth file failed"
            else
              echo "docker-auth: refreshed $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
            fi
            sleep "$${REFRESH_SECONDS}"
          done
        EOT
      }

      template {
        destination = "local/write_auth.py"
        data        = <<-EOT
          import base64, json, os, tempfile

          path = os.path.join("/docker-auth", os.environ["AUTH_FILE"])
          try:
              with open(path) as f:
                  config = json.load(f)
          except FileNotFoundError:
              config = {}
          auth = base64.b64encode(("oauth2accesstoken:" + os.environ["TOKEN"]).encode()).decode()
          config.setdefault("auths", {})[os.environ["REGISTRY"]] = {"auth": auth}
          fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path))
          with os.fdopen(fd, "w") as f:
              json.dump(config, f)
          os.chmod(tmp, 0o640)
          os.replace(tmp, path)
        EOT
      }

      env {
        GOOGLE_APPLICATION_CREDENTIALS = "${NOMAD_SECRETS_DIR}/gcp.json"
        CLOUDSDK_CONFIG                = "${NOMAD_TASK_DIR}/gcloud"
        REGISTRY                       = var.registry
        AUTH_FILE                      = var.auth_file
        # Tokens live one hour; refresh well before that.
        REFRESH_SECONDS = "900"
      }

      resources {
        cpu    = 100
        memory = 256
      }
    }
  }
}
