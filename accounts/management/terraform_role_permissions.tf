# Permissions for the role GitHub Actions in the terraform repo uses in the management account.
#
# It gets AdministratorAccess: Terraform here manages IAM, SSO, the organization (SCPs, trails, ...)
# and its own state, and any role that can manage IAM can grant itself anything anyway.
# What protects it is who can assume it: only GitHub Actions in the terraform repo (see modules/github_oidc_role).
# It also assumes the terraform roles in the member accounts (dev, prod), which are admin there.
resource "aws_iam_role_policy_attachment" "admin" {
  role       = module.github_oidc_terraform_repo_role.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
