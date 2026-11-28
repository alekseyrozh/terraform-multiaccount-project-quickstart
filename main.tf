terraform {
  required_version = ">= 1.10" # S3 native state locking (use_lockfile)

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # backend "s3" {
  #   region         = "<YOUR_AWS_REGION>"
  #   bucket         = "terraform-state-for-<YOUR_PROJECT>"
  #   key            = "org-shared-state/terraform.tfstate"
  #   use_lockfile   = true

  #   encrypt = true
  # }
}


# Those values are not passed as variables because sadly you need to hardcode them in "backend" above
# so let's at least keep them close to one another
# This can be avoided by using Terragrunt, but that's an adventure for another day
locals {
  aws_region                  = "<YOUR_AWS_REGION>"
  terraform_state_bucket_name = "terraform-state-for-<YOUR_PROJECT>" # or anything else unique accross whole AWS
  terraform_state_path        = "org-shared-state/terraform.tfstate"

  github_org            = "<YOUR_GITHUB_ORG or USERNAME>"
  github_app_repo       = "<YOUR_GITHUB_APP_REPO_NAME>"
  github_terraform_repo = "<YOUR_GITHUB_TERRAFORM_REPO_NAME>"

  dev_account_name       = "<YOUR_DEV_ACCOUNT_NAME>"       # like myproject-dev
  dev_account_root_email = "<YOUR_DEV_ACCOUNT_ROOT_EMAIL>" # like aws.dev@myproject.com

  prod_account_name       = "<YOUR_PROD_ACCOUNT_NAME>"       # like myproject-prod
  prod_account_root_email = "<YOUR_PROD_ACCOUNT_ROOT_EMAIL>" # like aws.prod@myproject.com
}

provider "aws" {
  region = local.aws_region
}

locals {
  app_repo_role_name       = "github-role-for-${local.github_app_repo}-repo"
  terraform_repo_role_name = "github-role-for-${local.github_terraform_repo}-repo"

  # this is purely for providers to assume the right role, when running terraform
  role_name_to_assume_in_member_accounts = coalesce(var.role_name_to_assume_in_member_accounts, local.terraform_repo_role_name)
}

module "terraform_backend" {
  source = "./backend"

  state_bucket_name = local.terraform_state_bucket_name
}

module "management_account" {
  source = "./accounts/management"

  github_org     = local.github_org
  app_repo       = local.github_app_repo
  terraform_repo = local.github_terraform_repo

  app_repo_role_name = local.app_repo_role_name
  roles_app_repo_can_assume = [
    module.dev_account.app_repo_role_arn,
    module.prod_account.app_repo_role_arn
  ]

  terraform_repo_role_name = local.terraform_repo_role_name
}

module "dev_account" {
  source = "./accounts/dev"

  providers = {
    aws.management = aws
  }
  role_name_to_assume = local.role_name_to_assume_in_member_accounts

  account_name       = local.dev_account_name
  account_root_email = local.dev_account_root_email

  aws_region             = local.aws_region
  organizational_unit_id = module.management_account.organizational_unit_id

  management_account_app_repo_role_arn       = module.management_account.app_repo_role_arn
  management_account_terraform_repo_role_arn = module.management_account.terraform_repo_role_arn
  app_repo_role_name                         = local.app_repo_role_name
  terraform_repo_role_name                   = local.terraform_repo_role_name
}

module "prod_account" {
  source = "./accounts/prod"

  providers = {
    aws.management = aws
  }
  role_name_to_assume = local.role_name_to_assume_in_member_accounts

  account_name       = local.prod_account_name
  account_root_email = local.prod_account_root_email

  aws_region             = local.aws_region
  organizational_unit_id = module.management_account.organizational_unit_id

  management_account_app_repo_role_arn       = module.management_account.app_repo_role_arn
  management_account_terraform_repo_role_arn = module.management_account.terraform_repo_role_arn
  app_repo_role_name                         = local.app_repo_role_name
  terraform_repo_role_name                   = local.terraform_repo_role_name
}

# module "sso" {
#   source                = "./modules/sso"
#   management_account_id = module.management_account.id
#   prod_account_id       = module.prod_account.id
#   other_account_ids     = [module.dev_account.id]
# }

# Org-wide audit trail and external access findings. Comment out either module to opt out.
module "org_cloudtrail" {
  source     = "./modules/org_cloudtrail"
  depends_on = [module.management_account]
}

module "org_access_analyzer" {
  source     = "./modules/org_access_analyzer"
  depends_on = [module.management_account]
}
