# Service control policies. They never apply to the management account itself.

# Member accounts can't create their own IAM Identity Center ("account instance") with users outside the org's SSO
resource "aws_organizations_policy" "deny_identity_center_account_instances" {
  name = "deny-identity-center-account-instances"
  type = "SERVICE_CONTROL_POLICY"
  content = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Sid = "DenyMemberAccountInstances", Effect = "Deny", Action = ["sso:CreateInstance"], Resource = "*" }]
  })
}

resource "aws_organizations_policy_attachment" "deny_identity_center_account_instances" {
  policy_id = aws_organizations_policy.deny_identity_center_account_instances.id
  target_id = aws_organizations_organization.this.roots[0].id
}
