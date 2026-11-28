# Lists resources that accounts outside the organization, or the public, can access
resource "aws_accessanalyzer_analyzer" "org" {
  analyzer_name = "org-analyzer"
  type          = "ORGANIZATION"
}
