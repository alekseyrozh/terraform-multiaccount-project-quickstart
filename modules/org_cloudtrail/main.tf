# One CloudTrail trail for the whole organization: every account, every region, into one bucket in mgmt.

data "aws_caller_identity" "current" {}
data "aws_organizations_organization" "current" {}
data "aws_region" "current" {}

locals {
  org_trail_name   = "org-trail"
  org_trail_bucket = "org-cloudtrail-${data.aws_caller_identity.current.account_id}"
  org_trail_arn    = "arn:aws:cloudtrail:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:trail/${local.org_trail_name}"
}

# New S3 buckets block public access and encrypt with SSE-S3 by default
resource "aws_s3_bucket" "org_trail" {
  bucket = local.org_trail_bucket
  lifecycle {
    prevent_destroy = true
  }
}

# Bucket policy for an organization trail, as in the CloudTrail user guide
# ("Create or update an Amazon S3 bucket to use to store the log files for an organization trail")
# Bucket policy for an organization trail, as in the CloudTrail user guide
# ("Create or update an Amazon S3 bucket to use to store the log files for an organization trail")
data "aws_iam_policy_document" "org_trail_bucket" {
  statement {
    sid       = "AWSCloudTrailAclCheck20150319"
    effect    = "Allow"
    actions   = ["s3:GetBucketAcl"]
    resources = [aws_s3_bucket.org_trail.arn]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.org_trail_arn]
    }
  }

  statement {
    sid       = "AWSCloudTrailWrite20150319"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.org_trail.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.org_trail_arn]
    }
  }

  statement {
    sid       = "AWSCloudTrailOrganizationWrite20150319"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.org_trail.arn}/AWSLogs/${data.aws_organizations_organization.current.id}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.org_trail_arn]
    }
  }
}

resource "aws_s3_bucket_policy" "org_trail" {
  bucket = aws_s3_bucket.org_trail.id
  policy = data.aws_iam_policy_document.org_trail_bucket.json
}

resource "aws_cloudtrail" "org" {
  name                       = local.org_trail_name
  s3_bucket_name             = aws_s3_bucket.org_trail.id
  is_organization_trail      = true
  is_multi_region_trail      = true
  enable_log_file_validation = true

  depends_on = [aws_s3_bucket_policy.org_trail]
}
