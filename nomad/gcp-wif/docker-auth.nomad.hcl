# Keeps the Nomad Docker driver's auth file (nomad_docker_auth_file of
# remerge.nomad) filled with a short-lived Google access token for Artifact
# Registry, so clients pull private images without a service account key.
#
# Each client runs one allocation. Every few minutes it exchanges its Nomad
# workload identity for a Google access token at the Security Token Service
# (direct workload identity federation) and rewrites the whole file; the role
# creates it empty and leaves its content to this job. On a failed exchange the
# previous file stays. The job's own image comes from Docker Hub, so it starts
# without registry credentials.
variable "audience" {
  description = "Audience of the GCP workload identity pool provider"
  type        = string
}

variable "registry" {
  description = "Registry host the token is written for"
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
      # The auth file's directory belongs to root (mode 0750).
      user = "root"

      config {
        # https://hub.docker.com/r/curlimages/curl/tags
        image   = "curlimages/curl:8.24.0"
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
        destination = "local/refresh.sh"
        data        = <<-EOT
          #!/bin/sh
          set -u
          file="/docker-auth/$AUTH_FILE"
          while true; do
            token="$(curl -fsS https://sts.googleapis.com/v1/token \
              --data-urlencode grant_type=urn:ietf:params:oauth:grant-type:token-exchange \
              --data-urlencode requested_token_type=urn:ietf:params:oauth:token-type:access_token \
              --data-urlencode subject_token_type=urn:ietf:params:oauth:token-type:jwt \
              --data-urlencode scope=https://www.googleapis.com/auth/cloud-platform \
              --data-urlencode "audience=$AUDIENCE" \
              --data-urlencode "subject_token@$NOMAD_SECRETS_DIR/nomad_gcp.jwt" \
              | tr -d '\n' | sed -n 's/.*"access_token" *: *"\([^"]*\)".*/\1/p')"
            if [ -z "$token" ]; then
              echo "docker-auth: ERROR token exchange failed; keeping the previous file"
            else
              auth="$(printf 'oauth2accesstoken:%s' "$token" | base64 | tr -d '\n')"
              tmp="$(mktemp "$file.XXXXXX")"
              printf '{"auths":{"%s":{"auth":"%s"}}}\n' "$REGISTRY" "$auth" >"$tmp"
              chmod 0640 "$tmp"
              mv -f "$tmp" "$file"
              echo "docker-auth: refreshed $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
            fi
            sleep "$REFRESH_SECONDS"
          done
        EOT
      }

      env {
        AUDIENCE  = var.audience
        REGISTRY  = var.registry
        AUTH_FILE = var.auth_file
        # Tokens live one hour; refresh well before that.
        REFRESH_SECONDS = "900"
      }

      resources {
        cpu    = 50
        memory = 32
      }
    }
  }
}
