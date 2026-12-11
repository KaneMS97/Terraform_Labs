data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_iam_policy_document" "cloudtrail_kms" {
  # checkov:skip=CKV_AWS_109:KMS key policy requires resource "*" to refer to the key itself
  # checkov:skip=CKV_AWS_111:KMS key policy requires resource "*" to refer to the key itself
  # checkov:skip=CKV_AWS_356:KMS key policy requires resource "*" to refer to the key itself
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
  statement {
    sid    = "AllowCloudWatchLogsEncryption"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.region}.amazonaws.com"]
    }

    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*"
    ]

    resources = ["*"]

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*"]
    }
  }

  statement {
    sid    = "AllowCloudWatchAlarmsToEncryptSNS"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }

    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey*"
    ]

    resources = ["*"]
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
  policy                  = data.aws_iam_policy_document.s3_kms.json
}

resource "aws_kms_alias" "cloud_trail_alias" {
  name          = "alias/cloud-trail-key-alias"
  target_key_id = aws_kms_key.cloud_trail_key.key_id
}

resource "aws_kms_alias" "s3_key_alias" {
  name          = "alias/s3-key-alias"
  target_key_id = aws_kms_key.s3_key.key_id
}

data "aws_iam_policy_document" "s3_kms" {
  # checkov:skip=CKV_AWS_109:KMS key policy requires resource "*" to refer to the key itself
  # checkov:skip=CKV_AWS_111:KMS key policy requires resource "*" to refer to the key itself
  # checkov:skip=CKV_AWS_356:KMS key policy requires resource "*" to refer to the key itself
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
}
