terraform {
  required_version = ">= 1.10.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17"
    }
  }

  # Удалённый state: S3-совместимое хранилище MinIO вне кластера.
  # Удаление кластера не уничтожает state. Ключи доступа читаются из
  # переменных окружения AWS_ACCESS_KEY_ID и AWS_SECRET_ACCESS_KEY.
  backend "s3" {
    bucket = "tfstate-230237-v06"
    key    = "gitops06/terraform.tfstate"
    region = "us-east-1"

    # Блокировка state объектом .tflock в том же бакете.
    use_lockfile = true

    use_path_style              = true
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }

  # Шифрование state и файла плана на стороне клиента (возможность OpenTofu):
  # в хранилище и на диск попадает только шифротекст.
  encryption {
    key_provider "pbkdf2" "passphrase" {
      passphrase = var.state_passphrase
    }

    method "aes_gcm" "default" {
      keys = key_provider.pbkdf2.passphrase
    }

    state {
      method   = method.aes_gcm.default
      enforced = true
    }

    plan {
      method   = method.aes_gcm.default
      enforced = true
    }
  }
}
