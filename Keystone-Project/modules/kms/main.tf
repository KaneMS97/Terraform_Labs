data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_iam_policy_document" "cloudtrail_kms" {
  statement {
    sid    = "EnableIAMUserPermissions"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  statement {
    sid    = "AllowCloudTrailDescribeKey"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    actions   = ["kms:DescribeKey"]
    resources = ["*"]
  }

  statement {
    sid    = "AllowCloudTrailEncryptLogs"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    actions   = ["kms:GenerateDataKey*"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = ["arn:aws:cloudtrail:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:trail/landing-zone-trail"]
    }

    condition {
      test     = "StringLike"
      variable = "kms:EncryptionContext:aws:cloudtrail:arn"
      values   = ["arn:aws:cloudtrail:*:${data.aws_caller_identity.current.account_id}:trail/*"]
    }
  }
}

resource "aws_kms_key" "cloud_trail_key" {
  description             = "A symmetric encryption KMS key for cloud trail"
  enable_key_rotation     = true
  deletion_window_in_days = 20
  policy                  = data.aws_iam_policy_document.cloudtrail_kms.json
}

resource "aws_kms_key" "s3_key" {
  description             = "A symmetric encryption KMS key for s3"
  enable_key_rotation     = true
  deletion_window_in_days = 20
}

resource "aws_kms_alias" "cloud_trail_alias" {
  name          = "alias/cloud-trail-key-alias"
  target_key_id = aws_kms_key.cloud_trail_key.key_id
}

resource "aws_kms_alias" "s3_key_alias" {
  name          = "alias/s3-key-alias"
  target_key_id = aws_kms_key.s3_key.key_id
}