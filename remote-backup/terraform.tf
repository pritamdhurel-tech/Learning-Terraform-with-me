terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }

  backend "s3" {
  bucket       = "my-common-state-remote-backups-54321"
  key          = "terraform.tfstate"
  region       = "ap-south-1"
  encrypt      = true
  use_lockfile = true
}

}
