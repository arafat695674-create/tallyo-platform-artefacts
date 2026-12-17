terraform {
  required_version = ">= 1.10"

  backend "s3" {
    bucket       = "tallyo-tfstate-nonprod"   # versioned, encrypted, access-logged
    key          = "staging/service.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    use_lockfile = true                       # state locking (Terraform >= 1.10)
  }
}

provider "aws" {
  region = "eu-west-1"

  # Mandatory cost-allocation and ownership tags on every taggable resource.
  default_tags {
    tags = {
      environment = "staging"
      service     = "tallyo-api"
      owner       = "team-bookings"
      cost-centre = "engineering"
      managed-by  = "terraform"
    }
  }
}

variable "image" {
  type        = string
  description = "Image to run. Supplied by the pipeline; never edited by hand."
}

module "service" {
  source = "../../modules/service"

  environment        = "staging"
  image              = var.image
  desired_count      = 1
  subnet_ids         = ["subnet-REPLACE-ME-a", "subnet-REPLACE-ME-b"]
  security_group_ids = ["sg-REPLACE-ME"]
  target_group_arn   = "arn:aws:elasticloadbalancing:eu-west-1:000000000000:targetgroup/REPLACE-ME/0000"
  execution_role_arn = "arn:aws:iam::000000000000:role/REPLACE-ME"
  monthly_budget_usd = 400
  budget_alert_email = "platform@example.com"
}
